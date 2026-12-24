extends GutTest
## Olivas, coleção, decks, resultado e conquistas, sem disco.

var _service: ProgressService
var _character: CharacterData
var _saves: int = 0
var _save_error: Error = OK


func before_each() -> void:
	_saves = 0
	_save_error = OK
	_service = ProgressService.new(_save, ContentDB.rules, ContentDB.get_all_achievements())
	_character = CharacterData.create(0, "Mira", &"knight")
	_service.prepare(_character, ContentDB.get_class_definition(&"knight"), "Inicial")


func test_every_class_starts_with_a_playable_deck_of_twelve() -> void:
	for definition: ClassDefinition in ContentDB.get_all_classes():
		var character: CharacterData = CharacterData.create(0, "Mira", definition.id)
		assert_true(_service.prepare(character, definition, "Inicial"))
		assert_eq(character.collection.size(), 12, definition.id)
		assert_eq(_service.check_deck(character, character.get_active_deck()), DeckRules.Problem.NONE)
		assert_false(_service.prepare(character, definition, "Inicial"), "não repete")


func test_old_save_without_progress_loads_and_is_prepared() -> void:
	var old: CharacterData = CharacterData.from_dictionary({
		"id": "a", "slot": 1, "name": "Antigo", "class_id": "monk", "created_at": 5,
	})
	assert_true(_service.prepare(old, ContentDB.get_class_definition(&"monk"), "Inicial"))
	assert_eq(old.name, "Antigo")
	assert_eq(old.decks.size(), 1)
	assert_eq(old.level, 1)
	assert_not_null(old.equipment[ItemDefinition.Slot.WEAPON])


func test_character_from_the_village_version_is_converted() -> void:
	# Formato 1: coleção em lista, sem nível nem itens, e deck maior que o limite.
	var cards: Array = []
	for card: CardDefinition in ContentDB.get_all_cards():
		cards.append(String(card.id))
	var old: CharacterData = CharacterData.from_dictionary({
		"id": "b", "slot": 0, "name": "Veterana", "class_id": "druid", "coins": 321.0,
		"collection": cards, "decks": [{"name": "Tudo", "cards": cards}], "stats": {"kills": 900.0},
	})
	assert_eq(old.collection.size(), ContentDB.get_all_cards().size())
	assert_true(_service.prepare(old, ContentDB.get_class_definition(&"druid"), "Inicial"))
	assert_eq(old.coins, 321)
	assert_eq(old.collection[&"fireball"], 1)
	assert_eq(old.decks[0].card_ids.size(), 12, "o limite do nível 1")
	assert_eq(_service.check_deck(old, old.decks[0]), DeckRules.Problem.NONE)
	assert_eq(old.get_worn_items().size(), 2)
	assert_eq(old.get_metric(&"kills"), 900)
	assert_false(_service.prepare(old, ContentDB.get_class_definition(&"druid"), "Inicial"))


func test_card_levels_up_with_copies() -> void:
	var sword: CardDefinition = ContentDB.get_card(&"sword")
	_character.coins = 1000
	assert_ne(await _service.upgrade_card(_character, sword), OK, "sem cópias")
	_character.card_copies[&"sword"] = 3
	assert_eq(await _service.upgrade_card(_character, sword), OK)
	assert_eq(await _service.upgrade_card(_character, sword), OK)
	assert_eq(_character.collection[&"sword"], 3)
	assert_eq(_character.card_copies[&"sword"], 0)
	assert_eq(_character.coins, 1000 - 45 - 90)


func test_deck_slots_grow_with_the_level() -> void:
	assert_eq(DeckRules.get_capacity(1, ContentDB.rules), 12)
	assert_eq(DeckRules.get_capacity(6, ContentDB.rules), 13)
	assert_eq(DeckRules.get_capacity(60, ContentDB.rules), 20)


func test_level_is_permanent_and_dungeons_unlock() -> void:
	var arena: ArenaDefinition = ContentDB.get_arena(&"ruins")
	assert_eq(_service.get_dungeon_limit(_character, arena), 1)
	var result: RunResult = _create_result()
	result.experience = ContentDB.experience.get_required(1) + ContentDB.experience.get_required(2) + 5
	result.dungeon_level = 1
	await _service.apply_result(_character, result)
	assert_eq(_character.level, 3)
	assert_eq(_character.experience, 5)
	assert_eq(_service.get_dungeon_limit(_character, arena), 4)
	assert_eq(_service.get_dungeon_limit(_character, ContentDB.get_arena(&"ash")), 8, "cada masmorra tem o seu")


func test_save_keeps_everything() -> void:
	_character.add_stat(&"kills", 7)
	_character.achievements[&"first_run"] = 99
	var text: String = JSON.stringify(_character.to_dictionary())
	var copy: CharacterData = CharacterData.from_dictionary(JSON.parse_string(text) as Dictionary)
	assert_eq(JSON.stringify(copy.to_dictionary()), text)
	assert_eq(copy.get_metric(&"kills"), 7)


func test_breaking_respects_the_minimum_and_leaves_the_decks() -> void:
	var sword: CardDefinition = ContentDB.get_card(&"sword")
	assert_ne(await _service.break_card(_character, sword), OK, "só tem 12")
	_character.collection[&"fireball"] = 1
	_character.coins = 0
	assert_eq(_service.get_decks_with(_character, &"sword").size(), 1)
	assert_eq(await _service.break_card(_character, sword), OK)
	assert_eq(_character.coins, 25)
	assert_eq(_character.collection.size(), 12)
	assert_eq(_service.check_deck(_character, _character.get_active_deck()), DeckRules.Problem.NONE)


