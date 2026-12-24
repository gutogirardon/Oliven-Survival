extends GutTest
## Sorteio, valores, equipamentos, conjuntos e as cinco funções da ferreira.

const Slot = ItemDefinition.Slot

var _catalog: ItemCatalog
var _items: ItemService
var _progress: ProgressService
var _character: CharacterData
var _rng: RandomNumberGenerator


func before_each() -> void:
	_catalog = ContentDB.items
	_progress = ProgressService.new(func(_target: CharacterData) -> Error: return OK, ContentDB.rules, [])
	_items = ItemService.new(_progress, _catalog)
	_character = CharacterData.create(0, "Mira", &"knight")
	_progress.prepare(_character, ContentDB.get_class_definition(&"knight"), "Inicial")
	_rng = RandomNumberGenerator.new()
	_rng.seed = 11


func test_rarity_follows_the_requested_table() -> void:
	var count: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
	var total: int = 200000
	for _index: int in total:
		count[_catalog.rarities.roll(_rng)] += 1
	for index: int in 6:
		assert_almost_eq(100.0 * count[index] / total, [50.0, 28.0, 15.0, 5.0, 1.8, 0.2][index], 0.45)


func test_luck_only_raises_rare_and_better() -> void:
	var normal: float = 0.0
	var lucky: float = 0.0
	for _index: int in 40000:
		normal += float(_catalog.rarities.roll(_rng) >= 2)
		lucky += float(_catalog.rarities.roll(_rng, 3.0) >= 2)
	assert_almost_eq(normal / 40000.0, 0.22, 0.01)
	assert_almost_eq(lucky / 40000.0, 0.66 / 1.44, 0.015)


func test_items_have_one_to_six_different_affixes() -> void:
	for rarity: int in 6:
		for base: ItemDefinition in _catalog.bases.values():
			var item: ItemData = ItemRoller.create(_catalog, base, rarity, 10, _rng)
			assert_eq(item.affixes.size(), rarity + 1, base.id)
			var seen: Array[StringName] = []
			for affix: ItemData.Affix in item.affixes:
				assert_does_not_have(seen, affix.id)
				seen.append(affix.id)
				assert_true((_catalog.affixes[affix.id] as AffixDefinition).allows(base.slot))


func test_weapon_close_to_the_example() -> void:
	var sword: ItemDefinition = _catalog.bases[&"sword_2"]
	assert_almost_eq(_catalog.get_main_value(ItemRoller.create(_catalog, sword, 2, 10, _rng)), 42.0, 1.5)
	assert_almost_eq(_catalog.get_main_value(ItemRoller.create(_catalog, sword, 3, 10, _rng)), 48.0, 1.5)


func test_drops_respect_class_dungeon_and_level() -> void:
	var request: ItemRoller.Request = ItemRoller.Request.new()
	request.class_id = &"druid"
	request.arena_id = &"grove"
	request.level = 5
	request.luck = 20.0
	var sets: int = 0
	var slots: Dictionary[int, bool] = {}
	for _index: int in 3000:
		var base: ItemDefinition = _catalog.get_base(ItemRoller.roll(_catalog, request, _rng))
		assert_true(base.class_id in [&"", &"druid"])
		assert_true(base.arena_id in [&"", &"grove"])
		assert_true(base.min_level <= 5)
		sets += int(not base.set_id.is_empty())
		slots[base.slot] = true
	assert_gt(sets, 100)
	assert_eq(slots.size(), 8, "as oito peças caem")


func test_equip_swaps_and_changes_the_character() -> void:
	var before: float = ItemText.create_stats(_character, _character.get_worn_items()).get_value(StatBlock.Stat.POWER)
	var old: ItemData = _character.equipment[Slot.WEAPON]
	var sword: ItemData = _give(&"sword_2", 3, 10)
	assert_eq(await _items.equip(_character, sword), OK)
	assert_eq(_character.equipment[Slot.WEAPON], sword)
	assert_has(_character.inventory, old)
	var after: float = ItemText.create_stats(_character, _character.get_worn_items()).get_value(StatBlock.Stat.POWER)
	assert_gt(after, before + 30.0)
	assert_eq(await _items.unequip(_character, Slot.WEAPON), OK)
	assert_null(_character.equipment[Slot.WEAPON])
	assert_ne(await _items.equip(_character, _give(&"wand_1", 0, 1)), OK, "varinha é do feiticeiro")


