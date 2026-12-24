extends GutTest
## Partida completa de 10 waves na cena real, com um personagem forte e imortal.

const RUN_SCENE: PackedScene = preload("res://src/run/run.tscn")

var _run: RunController


func test_full_run_reaches_victory() -> void:
	await _start(&"sorcerer", true)
	_make_unstoppable()
	var kinds: Array[int] = []
	_run.waves.wave_started.connect(func(plan: WavePlan, _total: int) -> void:
		assert_eq(_run.enemies.alive_count, 0, "wave %d começou com a arena limpa" % plan.number)
		kinds.append(plan.objective.kind)
	)
	for _index: int in 60 * 60 * 12:
		if _run.state.is_over:
			break
		_play_objective()
		await wait_physics_frames(1)
	assert_eq(kinds.size(), 10)
	assert_eq(kinds[4], ObjectiveDefinition.Kind.MINIBOSS)
	assert_eq(kinds[9], ObjectiveDefinition.Kind.BOSS)
	assert_true(_run.state.is_over)
	assert_eq(_run.state.kills_by_enemy.get(&"guardian", 0), 1)
	assert_eq(_run.enemies.alive_count, 0)
	assert_gt(_run.state.found_items.size(), 3, "loot recolhido")
	assert_gt(_run.state.experience, 50)
	await wait_physics_frames(60)
	assert_true((_run.get_node("HUD/RunEndPanel") as RunEndPanel).visible)
	gut.p("abates %d, itens %d, cartas %d, xp %d, tempo %d s" % [
		_run.state.kills, _run.state.found_items.size(), _run.state.found_cards.size(),
		_run.state.experience, _run.state.elapsed,
	])


func test_every_objective_can_be_completed_and_cleans_up() -> void:
	for definition: ObjectiveDefinition in ContentDB.get_all_objectives():
		if definition.weight <= 0.0:
			continue
		await _start(&"sorcerer", true)
		_make_unstoppable()
		_force(definition)
		var results: Array[bool] = []
		_run.waves.wave_finished.connect(func(_plan: WavePlan, success: bool) -> void: results.append(success))
		for _index: int in 60 * 90:
			if not results.is_empty():
				break
			_play_objective()
			if _run.waves.objective != null:
				assert_false(_run.waves.objective.get_progress().contains("OBJECTIVE_"), definition.id)
			await wait_physics_frames(1)
		assert_eq(results, [true] as Array[bool], definition.id)
		assert_eq(_run.enemies.alive_count, 0, definition.id)
		assert_null(_run.enemies.decoy)
		assert_eq(_run.player.stats.get_value(StatBlock.Stat.MOVE_SPEED), 260.0, "a maldição acaba")
		_run.free()


func test_crystal_and_chests_can_be_lost() -> void:
	await _start(&"knight", true)
	_run.player.weapons.set_physics_process(false)
	# Pelo atributo, para sobreviver também a uma subida de nível.
	_run.player.stats.set_source(&"immortal", [StatModifier.new(StatBlock.Stat.MAX_HEALTH, StatModifier.Operation.PERCENT, 1.0e6)])
	_run.player.health.setup(1.0e8)
	for kind: ObjectiveDefinition.Kind in [ObjectiveDefinition.Kind.PROTECT, ObjectiveDefinition.Kind.TREASURE]:
		_force(_get_objective(kind))
		var results: Array[bool] = []
		var listener: Callable = func(_plan: WavePlan, success: bool) -> void: results.append(success)
		_run.waves.wave_finished.connect(listener)
		for _index: int in 60 * 60:
			if not results.is_empty():
				break
			if _run.enemies.decoy != null:
				_run.enemies.decoy.health.take_damage(3.0)
			await wait_physics_frames(1)
		assert_eq(results, [false] as Array[bool])
		_run.waves.wave_finished.disconnect(listener)


