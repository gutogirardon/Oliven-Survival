class_name ProgressService
extends RefCounted
## Único lugar que altera o progresso permanente. Cada operação é gravada por
## inteiro; se a gravação falhar, o personagem volta ao estado anterior.

signal changed(character: CharacterData)
signal achievement_unlocked(achievement: AchievementDefinition)

var _save: Callable
var _rules: GameRules
var _achievements: Array[AchievementDefinition]
var _is_busy: bool = false


## save recebe o personagem e devolve Error, podendo ser assíncrono.
func _init(save: Callable, rules: GameRules, achievements: Array[AchievementDefinition]) -> void:
	_save = save
	_rules = rules
	_achievements = achievements


## Coleção, deck, olivas e equipamento iniciais. Também converte personagens de
## versões anteriores. Falso se já estava pronto.
func prepare(character: CharacterData, class_definition: ClassDefinition, deck_name: String) -> bool:
	var is_new: bool = character.collection.is_empty()
	if not is_new and character.format >= CharacterData.FORMAT:
		return false
	if is_new:
		var ids: Array[StringName] = []
		for card: CardDefinition in class_definition.starting_cards:
			ids.append(card.id)
			character.collection[card.id] = 1
		character.decks = [DeckData.new(deck_name, ids)]
		character.active_deck = 0
		character.coins = _rules.starting_coins
	# As cartas do deck agora valem ao mesmo tempo, e há um limite por nível.
	for deck: DeckData in character.decks:
		deck.card_ids = deck.card_ids.slice(0, get_deck_capacity(character))
	character.format = CharacterData.FORMAT
	character.inventory_size = maxi(character.inventory_size, ContentDB.items.forge.base_inventory)
	character.equipment.resize(ItemDefinition.SLOT_COUNT)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for slot: ItemDefinition.Slot in [ItemDefinition.Slot.WEAPON, ItemDefinition.Slot.ARMOR]:
		if character.equipment[slot] == null:
			for base: ItemDefinition in ContentDB.items.bases.values():
				if (
					base.slot == slot and base.min_level == 1 and base.set_id.is_empty()
					and (base.class_id.is_empty() or base.class_id == character.class_id)
				):
					character.equipment[slot] = ItemRoller.create(ContentDB.items, base, 0, 1, rng)
					break
	return true


func get_deck_capacity(character: CharacterData) -> int:
	return DeckRules.get_capacity(character.level, _rules)


func get_break_value(card: CardDefinition) -> int:
	return _rules.card_break_values[card.rarity]


func check_deck(character: CharacterData, deck: DeckData) -> DeckRules.Problem:
	return DeckRules.check(deck.card_ids, character.collection, 1, get_deck_capacity(character))


## Até que nível de masmorra o personagem pode escolher neste mapa.
func get_dungeon_limit(character: CharacterData, arena: ArenaDefinition) -> int:
	var best: int = character.get_metric(StringName("dungeon_%s" % arena.id))
	var limit: int = arena.base_level if best == 0 else best + _rules.dungeon_unlock_step
	return clampi(limit, arena.base_level, _rules.max_dungeon_level)


func can_break(character: CharacterData, card: CardDefinition) -> bool:
	if character.card_copies.get(card.id, 0) > 0:
		return true
	return character.collection.has(card.id) and character.collection.size() > _rules.collection_min_cards


func get_decks_with(character: CharacterData, card_id: StringName) -> Array[DeckData]:
	return character.decks.filter(func(deck: DeckData) -> bool: return card_id in deck.card_ids)


## Gasta primeiro uma cópia repetida. Sem cópias, a carta sai da coleção e de
## todos os decks, e perde o nível.
func break_card(character: CharacterData, card: CardDefinition) -> Error:
	if not can_break(character, card):
		return ERR_UNAVAILABLE
	return await commit(character, func() -> void:
		if character.card_copies.get(card.id, 0) > 0:
			character.card_copies[card.id] -= 1
		else:
			character.collection.erase(card.id)
			for deck: DeckData in character.decks:
				deck.card_ids.erase(card.id)
		character.coins += get_break_value(card)
		character.add_stat(&"cards_broken", 1)
	)