func test_set_bonuses_by_piece_count() -> void:
	var pieces: Array[ItemData] = []
	for id: StringName in [&"vigil_helmet", &"vigil_armor", &"vigil_gloves", &"vigil_boots"]:
		var item: ItemData = ItemRoller.create(_catalog, _catalog.bases[id], 2, 1, _rng)
		item.affixes.clear()
		pieces.append(item)
	var build: CharacterBuild = CharacterBuild.new()
	build.items = pieces.slice(0, 1)
	assert_almost_eq(_get_stat(build, StatBlock.Stat.MAX_HEALTH), 100.0, 0.01)
	build.items = pieces.slice(0, 2)
	assert_almost_eq(_get_stat(build, StatBlock.Stat.MAX_HEALTH), 115.0, 0.01, "2 peças: +15% de vida")
	var plain: float = 0.0
	for item: ItemData in pieces.slice(0, 3):
		plain += _catalog.get_main_value(item)
	build.items = pieces.slice(0, 3)
	assert_almost_eq(_get_stat(build, StatBlock.Stat.ARMOR), plain * 1.2, 0.01, "3 peças: +20% de defesa")
	assert_false(build.has_special(ItemPower.Special.GUARDIAN, _catalog))
	build.items = pieces
	assert_true(build.has_special(ItemPower.Special.GUARDIAN, _catalog), "4 peças: guardião")


func test_upgrade_goes_from_zero_to_ten_and_costs_more_each_time() -> void:
	_fill_wallet()
	var item: ItemData = _character.equipment[Slot.WEAPON]
	var start: float = _catalog.get_main_value(item)
	var last_cost: int = 0
	for level: int in range(1, 11):
		var cost: MaterialCost = _catalog.forge.get_upgrade_cost(item.upgrade, item.rarity)
		assert_gt(cost.coins, last_cost)
		last_cost = cost.coins
		assert_eq(await _items.upgrade(_character, item), OK)
		assert_eq(item.upgrade, level)
	assert_almost_eq(_catalog.get_main_value(item), start * 2.0, 0.01)
	assert_ne(await _items.upgrade(_character, item), OK, "+10 é o limite")


func test_recycle_gives_materials_and_spares_protected_items() -> void:
	var junk: ItemData = _give(&"ring_1", 0, 1)
	var kept: ItemData = _give(&"ring_1", 4, 1)
	kept.is_locked = true
	var worn: ItemData = _character.equipment[Slot.WEAPON]
	assert_eq(await _items.recycle(_character, [junk, kept, worn]), OK)
	assert_does_not_have(_character.inventory, junk)
	assert_has(_character.inventory, kept)
	assert_eq(_character.equipment[Slot.WEAPON], worn)
	assert_eq(_character.materials[&"scrap"], 2)


func test_reforge_changes_only_the_chosen_affix() -> void:
	_fill_wallet()
	var item: ItemData = _give(&"armor_2", 3, 10)
	var before: Array[StringName] = []
	for affix: ItemData.Affix in item.affixes:
		before.append(affix.id)
	assert_eq(await _items.reforge(_character, item, 1), OK)
	assert_eq(item.affixes.size(), 4)
	assert_does_not_have(before, item.affixes[1].id)
	for index: int in [0, 2, 3]:
		assert_eq(item.affixes[index].id, before[index])


func test_enchant_respects_the_slot() -> void:
	_fill_wallet()
	var item: ItemData = _give(&"amulet_1", 1, 1)
	assert_ne(await _items.enchant(_character, item, _catalog.enchants[&"thorns"]), OK)
	assert_eq(await _items.enchant(_character, item, _catalog.enchants[&"phoenix"]), OK)
	assert_eq(item.enchant_id, &"phoenix")
	for slot: int in ItemDefinition.SLOT_COUNT:
		var options: int = 0
		for enchant: EnchantDefinition in ContentDB.get_enchants():
			options += int(enchant.allows(slot))
		assert_gt(options, 0, "toda peça tem algum encantamento")


func test_craft_makes_the_chosen_piece_at_the_character_level() -> void:
	_fill_wallet()
	_character.level = 12
	for slot: int in ItemDefinition.SLOT_COUNT:
		assert_eq(await _items.craft(_character, slot, slot % 2 == 0), OK)
		var item: ItemData = _character.inventory[-1]
		assert_eq(_catalog.get_base(item).slot, slot)
		assert_eq(item.level, 12)
		assert_true(item.rarity >= (3 if slot % 2 == 0 else 1))
	_character.materials.clear()
	assert_ne(await _items.craft(_character, 0, false), OK, "sem materiais")