func test_dungeon_level_makes_monsters_stronger() -> void:
	var health: Array[float] = []
	for level: int in [1, 10]:
		App.run_config = RunConfig.new(&"knight", 99)
		App.run_config.dungeon_level = level
		_run = RUN_SCENE.instantiate() as RunController
		add_child(_run)
		await wait_physics_frames(1)
		health.append(_run.waves._plans[0].health_multiplier)
		_run.free()
	assert_almost_eq(health[1] / health[0], DungeonScaling.get_health(10, ContentDB.rules) * DungeonScaling.get_dungeon_challenge(10, ContentDB.rules).x
			/ DungeonScaling.get_dungeon_challenge(1, ContentDB.rules).x, 0.01)


func test_elite_is_stronger_and_resets_when_reused() -> void:
	await _start(&"knight", false)
	_run.player.weapons.set_physics_process(false)
	var definition: EnemyDefinition = ContentDB.get_enemy(&"common")
	var enemy: Enemy = _run.enemies.spawn(definition, Vector2(300, 300))
	enemy.make_elite(Enemy.Elite.ARMORED, 1.0)
	assert_gt(enemy.health.maximum, definition.max_health * 10.0)
	_kill(enemy)
	await wait_physics_frames(2)
	assert_eq(_run.state.kills_by_enemy.get(&"elite", 0), 1)
	var again: Enemy = _run.enemies.spawn(definition, Vector2(300, 300))
	assert_eq(again, enemy)
	assert_false(again.is_elite)
	assert_eq(again.scale, Vector2.ONE)
	assert_eq(again.health.maximum, definition.max_health)


func test_reused_body_starts_clean() -> void:
	await _start(&"knight", false)
	_run.player.weapons.set_physics_process(false)
	var tank: Enemy = _run.enemies.spawn(ContentDB.get_enemy(&"tank"), Vector2(300, 300))
	tank.knockback = Vector2(500, 0)
	_kill(tank)
	await wait_physics_frames(2)
	var runner: Enemy = _run.enemies.spawn(ContentDB.get_enemy(&"runner"), Vector2(400, 400))
	assert_eq(runner, tank, "mesmo corpo")
	assert_true(runner.visible)
	assert_false(runner.health.is_dead)
	assert_eq(runner.health.current, ContentDB.get_enemy(&"runner").max_health)
	assert_eq(runner.knockback, Vector2.ZERO)
	assert_eq(_run.enemies.alive_count, 1)


func test_wave_multipliers_reach_the_enemy() -> void:
	await _start(&"knight", false)
	var definition: EnemyDefinition = ContentDB.get_enemy(&"common")
	var plan: WavePlan = WaveGenerator.generate(ContentDB.get_arena(&"ruins").wave_rules, ContentDB.get_all_objectives(), 1)[9]
	var enemy: Enemy = _run.enemies.spawn(definition, Vector2(300, 300), plan)
	assert_almost_eq(enemy.health.maximum, definition.max_health * plan.health_multiplier, 0.01)
	assert_almost_eq(enemy.contact_damage, definition.contact_damage * plan.damage_multiplier, 0.01)
	assert_almost_eq(enemy.move_speed, definition.move_speed * plan.speed_multiplier, 0.01)


func test_ranged_keeps_distance_warns_and_shoots() -> void:
	await _start(&"knight", false)
	_run.player.weapons.set_physics_process(false)
	var enemy: Enemy = _run.enemies.spawn(ContentDB.get_enemy(&"ranged"), _run.player.position + Vector2(0, 300))
	var warned: bool = false
	for _index: int in 600:
		warned = warned or enemy.windup_left > 0.0
		if _run.player.health.current < 100.0:
			break
		assert_true(warned or _run.projectiles.get_count() == 0, "não atira sem avisar")
		await wait_physics_frames(1)
	assert_true(warned)
	assert_almost_eq(_run.player.health.current, 91.0, 0.01)
	assert_gt(enemy.position.distance_to(_run.player.position), 160.0)


