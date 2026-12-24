extends GutTest

const Stat = StatBlock.Stat


func test_draw_has_no_repeats_and_respects_the_count() -> void:
	var cards: Array[CardDefinition] = ContentDB.get_class_definition(&"knight").starting_cards
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for run_seed: int in 200:
		rng.seed = run_seed
		var options: Array[CardDefinition] = CardDraw.draw(cards, 3, ContentDB.rarities, rng)
		assert_eq(options.size(), 3)
		assert_true(options[0] != options[1] and options[1] != options[2] and options[0] != options[2])
	assert_eq(CardDraw.draw(cards.slice(0, 2), 3, ContentDB.rarities, rng).size(), 2)
	assert_eq(CardDraw.draw([], 3, ContentDB.rarities, rng).size(), 0)


func test_draw_repeats_with_the_same_seed() -> void:
	var cards: Array[CardDefinition] = ContentDB.get_class_definition(&"monk").starting_cards
	var first: RandomNumberGenerator = RandomNumberGenerator.new()
	var second: RandomNumberGenerator = RandomNumberGenerator.new()
	first.seed = 9
	second.seed = 9
	for _index: int in 20:
		assert_eq(CardDraw.draw(cards, 3, ContentDB.rarities, first), CardDraw.draw(cards, 3, ContentDB.rarities, second))


func test_rarity_changes_the_frequency() -> void:
	var common: CardDefinition = ContentDB.get_card(&"max_health")
	var epic: CardDefinition = ContentDB.get_card(&"extra_projectile")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var commons: int = 0
	for _index: int in 3000:
		commons += int(CardDraw.draw([common, epic], 1, ContentDB.rarities, rng)[0] == common)
	var expected: float = ContentDB.rarities.appear_weights[0] / (ContentDB.rarities.appear_weights[0] + ContentDB.rarities.appear_weights[2])
	assert_almost_eq(commons / 3000.0, expected, 0.04)


func test_attack_speed_follows_the_design_table() -> void:
	var card: CardDefinition = ContentDB.get_card(&"attack_speed")
	for level: int in range(1, 6):
		assert_almost_eq(card.get_output(level).stats[0].value, 0.1 * level, 0.0001)


func test_curve_continues_beyond_the_table() -> void:
	var output: CardOutput = ContentDB.get_card(&"max_health").get_output(8)
	assert_almost_eq(output.stats[0].value, 160.0, 0.001)


func test_fireball_changes_behavior_by_level() -> void:
	var stats: StatBlock = PlayerDefinition.new().create_stats()
	var loadout: AttackLoadout = AttackLoadout.new(stats, 0.6)
	var fireball: WeaponDefinition = ContentDB.get_weapon(&"fireball")
	var card: CardDefinition = ContentDB.get_card(&"fireball")
	loadout.add(fireball)
	var results: Array[AttackStats] = []
	for level: int in range(1, 6):
		loadout.set_source(card.id, card.get_output(level).attack_modifiers)
		results.append(loadout.get_stats(fireball))
	assert_almost_eq(results[0].damage, fireball.base_damage, 0.001)
	assert_almost_eq(results[1].damage, fireball.base_damage * 1.4, 0.001)
	assert_eq(results[1].count, 1)
	assert_eq(results[2].count, 2)
	assert_lt(results[3].interval, results[2].interval)
	assert_gt(results[4].explosion_radius, results[3].explosion_radius)
	assert_eq(fireball.projectile_count, 1, "a definição não muda")


func test_modifiers_reach_only_matching_attacks() -> void:
	var loadout: AttackLoadout = AttackLoadout.new(PlayerDefinition.new().create_stats(), 0.6)
	var spark: WeaponDefinition = ContentDB.get_weapon(&"spark")
	var blade: WeaponDefinition = ContentDB.get_weapon(&"blade")
	loadout.set_source(&"extra", ContentDB.get_card(&"extra_projectile").get_output(2).attack_modifiers)
	loadout.set_source(&"area", ContentDB.get_card(&"area_expansion").get_output(1).attack_modifiers)
	assert_eq(loadout.get_stats(spark).count, 3)
	assert_eq(loadout.get_stats(blade).count, 1)
	assert_almost_eq(loadout.get_stats(blade).reach, blade.attack_range * 1.12, 0.01)
	assert_almost_eq(loadout.get_stats(spark).reach, spark.attack_range, 0.01)