## O deck novo começa como cópia do ativo, já pronto para ajustar.
func create_deck(character: CharacterData, deck_name: String) -> Error:
	if character.decks.size() >= _rules.max_decks:
		return ERR_UNAVAILABLE
	return await commit(character, func() -> void:
		var source: DeckData = character.get_active_deck()
		var ids: Array[StringName] = []
		if source != null:
			ids = source.card_ids
		character.decks.append(DeckData.new(DeckRules.normalize_name(deck_name), ids))
		character.active_deck = character.decks.size() - 1
	)


func rename_deck(character: CharacterData, index: int, deck_name: String) -> Error:
	var clean: String = DeckRules.normalize_name(deck_name)
	if clean.is_empty() or not _has_deck(character, index):
		return ERR_INVALID_PARAMETER
	return await commit(character, func() -> void: character.decks[index].name = clean)


func delete_deck(character: CharacterData, index: int) -> Error:
	if character.decks.size() <= 1 or not _has_deck(character, index):
		return ERR_UNAVAILABLE
	return await commit(character, func() -> void:
		character.decks.remove_at(index)
		if character.active_deck > index or character.active_deck >= character.decks.size():
			character.active_deck -= 1
	)


func select_deck(character: CharacterData, index: int) -> Error:
	if not _has_deck(character, index):
		return ERR_INVALID_PARAMETER
	return await commit(character, func() -> void: character.active_deck = index)


## Põe ou tira a carta do deck ativo. Um deck pode ficar incompleto enquanto é
## montado; só não pode ser usado assim.
func toggle_card(character: CharacterData, card_id: StringName) -> Error:
	var deck: DeckData = character.get_active_deck()
	if deck == null or not character.collection.has(card_id):
		return ERR_INVALID_PARAMETER
	var is_in_deck: bool = card_id in deck.card_ids
	if not is_in_deck and deck.card_ids.size() >= get_deck_capacity(character):
		return ERR_UNAVAILABLE
	return await commit(character, func() -> void:
		if is_in_deck:
			deck.card_ids.erase(card_id)
		else:
			deck.card_ids.append(card_id)
	)


## Contabiliza a partida uma única vez, mesmo que seja chamado de novo.
func apply_result(character: CharacterData, result: RunResult) -> Error:
	if not result.run_id.is_empty() and character.last_run_id == result.run_id:
		return ERR_ALREADY_EXISTS
	return await commit(character, func() -> void:
		character.last_run_id = result.run_id
		character.coins += result.coins
		character.add_stat(&"coins_earned", result.coins + result.materials.get(&"coins", 0))
		character.add_stat(&"kills", result.kills)
		character.add_stat(&"damage", result.damage)
		character.add_stat(&"seconds", result.seconds)
		for enemy_id: StringName in result.kills_by_enemy:
			character.add_stat(StringName("kills_%s" % enemy_id), result.kills_by_enemy[enemy_id])
		_grant_cards(character, result)
		_grant_items(character, result)
		grant_experience(character, result.experience)
		grant(character, result.materials)
		_advance_quests(character, result.events)
		if result.is_hunt:
			_record_hunt(character, result)
		else:
			_record_dungeon(character, result)
		_grant_bestiary_cards(character, result)
	)


func _record_dungeon(character: CharacterData, result: RunResult) -> void:
	character.add_stat(&"runs", 1)
	character.raise_stat(&"best_wave", result.wave)
	character.raise_stat(&"best_dungeon", result.dungeon_level)
	character.raise_stat(&"best_kills", result.kills)
	if result.is_victory:
		character.add_stat(&"victories", 1)
		character.add_stat(StringName("wins_%s" % result.arena_id), 1)
		character.raise_stat(StringName("dungeon_%s" % result.arena_id), result.dungeon_level)