func test_obstacles_protect_from_shots_but_not_enemies_from_the_player() -> void:
	await _start(&"sorcerer", false)
	var pillar: RoundedBox = null
	for obstacle: RoundedBox in _run.arena.get_obstacles().all:
		if obstacle.radius == 0.0:
			pillar = obstacle
	_run.player.weapons.set_physics_process(false)
	_run.player.position = pillar.center + Vector2(120, 0)
	var origin: Vector2 = pillar.center + Vector2(-120, -Player.CENTER_HEIGHT)
	_run.projectiles.fire_hostile(origin, Vector2.RIGHT, 300.0, 500.0, 9.0, Color.WHITE)
	await wait_physics_frames(90)
	assert_eq(_run.player.health.current, 100.0)
	assert_eq(_run.projectiles.get_count(), 0)
	var enemy: Enemy = _run.enemies.spawn(_still(&"common"), pillar.center + Vector2(-120, 0))
	_run.player.weapons.set_physics_process(true)
	await wait_physics_frames(90)
	assert_lt(enemy.health.current, enemy.health.maximum)


func test_types_differ_in_speed_and_toughness() -> void:
	var common: EnemyDefinition = ContentDB.get_enemy(&"common")
	var runner: EnemyDefinition = ContentDB.get_enemy(&"runner")
	var tank: EnemyDefinition = ContentDB.get_enemy(&"tank")
	assert_gt(runner.move_speed, common.move_speed)
	assert_lt(runner.max_health, common.max_health)
	assert_lt(tank.move_speed, common.move_speed)
	assert_gt(tank.max_health, common.max_health * 3.0)
	assert_lt(runner.move_speed * 1.135, 260.0, "o jogador sempre consegue fugir")


func _get_objective(kind: ObjectiveDefinition.Kind) -> ObjectiveDefinition:
	for definition: ObjectiveDefinition in ContentDB.get_all_objectives():
		if definition.kind == kind:
			return definition
	return null


## A próxima wave passa a ter este objetivo.
func _force(definition: ObjectiveDefinition) -> void:
	var plan: WavePlan = _run.waves._plans[_run.waves._index + 1]
	plan.objective = definition
	_run.waves._timer = 0.0


## Leva o personagem até onde o objetivo pede.
func _play_objective() -> void:
	if _run.waves.objective == null:
		return
	var markers: PackedVector2Array = _run.waves.objective.get_markers()
	if not markers.is_empty():
		_run.player.position = markers[0]


func _start(class_id: StringName, with_waves: bool) -> void:
	App.run_config = RunConfig.new(class_id, 99)
	_run = RUN_SCENE.instantiate() as RunController
	if not with_waves:
		_run.get_node("Waves").process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(_run)
	await wait_physics_frames(1)


func _make_unstoppable() -> void:
	# Pelo atributo, para sobreviver também a uma subida de nível.
	_run.player.stats.set_source(&"immortal", [StatModifier.new(StatBlock.Stat.MAX_HEALTH, StatModifier.Operation.PERCENT, 1.0e6)])
	_run.player.health.setup(1.0e8)
	_run.player.stats.set_source(&"test", [
		StatModifier.new(StatBlock.Stat.MAGIC_DAMAGE, StatModifier.Operation.PERCENT, 30.0),
		StatModifier.new(StatBlock.Stat.ATTACK_SPEED, StatModifier.Operation.PERCENT, 5.0),
		StatModifier.new(StatBlock.Stat.ATTACK_RANGE, StatModifier.Operation.PERCENT, 0.5),
	])


func _kill(enemy: Enemy) -> void:
	for _index: int in 40:
		_run.enemies.damage(enemy, AttackStats.new(ContentDB.get_weapon(&"mace")), Vector2.RIGHT)


func _still(id: StringName) -> EnemyDefinition:
	var definition: EnemyDefinition = ContentDB.get_enemy(id).duplicate() as EnemyDefinition
	definition.move_speed = 0.0
	return definition
