class_name ItemService
extends RefCounted
## Inventário, equipamentos, mercador e as cinco funções da ferreira. Toda mudança passa
## por ProgressService.commit: ou grava inteira, ou não acontece.

var catalog: ItemCatalog

var _progress: ProgressService
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(progress: ProgressService, p_catalog: ItemCatalog) -> void:
	_progress = progress
	catalog = p_catalog
	_rng.randomize()


## Troca com o que estiver no espaço.
func equip(character: CharacterData, item: ItemData) -> Error:
	if item not in character.inventory or not can_wear(character, item):
		return ERR_UNAVAILABLE
	return await _progress.commit(character, func() -> void:
		var slot: ItemDefinition.Slot = catalog.get_base(item).slot
		var index: int = character.inventory.find(item)
		var previous: ItemData = character.equipment[slot]
		character.equipment[slot] = item
		if previous == null:
			character.inventory.remove_at(index)
		else:
			character.inventory[index] = previous
	)


func unequip(character: CharacterData, slot: int) -> Error:
	if character.equipment[slot] == null or is_full(character):
		return ERR_UNAVAILABLE
	return await _progress.commit(character, func() -> void:
		character.inventory.append(character.equipment[slot])
		character.equipment[slot] = null
	)


func can_wear(character: CharacterData, item: ItemData) -> bool:
	var base: ItemDefinition = catalog.get_base(item)
	return base != null and (base.class_id.is_empty() or base.class_id == character.class_id)


func is_full(character: CharacterData) -> bool:
	return character.inventory.size() >= character.inventory_size


func is_worn(character: CharacterData, item: ItemData) -> bool:
	return item in character.equipment


func toggle_lock(character: CharacterData, item: ItemData) -> Error:
	return await _progress.commit(character, func() -> void: item.is_locked = not item.is_locked)


func sort_inventory(character: CharacterData) -> Error:
	return await _progress.commit(character, func() -> void:
		character.inventory.sort_custom(func(a: ItemData, b: ItemData) -> bool:
			return catalog.get_score(a) > catalog.get_score(b)
		)
	)


func can_expand(character: CharacterData) -> bool:
	return character.inventory_size < catalog.forge.max_inventory


func expand(character: CharacterData) -> Error:
	if not can_expand(character) or not can_pay(character, catalog.forge.expand_cost):
		return ERR_UNAVAILABLE
	return await _progress.commit(character, func() -> void:
		_pay(character, catalog.forge.expand_cost)
		character.inventory_size += catalog.forge.inventory_step
	)


func can_pay(character: CharacterData, cost: MaterialCost) -> bool:
	var amounts: Dictionary[StringName, int] = cost.get_amounts()
	for id: StringName in amounts:
		if get_amount(character, id) < amounts[id]:
			return false
	return true


func get_amount(character: CharacterData, id: StringName) -> int:
	return character.coins if id == &"coins" else character.materials.get(id, 0)


func can_upgrade(item: ItemData) -> bool:
	return item.upgrade < catalog.forge.max_upgrade


func upgrade(character: CharacterData, item: ItemData) -> Error:
	var cost: MaterialCost = catalog.forge.get_upgrade_cost(item.upgrade, item.rarity)
	if not can_upgrade(item) or not can_pay(character, cost):
		return ERR_UNAVAILABLE
	return await _change(character, item, cost, func(target: ItemData) -> void:
		target.upgrade += 1
		character.add_stat(&"items_upgraded", 1)
		character.raise_stat(&"best_upgrade", target.upgrade)
	)


## Peças equipadas e protegidas nunca são recicladas.
func recycle(character: CharacterData, items: Array[ItemData]) -> Error:
	var targets: Array[ItemData] = items.filter(func(item: ItemData) -> bool:
		return item in character.inventory and not item.is_locked
	)
	if targets.is_empty():
		return ERR_UNAVAILABLE
	return await _progress.commit(character, func() -> void:
		for item: ItemData in targets:
			character.inventory.erase(item)
			_progress.grant(character, get_recycle_value(item).get_amounts())
			character.add_stat(&"items_recycled", 1)
	)


## Metade da sucata gasta em aprimoramentos volta.
func get_recycle_value(item: ItemData) -> MaterialCost:
	var base: MaterialCost = catalog.forge.recycle[item.rarity]
	var refund: int = 0
	for index: int in item.upgrade:
		refund += catalog.forge.get_upgrade_cost(index, item.rarity).scrap
	return MaterialCost.create(base.coins, base.scrap + floori(refund / 2.0), base.essence, base.core)