func _record_hunt(character: CharacterData, result: RunResult) -> void:
	character.raise_stat(StringName("depth_%s" % result.arena_id), result.floor_number)
	character.add_stat(&"hunt_kills", result.kills)
	character.add_stat(&"hunt_seconds", result.seconds)
	character.add_stat(&"rifts", result.events.get(QuestEvent.RIFT, 0))
	if result.boss_charge >= 0:
		character.stats[StringName("charge_%s" % result.arena_id)] = result.boss_charge
	if result.is_last:
		character.add_stat(&"hunts", 1)


func _advance_quests(character: CharacterData, events: Dictionary[StringName, int]) -> void:
	for quest: QuestDefinition in ContentDB.get_all_quests():
		if character.quests.has(quest.id):
			character.quests[quest.id] = mini(quest.count, character.quests[quest.id] + events.get(quest.get_event(), 0))


## Dano extra contra cada monstro já estudado.
func get_slayer(character: CharacterData) -> Dictionary[StringName, float]:
	var slayer: Dictionary[StringName, float] = {}
	for entry: EnemyDefinition in ContentDB.get_bestiary():
		var bonus: float = ContentDB.bestiary.get_damage_bonus(get_bestiary_tier(character, entry))
		if bonus > 0.0:
			slayer[entry.id] = bonus
	return slayer


func get_bestiary_tier(character: CharacterData, enemy: EnemyDefinition) -> int:
	return ContentDB.bestiary.get_tier(character.get_metric(StringName("kills_%s" % enemy.id)), enemy is BossDefinition)


## Na hora: o guia não espera a gravação para seguir.
func set_tutorial_step(character: CharacterData, step: int) -> void:
	character.tutorial_step = step
	await commit(character, func() -> void: pass)


func set_title(character: CharacterData, enemy_id: StringName) -> Error:
	return await commit(character, func() -> void: character.title = enemy_id)


## A carta do monstro vem uma vez só, ao chegar à marca.
func _grant_bestiary_cards(character: CharacterData, result: RunResult) -> void:
	for entry: EnemyDefinition in ContentDB.get_bestiary():
		var stat: StringName = StringName("bestiary_%s" % entry.id)
		if (
			entry.card != null and character.get_metric(stat) == 0
			and get_bestiary_tier(character, entry) >= BestiaryRules.Tier.CARD
		):
			character.add_stat(stat, 1)
			character.add_stat(&"bestiary_cards", 1)
			result.cards.append(entry.card.id)
			if grant_card(character, entry.card.id):
				result.new_cards.append(entry.card.id)


## Carta inédita entra na coleção; repetida vira uma cópia, usada para subir o nível.
func _grant_cards(character: CharacterData, result: RunResult) -> void:
	result.new_cards.clear()
	for card_id: StringName in result.cards:
		var card: CardDefinition = ContentDB.get_card(card_id)
		if card == null:
			continue
		if not grant_card(character, card_id):
			continue
		result.new_cards.append(card_id)
		if ContentDB.get_card_source(card_id) == null:
			continue
		var found: StringName = StringName("found_%s" % card_id)
		# Quebrar e achar de novo não conta duas vezes.
		if character.get_metric(found) == 0:
			character.add_stat(&"boss_cards", 1)
		character.add_stat(found, 1)


## Verdadeiro se a carta é nova; senão, vira uma cópia.
func grant_card(character: CharacterData, card_id: StringName) -> bool:
	if character.collection.has(card_id):
		character.card_copies[card_id] = character.card_copies.get(card_id, 0) + 1
		return false
	character.collection[card_id] = 1
	return true