func test_decks_can_be_created_renamed_selected_and_deleted() -> void:
	assert_ne(await _service.delete_deck(_character, 0), OK, "sempre resta um")
	assert_eq(await _service.create_deck(_character, "  Área   total "), OK)
	assert_eq(_character.active_deck, 1)
	assert_eq(_character.get_active_deck().name, "Área total")
	# A cópia é independente do original.
	await _service.toggle_card(_character, &"sword")
	assert_eq(_character.decks[1].card_ids.size(), 11)
	assert_eq(_character.decks[0].card_ids.size(), 12)
	assert_ne(await _service.rename_deck(_character, 1, "   "), OK)
	assert_eq(await _service.rename_deck(_character, 1, "Foco"), OK)
	assert_eq(await _service.select_deck(_character, 0), OK)
	assert_eq(await _service.delete_deck(_character, 0), OK)
	assert_eq(_character.get_active_deck().name, "Foco")
	for _index: int in 10:
		await _service.create_deck(_character, "Mais")
	assert_eq(_character.decks.size(), ContentDB.rules.max_decks)


func test_only_owned_cards_enter_a_deck() -> void:
	assert_ne(await _service.toggle_card(_character, &"fireball"), OK)


func test_deck_rules() -> void:
	var owned: Dictionary[StringName, int] = {&"a": 1, &"b": 1, &"c": 1}
	assert_eq(DeckRules.check([&"a", &"b"], owned, 2, 2), DeckRules.Problem.NONE)
	assert_eq(DeckRules.check([&"a"], owned, 2, 3), DeckRules.Problem.TOO_FEW)
	assert_eq(DeckRules.check([&"a", &"b", &"c"], owned, 1, 2), DeckRules.Problem.TOO_MANY)
	assert_eq(DeckRules.check([&"a", &"a"], owned, 1, 3), DeckRules.Problem.REPEATED)
	assert_eq(DeckRules.check([&"a", &"x"], owned, 1, 3), DeckRules.Problem.NOT_OWNED)


func test_result_is_paid_only_once() -> void:
	var result: RunResult = _create_result()
	var before: int = _character.coins
	assert_eq(await _service.apply_result(_character, result), OK)
	# 70 da partida, 10 da primeira partida, 40 das ruínas, 20 da wave 5 e 20 dos 100 abates.
	assert_eq(_character.coins, before + 160)
	assert_ne(await _service.apply_result(_character, result), OK)
	assert_eq(_character.coins, before + 160)
	assert_eq(_character.get_metric(&"runs"), 1)
	assert_eq(_character.get_metric(&"wins_ruins"), 1)
	assert_eq(_character.get_metric(&"kills_common"), 120)


func test_failed_save_undoes_everything() -> void:
	var before: String = JSON.stringify(_character.to_dictionary())
	_save_error = ERR_FILE_CANT_WRITE
	assert_eq(await _service.apply_result(_character, _create_result()), ERR_FILE_CANT_WRITE)
	assert_eq(JSON.stringify(_character.to_dictionary()), before)
	assert_push_error("Falha ao gravar")


func test_reward_grows_with_waves_victory_and_difficulty() -> void:
	var rules: GameRules = ContentDB.rules
	assert_eq(RunReward.get_coins(0, 0, false, 1, rules), 0)
	assert_eq(RunReward.get_coins(5, 100, false, 1, rules), 45)
	assert_eq(RunReward.get_coins(10, 300, true, 1, rules), 190)
	assert_eq(RunReward.get_coins(10, 300, true, 3, rules), 285)


func test_achievements_are_complete_and_reachable() -> void:
	var known: Array[StringName] = [
		&"runs", &"victories", &"kills", &"best_kills", &"best_wave", &"best_level",
		&"damage", &"items_bought", &"cards_owned", &"boss_cards", &"level", &"items_found", &"hunts", &"hunt_kills",
		&"quests_done", &"rifts", &"bestiary_cards",
		&"legendary_found", &"best_upgrade", &"kills_elite", &"best_dungeon",
	]
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		known.append(StringName("wins_%s" % arena.id))
	for enemy: EnemyDefinition in ContentDB.get_all_enemies():
		known.append(StringName("kills_%s" % enemy.id))
	assert_gt(ContentDB.get_all_achievements().size(), 10)
	for achievement: AchievementDefinition in ContentDB.get_all_achievements():
		assert_has(known, achievement.metric, achievement.id)
		assert_ne(tr(achievement.name_key), String(achievement.name_key), achievement.id)
		assert_ne(tr(achievement.description_key), String(achievement.description_key), achievement.id)
		if achievement.metric == &"cards_owned":
			assert_true(achievement.target <= ContentDB.get_all_cards().size())


func test_card_enters_the_collection_and_duplicate_becomes_a_copy() -> void:
	var first: RunResult = _create_result()
	first.cards = [&"stone_skin"]
	assert_eq(await _service.apply_result(_character, first), OK)
	assert_true(_character.collection.has(&"stone_skin"))
	assert_eq(first.new_cards, [&"stone_skin"] as Array[StringName])
	assert_eq(_character.get_metric(&"boss_cards"), 1)
	var second: RunResult = _create_result()
	second.run_id = "r2"
	second.cards = [&"stone_skin"]
	assert_eq(await _service.apply_result(_character, second), OK)
	assert_true(second.new_cards.is_empty())
	assert_eq(_character.card_copies[&"stone_skin"], 1)
	assert_eq(_character.get_metric(&"boss_cards"), 1)


func _create_result() -> RunResult:
	var result: RunResult = RunResult.new()
	result.run_id = "r1"
	result.arena_id = &"ruins"
	result.is_victory = true
	result.wave = 10
	result.kills = 120
	result.kills_by_enemy = {&"common": 120}
	result.coins = 70
	return result


func _save(_target: CharacterData) -> Error:
	_saves += 1
	return _save_error