## Troca um atributo por outro, sorteado de novo.
func reforge(character: CharacterData, item: ItemData, affix_index: int) -> Error:
	var cost: MaterialCost = catalog.forge.get_reforge_cost(item.rarity)
	if affix_index < 0 or affix_index >= item.affixes.size() or not can_pay(character, cost):
		return ERR_UNAVAILABLE
	var affix: ItemData.Affix = ItemRoller.roll_affix(catalog, item, _rng)
	if affix == null:
		return ERR_UNAVAILABLE
	return await _change(character, item, cost, func(target: ItemData) -> void:
		target.affixes[affix_index] = affix
		character.add_stat(&"items_reforged", 1)
	)


func enchant(character: CharacterData, item: ItemData, enchant_definition: EnchantDefinition) -> Error:
	var cost: MaterialCost = catalog.forge.enchant_cost
	if (
		not enchant_definition.allows(catalog.get_base(item).slot)
		or item.enchant_id == enchant_definition.id or not can_pay(character, cost)
	):
		return ERR_UNAVAILABLE
	return await _change(character, item, cost, func(target: ItemData) -> void:
		target.enchant_id = enchant_definition.id
		character.add_stat(&"items_enchanted", 1)
	)


func get_craft_cost(uses_core: bool) -> MaterialCost:
	return catalog.forge.craft_core_cost if uses_core else catalog.forge.craft_cost


## Peça do nível do personagem, no espaço escolhido. Vai para o inventário.
func craft(character: CharacterData, slot: int, uses_core: bool) -> Error:
	var cost: MaterialCost = get_craft_cost(uses_core)
	if is_full(character) or not can_pay(character, cost):
		return ERR_UNAVAILABLE
	var request: ItemRoller.Request = ItemRoller.Request.new()
	request.level = character.level
	request.class_id = character.class_id
	request.slot = slot
	request.allows_sets = false
	request.minimum_rarity = ItemRarityTable.Rarity.EPIC if uses_core else ItemRarityTable.Rarity.UNCOMMON
	var item: ItemData = ItemRoller.roll(catalog, request, _rng)
	if item == null:
		return ERR_UNAVAILABLE
	return await _progress.commit(character, func() -> void:
		_pay(character, cost)
		character.inventory.append(item)
		character.add_stat(&"items_crafted", 1)
	)


## O estoque muda depois de cada partida.
func needs_restock(character: CharacterData) -> bool:
	return character.shop_run != _count_outings(character)


## Uma peça simples de cada tipo, no nível do personagem e só da classe dele.
func restock(character: CharacterData) -> Error:
	var stock: Array[ItemData] = []
	for slot: int in ItemDefinition.SLOT_COUNT:
		var request: ItemRoller.Request = ItemRoller.Request.new()
		request.level = character.level
		request.class_id = character.class_id
		request.slot = slot
		request.allows_sets = false
		request.maximum_rarity = catalog.shop.maximum_rarity
		var item: ItemData = ItemRoller.roll(catalog, request, _rng)
		if item != null:
			stock.append(item)
	return await _progress.commit(character, func() -> void:
		character.shop_stock = stock
		character.shop_run = _count_outings(character)
	)


func _count_outings(character: CharacterData) -> int:
	return character.get_metric(&"runs") + character.get_metric(&"hunts")


func can_buy(character: CharacterData, item: ItemData) -> bool:
	return item in character.shop_stock and not is_full(character) and character.coins >= catalog.shop.get_price(item)


func buy(character: CharacterData, item: ItemData) -> Error:
	if not can_buy(character, item):
		return ERR_UNAVAILABLE
	return await _progress.commit(character, func() -> void:
		character.coins -= catalog.shop.get_price(item)
		character.shop_stock.erase(item)
		character.inventory.append(item)
		character.add_stat(&"items_bought", 1)
	)


## Peças equipadas e protegidas nunca são vendidas.
func sell(character: CharacterData, items: Array[ItemData]) -> Error:
	var targets: Array[ItemData] = items.filter(func(item: ItemData) -> bool:
		return item in character.inventory and not item.is_locked
	)
	if targets.is_empty():
		return ERR_UNAVAILABLE
	return await _progress.commit(character, func() -> void:
		for item: ItemData in targets:
			character.inventory.erase(item)
			character.coins += catalog.shop.get_sell_value(item)
			character.add_stat(&"items_sold", 1)
	)


func _pay(character: CharacterData, cost: MaterialCost) -> void:
	_progress.grant(character, cost.get_amounts(), -1)


func _change(character: CharacterData, item: ItemData, cost: MaterialCost, change: Callable) -> Error:
	return await _progress.commit(character, func() -> void:
		_pay(character, cost)
		change.call(item)
	)