## Cópias e olivas para o próximo nível da carta; vazio se já está no máximo.
func get_card_upgrade_cost(character: CharacterData, card: CardDefinition) -> Vector2i:
	var card_level: int = character.collection.get(card.id, 0)
	if card_level < 1 or (card.max_level > 0 and card_level >= card.max_level):
		return Vector2i.ZERO
	var copies: int = _rules.card_copies[mini(card_level, _rules.card_copies.size()) - 1]
	return Vector2i(copies, _rules.card_upgrade_coins[card.rarity] * card_level)


func can_upgrade_card(character: CharacterData, card: CardDefinition) -> bool:
	var cost: Vector2i = get_card_upgrade_cost(character, card)
	return cost.x > 0 and character.card_copies.get(card.id, 0) >= cost.x and character.coins >= cost.y


func upgrade_card(character: CharacterData, card: CardDefinition) -> Error:
	if not can_upgrade_card(character, card):
		return ERR_UNAVAILABLE
	return await commit(character, func() -> void:
		var cost: Vector2i = get_card_upgrade_cost(character, card)
		character.card_copies[card.id] -= cost.x
		character.coins -= cost.y
		character.collection[card.id] += 1
		character.add_stat(&"cards_upgraded", 1)
	)


func grant_experience(character: CharacterData, amount: int) -> void:
	var track: ExperienceTrack = ExperienceTrack.new(
		ContentDB.experience, character.level, character.experience, _rules.max_level
	)
	track.add(amount)
	character.level = track.level
	character.experience = track.current


## O que não cabe no inventário é reciclado na hora, do pior para o melhor.
func _grant_items(character: CharacterData, result: RunResult) -> void:
	var catalog: ItemCatalog = ContentDB.items
	var incoming: Array[ItemData] = result.items.duplicate()
	incoming.sort_custom(func(a: ItemData, b: ItemData) -> bool: return catalog.get_score(a) > catalog.get_score(b))
	result.recycled = 0
	for item: ItemData in incoming:
		character.add_stat(&"items_found", 1)
		if item.rarity >= ItemRarityTable.Rarity.LEGENDARY:
			character.add_stat(&"legendary_found", 1)
		if character.inventory.size() < character.inventory_size:
			character.inventory.append(item)
		else:
			result.recycled += 1
			grant(character, catalog.forge.recycle[item.rarity].get_amounts())


## Soma olivas e materiais.
func grant(character: CharacterData, amounts: Dictionary[StringName, int], factor: int = 1) -> void:
	for id: StringName in amounts:
		if id == &"coins":
			character.coins += amounts[id] * factor
		else:
			character.materials[id] = character.materials.get(id, 0) + amounts[id] * factor


## Altera, premia conquistas alcançadas e grava, tudo de uma vez.
func commit(character: CharacterData, change: Callable) -> Error:
	if _is_busy:
		return ERR_BUSY
	_is_busy = true
	var before: Dictionary = character.to_dictionary().duplicate(true)
	change.call()
	var unlocked: Array[AchievementDefinition] = _unlock_achievements(character)
	var error: Error = await _save.call(character)
	_is_busy = false
	if error != OK:
		character.restore(before)
		push_error("Falha ao gravar o progresso: %s" % error_string(error))
		return error
	changed.emit(character)
	for achievement: AchievementDefinition in unlocked:
		achievement_unlocked.emit(achievement)
	return OK


func _unlock_achievements(character: CharacterData) -> Array[AchievementDefinition]:
	var unlocked: Array[AchievementDefinition] = []
	for achievement: AchievementDefinition in _achievements:
		if character.achievements.has(achievement.id):
			continue
		if character.get_metric(achievement.metric) >= achievement.target:
			character.achievements[achievement.id] = int(Time.get_unix_time_from_system())
			character.coins += achievement.reward_coins
			character.add_stat(&"coins_earned", achievement.reward_coins)
			unlocked.append(achievement)
	return unlocked


func _has_deck(character: CharacterData, index: int) -> bool:
	return index >= 0 and index < character.decks.size()