func test_weapons_use_attack_speed_and_skills_use_cooldown() -> void:
	var stats: StatBlock = PlayerDefinition.new().create_stats()
	var loadout: AttackLoadout = AttackLoadout.new(stats, 0.6)
	var spark: WeaponDefinition = ContentDB.get_weapon(&"spark")
	var nova: WeaponDefinition = ContentDB.get_weapon(&"holy_nova")
	stats.set_source(&"a", [StatModifier.new(Stat.ATTACK_SPEED, StatModifier.Operation.PERCENT, 1.0)])
	assert_almost_eq(loadout.get_stats(spark).interval, spark.interval / 2.0, 0.001)
	assert_almost_eq(loadout.get_stats(nova).interval, nova.interval, 0.001)
	stats.set_source(&"a", [StatModifier.new(Stat.COOLDOWN_REDUCTION, StatModifier.Operation.FLAT, 5.0)])
	assert_almost_eq(loadout.get_stats(nova).interval, nova.interval * 0.4, 0.001, "limite de 60%")
	assert_almost_eq(loadout.get_stats(spark).interval, spark.interval, 0.001)


func test_experience_handles_several_levels_at_once() -> void:
	var curve: ExperienceCurve = ExperienceCurve.new()
	curve.base = 4.0
	curve.step = 1.0
	var track: ExperienceTrack = ExperienceTrack.new(curve)
	watch_signals(track)
	track.add(3)
	assert_eq(track.level, 1)
	track.add(1)
	assert_eq(track.level, 2)
	assert_eq(track.current, 0)
	track.add(5 + 6 + 2)
	assert_eq(track.level, 4)
	assert_eq(track.current, 2)
	assert_signal_emit_count(track, "leveled_up", 3)


func test_every_card_is_complete_and_explains_every_level() -> void:
	var cards: Array[CardDefinition] = ContentDB.get_all_cards()
	assert_eq(cards.size(), 30 + ContentDB.get_all_enemies().size() + 1)
	var categories: Dictionary[int, bool] = {}
	for card: CardDefinition in cards:
		categories[card.category] = true
		assert_not_null(card.icon, card.id)
		assert_ne(tr(card.name_key), String(card.name_key), card.id)
		assert_false(card.effects.is_empty(), card.id)
		var last: int = card.max_level if card.max_level > 0 else 8
		for level: int in range(1, last + 1):
			var lines: PackedStringArray = card.describe_level(level)
			assert_false(lines.is_empty(), "%s nível %d não muda nada" % [card.id, level])
			for line: String in lines:
				assert_false(line.contains("STAT_") or line.contains("PARAM_") or line.contains("WEAPON_"), line)
	assert_eq(categories.size(), 4)


func test_class_decks_are_valid() -> void:
	for definition: ClassDefinition in ContentDB.get_all_classes():
		var seen: Array[CardDefinition] = []
		for card: CardDefinition in definition.starting_cards:
			assert_eq(ContentDB.get_card(card.id), card)
			assert_does_not_have(seen, card)
			seen.append(card)
		assert_eq(seen.size(), ContentDB.rules.deck_base_slots, definition.id)


func test_description_shows_the_transition() -> void:
	var line: String = ContentDB.get_card(&"attack_speed").describe_level(3)[0]
	assert_string_contains(line, "+20% → +30%")
	line = ContentDB.get_card(&"attack_speed").describe_level(1)[0]
	assert_string_contains(line, "+10%")
	assert_false(line.contains("→"))
