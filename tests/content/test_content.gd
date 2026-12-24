extends GutTest

const EXPECTED_CLASSES: Array[StringName] = [
	&"druid", &"sorcerer", &"paladin", &"knight", &"monk"
]


func test_all_classes_load_in_order() -> void:
	var ids: Array[StringName] = []
	for definition: ClassDefinition in ContentDB.get_all_classes():
		ids.append(definition.id)
	assert_eq(ids, EXPECTED_CLASSES)


func test_lookup_by_id() -> void:
	assert_eq(ContentDB.get_class_definition(&"monk").id, &"monk")
	assert_null(ContentDB.get_class_definition(&"unknown"))


func test_class_texts_exist_in_every_language() -> void:
	for locale: String in ["pt_BR", "en", "es"]:
		var translation: Translation = load("res://assets/i18n/strings.%s.translation" % locale)
		assert_not_null(translation, locale)
		for definition: ClassDefinition in ContentDB.get_all_classes():
			for key: StringName in [definition.name_key, definition.description_key]:
				assert_ne(String(translation.get_message(key)), "", "%s: %s" % [locale, key])


func test_rules_match_the_approved_design() -> void:
	var rules: GameRules = ContentDB.rules
	assert_eq(rules.deck_base_slots, 12)
	assert_eq(ContentDB.items.forge.base_inventory, 30)
	assert_eq(ContentDB.items.forge.max_upgrade, 10)
	var weights: PackedFloat32Array = ContentDB.items.rarities.weights
	for index: int in 6:
		assert_almost_eq(weights[index], [50.0, 28.0, 15.0, 5.0, 1.8, 0.2][index], 0.001)
	assert_eq(ContentDB.items.rarities.affix_counts, PackedInt32Array([1, 2, 3, 4, 5, 6]))


func test_every_class_has_a_distinct_starting_weapon() -> void:
	var seen: Array[StringName] = []
	for definition: ClassDefinition in ContentDB.get_all_classes():
		var weapon: WeaponDefinition = definition.starting_weapon
		assert_not_null(weapon, definition.id)
		assert_eq(ContentDB.get_weapon(weapon.id), weapon)
		assert_does_not_have(seen, weapon.id)
		seen.append(weapon.id)


func test_enemies_are_complete() -> void:
	for id: StringName in [&"common", &"runner", &"tank", &"ranged"]:
		var enemy: EnemyDefinition = ContentDB.get_enemy(id)
		assert_not_null(enemy, id)
		assert_not_null(enemy.texture, id)
		assert_ne(tr(enemy.name_key), String(enemy.name_key), id)
		if enemy.behavior == EnemyDefinition.Behavior.KEEP_DISTANCE:
			assert_gt(enemy.shot_range, enemy.retreat_range)
			assert_gt(enemy.shot_damage, 0.0)


func test_wave_rules_are_consistent() -> void:
	var rules: WaveRules = load("res://data/waves/ruins.tres") as WaveRules
	assert_between(rules.max_waves, rules.min_waves, 10)
	assert_eq(rules.budgets.size(), rules.max_waves)
	var templates: Array[WaveTemplate] = rules.templates.duplicate()
	templates.append(rules.ambush_template)
	for template: WaveTemplate in templates:
		assert_eq(template.enemies.size(), template.enemy_weights.size(), template.id)
		assert_ne(tr(template.name_key), String(template.name_key), template.id)
