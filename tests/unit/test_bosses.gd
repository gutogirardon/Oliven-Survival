extends GutTest
## Formas dos golpes, sorteio de cartas e dados dos bosses.


func test_shapes_contain_the_right_points() -> void:
	var circle: HazardShape = HazardShape.circle(Vector2(100, 0), 50.0)
	assert_true(circle.contains(Vector2(140, 0)))
	assert_false(circle.contains(Vector2(160, 0)))
	var ring: HazardShape = HazardShape.ring(Vector2.ZERO, 40.0, 80.0)
	assert_false(ring.contains(Vector2(10, 0)), "o miolo é seguro")
	assert_true(ring.contains(Vector2(0, 60)))
	var line: HazardShape = HazardShape.line(Vector2.ZERO, PI / 2.0, 200.0, 40.0)
	assert_true(line.contains(Vector2(15, 150)))
	assert_false(line.contains(Vector2(25, 150)))
	assert_false(line.contains(Vector2(0, -10)), "não atinge atrás")
	var cone: HazardShape = HazardShape.cone(Vector2.ZERO, PI, 100.0, PI / 2.0)
	assert_true(cone.contains(Vector2(-80, 20)))
	assert_false(cone.contains(Vector2(80, 0)))
	assert_false(cone.contains(Vector2(-20, 80)))


func test_impacts_are_drawn_inside_the_shape() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for shape: HazardShape in [
		HazardShape.circle(Vector2(9, 9), 90.0), HazardShape.ring(Vector2.ZERO, 100.0, 180.0),
		HazardShape.line(Vector2(5, 5), 1.0, 300.0, 60.0), HazardShape.cone(Vector2.ZERO, 2.0, 200.0, 1.2),
	]:
		var points: PackedVector2Array = shape.sample(50.0, rng)
		assert_gt(points.size(), 2)
		for point: Vector2 in points:
			assert_true(shape.contains(point), "%d %s" % [shape.kind, point])


func test_loot_follows_the_chances() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for boss: BossDefinition in ContentDB.get_all_bosses():
		var count: Dictionary[StringName, int] = {}
		var empty: int = 0
		for _index: int in 20000:
			var drops: Array[StringName] = LootRoll.roll(boss.drops, rng)
			if drops.is_empty():
				empty += 1
			for id: StringName in drops:
				count[id] = count.get(id, 0) + 1
		for drop: CardDrop in boss.drops:
			assert_almost_eq(count[drop.card.id] / 20000.0, drop.chance, 0.012, drop.card.id)
		assert_gt(empty, 0, "nunca há garantia")


func test_every_dungeon_has_its_own_boss() -> void:
	var seen: Array[StringName] = []
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		var boss: BossDefinition = arena.wave_rules.boss
		assert_not_null(boss, arena.id)
		assert_does_not_have(seen, boss.id)
		seen.append(boss.id)
		assert_eq(ContentDB.get_boss_arena(boss), arena)
		assert_true(boss.phases.size() >= 3, "três fases")
		assert_eq(boss.phases[0].from_health, 1.0)
		assert_ne(tr(boss.name_key), String(boss.name_key))
		assert_ne(tr(boss.epithet_key), String(boss.epithet_key))
		assert_true(Audio.has_cue(boss.roar_sound))
		for path: String in [boss.sheet, boss.rage_sheet, boss.music]:
			assert_true(ResourceLoader.exists(path), path)
		for index: int in boss.phases.size():
			if index > 0:
				assert_lt(boss.phases[index].from_health, boss.phases[index - 1].from_health)
			_check_abilities(boss, boss.phases[index])


func test_exclusive_cards_come_from_exactly_one_boss() -> void:
	var dropped: Array[StringName] = []
	for boss: BossDefinition in ContentDB.get_all_bosses():
		for drop: CardDrop in boss.drops:
			assert_does_not_have(dropped, drop.card.id)
			dropped.append(drop.card.id)
			assert_true(drop.card.is_exclusive, drop.card.id)
			assert_between(drop.chance, 0.01, 0.5, "sem garantia")
	assert_eq(dropped.size(), 6)
	for area: HuntAreaDefinition in ContentDB.get_all_hunts():
		if area.world_boss != null:
			for drop: CardDrop in area.world_boss.drops:
				dropped.append(drop.card.id)
	for monster: EnemyDefinition in ContentDB.get_all_enemies():
		assert_not_null(monster.card, monster.id)
		dropped.append(monster.card.id)
	for card: CardDefinition in ContentDB.get_all_cards():
		assert_eq(card.is_exclusive, card.id in dropped, card.id)
	for definition: ClassDefinition in ContentDB.get_all_classes():
		for card: CardDefinition in definition.starting_cards:
			assert_false(card.is_exclusive)


func _check_abilities(boss: BossDefinition, phase: BossPhase) -> void:
	var always: int = 0
	for ability: BossAbility in phase.abilities:
		assert_true(ability.windup >= 0.75, "%s %s avisa com antecedência" % [boss.id, ability.id])
		if ability.min_range <= 0.0 and ability.max_range >= 2000.0:
			always += 1
	assert_gt(always, 0, "%s sempre tem um golpe possível" % boss.id)