func test_full_bag_recycles_the_worst_and_can_grow() -> void:
	_character.inventory_size = 3
	var result: RunResult = RunResult.new()
	result.run_id = "x"
	for rarity: int in [0, 4, 1, 3, 0]:
		result.items.append(ItemRoller.create(_catalog, _catalog.bases[&"ring_1"], rarity, 5, _rng))
	assert_eq(await _progress.apply_result(_character, result), OK)
	assert_eq(_character.inventory.size(), 3)
	assert_eq(result.recycled, 2)
	assert_eq(_character.inventory[0].rarity, 4, "os melhores ficam")
	assert_eq(_character.materials[&"scrap"], 4)
	_character.inventory_size = 30
	_fill_wallet()
	assert_eq(await _items.expand(_character), OK)
	assert_eq(_character.inventory_size, 40)


func test_merchant_only_sells_simple_gear() -> void:
	for level: int in [1, 12, 40]:
		_character.level = level
		for _index: int in 30:
			assert_eq(await _items.restock(_character), OK)
			assert_eq(_character.shop_stock.size(), 8)
			for slot: int in 8:
				var item: ItemData = _character.shop_stock[slot]
				assert_eq(_catalog.get_base(item).slot, slot, "uma peça de cada")
				assert_true(item.rarity <= ItemRarityTable.Rarity.UNCOMMON)
				assert_eq(item.level, level)
				assert_true(_catalog.get_base(item).set_id.is_empty())
				assert_true(_items.can_wear(_character, item))
				assert_lt(_catalog.shop.get_sell_value(item) * 2, _catalog.shop.get_price(item), "revender não dá lucro")


func test_buying_and_selling_gear() -> void:
	await _items.restock(_character)
	assert_false(_items.needs_restock(_character))
	var item: ItemData = _character.shop_stock[0]
	var price: int = _catalog.shop.get_price(item)
	_character.coins = price - 1
	assert_ne(await _items.buy(_character, item), OK)
	_character.coins = price
	assert_eq(await _items.buy(_character, item), OK)
	assert_eq(_character.coins, 0)
	assert_eq(_character.shop_stock.size(), 7)
	assert_ne(await _items.buy(_character, item), OK, "só havia um")
	var kept: ItemData = _give(&"ring_1", 4, 10)
	kept.is_locked = true
	assert_eq(await _items.sell(_character, [item, kept, _character.equipment[Slot.WEAPON]]), OK)
	assert_eq(_character.inventory, [kept] as Array[ItemData])
	assert_not_null(_character.equipment[Slot.WEAPON])
	assert_eq(_character.coins, _catalog.shop.get_sell_value(item))
	var copy: CharacterData = CharacterData.from_dictionary(_character.to_dictionary())
	assert_eq(copy.shop_stock.size(), 7, "o estoque fica salvo")
	_character.add_stat(&"runs", 1)
	assert_true(_items.needs_restock(_character), "novo depois da partida")


func test_items_survive_the_save() -> void:
	var item: ItemData = _give(&"vigil_armor", 5, 33)
	item.upgrade = 7
	item.enchant_id = &"aegis"
	var text: String = JSON.stringify(_character.to_dictionary())
	var copy: CharacterData = CharacterData.from_dictionary(JSON.parse_string(text) as Dictionary)
	assert_eq(JSON.stringify(copy.to_dictionary()), text)
	assert_almost_eq(_catalog.get_main_value(copy.inventory[-1]), _catalog.get_main_value(item), 0.001)


func test_every_item_text_exists() -> void:
	for base: ItemDefinition in _catalog.bases.values():
		assert_ne(tr(base.name_key), String(base.name_key))
		assert_not_null(base.icon, base.id)
		if not base.set_id.is_empty():
			assert_has(_catalog.sets, base.set_id)
	for item_set: ItemSetDefinition in _catalog.sets.values():
		for bonus: ItemSetBonus in item_set.bonuses:
			assert_ne(tr(bonus.description_key), String(bonus.description_key))
	for enchant: EnchantDefinition in _catalog.enchants.values():
		assert_ne(tr(enchant.description_key), String(enchant.description_key))
	for slot: StringName in ItemDefinition.SLOT_KEYS + ItemRarityTable.NAME_KEYS:
		assert_ne(tr(slot), String(slot))


func _get_stat(build: CharacterBuild, stat: StatBlock.Stat) -> float:
	var stats: StatBlock = PlayerDefinition.new().create_stats()
	build.apply(stats, AttackLoadout.new(stats, 0.6), _catalog, ContentDB.rules)
	return stats.get_value(stat)


func _give(base_id: StringName, rarity: int, level: int) -> ItemData:
	var item: ItemData = ItemRoller.create(_catalog, _catalog.bases[base_id], rarity, level, _rng)
	_character.inventory.append(item)
	return item


func _fill_wallet() -> void:
	_character.coins = 100000
	for id: StringName in [&"scrap", &"essence", &"core"]:
		_character.materials[id] = 1000
