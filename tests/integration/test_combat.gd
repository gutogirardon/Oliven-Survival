extends GutTest
## Combate na cena real da partida, sem o surgimento automático de monstros.

const RUN_SCENE: PackedScene = preload("res://src/run/run.tscn")

var _run: RunController


func after_each() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)


func test_every_class_kills_with_its_starting_weapon() -> void:
	for definition: ClassDefinition in ContentDB.get_all_classes():
		await _start(definition.id)
		_spawn(Vector2(70, 0))
		await _wait_until(func() -> bool: return _run.state.kills == 1, 600)
		assert_eq(_run.state.kills, 1, definition.id)
		assert_almost_eq(_run.state.damage_dealt, 20.0, 0.001, definition.id)
		_run.free()


func test_no_attack_beyond_range() -> void:
	await _start(&"knight")
	var enemy: Enemy = _spawn(Vector2(400, 0), false)
	await wait_physics_frames(90)
	assert_eq(enemy.health.current, enemy.health.maximum)
	assert_eq(_run.state.damage_dealt, 0.0)


func test_targets_the_nearest_enemy() -> void:
	await _start(&"sorcerer")
	_spawn(Vector2(300, 0), false)
	var near: Enemy = _spawn(Vector2(-150, 0), false)
	assert_eq(_run.enemies.get_nearest(_run.player.weapons.global_position, 420.0), near)


func test_melee_hits_everyone_in_the_arc_and_nobody_behind() -> void:
	await _start(&"knight")
	var front: Enemy = _spawn(Vector2(60, 0), false)
	var side: Enemy = _spawn(Vector2(60, 45), false)
	var back: Enemy = _spawn(Vector2(-90, 0), false)
	await wait_physics_frames(3)
	assert_lt(front.health.current, front.health.maximum)
	assert_lt(side.health.current, side.health.maximum)
	assert_eq(back.health.current, back.health.maximum)


func test_attack_rate_follows_interval_and_attack_speed() -> void:
	await _start(&"monk")
	var target: Enemy = _spawn(Vector2(60, 0), false)
	target.health.setup(100000.0)
	var hits: Array[int] = [0]
	_run.enemies.enemy_hit.connect(func(_e: Enemy, _r: DamageResult) -> void: hits[0] += 1)
	await wait_physics_frames(340)
	target.position = _run.player.position + Vector2(60, 0)
	assert_between(hits[0], 18, 20, "340 quadros a 0,31 s")
	hits[0] = 0
	_run.player.stats.set_source(&"card", [
		StatModifier.new(StatBlock.Stat.ATTACK_SPEED, StatModifier.Operation.PERCENT, 1.0),
	])
	await wait_physics_frames(340)
	assert_between(hits[0], 34, 38, "o dobro da velocidade")


func test_enemy_walks_around_obstacles() -> void:
	for obstacle: RoundedBox in await _obstacles():
		_run.player.global_position = obstacle.center + Vector2(110, 6)
		_run.player.weapons.set_physics_process(false)
		_run.player.health.setup(100000.0)
		for offset: Vector2 in [Vector2(-130, 6), Vector2(-110, -90), Vector2(-110, 90)]:
			var enemy: Enemy = _run.enemies.spawn(ContentDB.get_enemy(&"common"), obstacle.center + offset)
			var before: float = _run.player.health.current
			await _wait_until(func() -> bool: return _run.player.health.current < before, 420)
			assert_lt(_run.player.health.current, before, "preso em %s vindo de %s" % [obstacle.center, offset])
			assert_lt(obstacle.get_push(enemy.position, 15.0).length(), 0.01)
			_run.enemies.clear()


func test_enemies_do_not_stack() -> void:
	await _start(&"knight")
	_run.player.weapons.set_physics_process(false)
	_run.player.health.setup(100000.0)
	for _index: int in 12:
		_spawn(Vector2(200, 0))
	await wait_physics_frames(240)
	var closest: float = INF
	for first: Enemy in _run.enemies.enemies:
		for second: Enemy in _run.enemies.enemies:
			if first != second:
				closest = minf(closest, first.position.distance_to(second.position))
	assert_gt(closest, 12.0)


func test_death_opens_the_panel_once_and_stops_the_run() -> void:
	await _start(&"knight")
	watch_signals(_run.player.health)
	_run.player.health.take_damage(60.0)
	assert_false(_run.state.is_over)
	_run.player.health.take_damage(60.0)
	_run.player.health.take_damage(60.0)
	assert_signal_emit_count(_run.player.health, "died", 1)
	assert_true(_run.state.is_over)
	var elapsed: float = _run.state.elapsed
	Input.action_press(&"move_right")
	var place: Vector2 = _run.player.position
	await wait_physics_frames(60)
	assert_eq(_run.player.position, place)
	assert_eq(_run.state.elapsed, elapsed)
	assert_true((_run.get_node("HUD/RunEndPanel") as RunEndPanel).visible)


func test_health_regeneration_and_maximum_health() -> void:
	await _start(&"paladin")
	var player: Player = _run.player
	player.health.take_damage(50.0)
	player.stats.set_source(&"card", [
		StatModifier.new(StatBlock.Stat.MAX_HEALTH, StatModifier.Operation.FLAT, 20.0),
		StatModifier.new(StatBlock.Stat.HEALTH_REGEN, StatModifier.Operation.FLAT, 6.0),
	])
	assert_almost_eq(player.health.current, 70.0, 0.2)
	assert_eq(player.health.maximum, 120.0)
	await wait_physics_frames(60)
	assert_almost_eq(player.health.current, 76.0, 0.5)


func test_run_does_not_change_the_definitions() -> void:
	var before: String = _snapshot()
	await _start(&"druid")
	_run.get_node("Waves").process_mode = Node.PROCESS_MODE_INHERIT
	await wait_physics_frames(900)
	assert_gt(_run.state.damage_dealt, 0.0)
	assert_eq(_snapshot(), before)


func _start(class_id: StringName) -> void:
	App.run_config = RunConfig.new(class_id, 1234)
	_run = RUN_SCENE.instantiate() as RunController
	_run.get_node("Waves").process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(_run)
	await wait_physics_frames(1)


func _obstacles() -> Array[RoundedBox]:
	await _start(&"knight")
	return _run.arena.get_obstacles().all


func _spawn(offset: Vector2, moves: bool = true) -> Enemy:
	var definition: EnemyDefinition = ContentDB.get_enemy(&"common")
	if not moves:
		definition = definition.duplicate() as EnemyDefinition
		definition.move_speed = 0.0
		definition.knockback_resistance = 1.0
	return _run.enemies.spawn(definition, _run.player.position + offset)


func _wait_until(condition: Callable, max_frames: int) -> void:
	for _index: int in max_frames:
		if condition.call():
			return
		await wait_physics_frames(1)


func _snapshot() -> String:
	var parts: PackedStringArray = PackedStringArray()
	var resources: Array[Resource] = [ContentDB.rules, _player_definition()]
	resources.append_array(ContentDB.get_all_classes())
	for definition: ClassDefinition in ContentDB.get_all_classes():
		resources.append(definition.starting_weapon)
	for id: StringName in [&"common", &"runner", &"tank", &"ranged"]:
		resources.append(ContentDB.get_enemy(id))
	var rules: WaveRules = ContentDB.get_arena(&"ruins").wave_rules
	resources.append(rules)
	resources.append_array(rules.templates)
	for resource: Resource in resources:
		for property: Dictionary in resource.get_property_list():
			if property["usage"] & PROPERTY_USAGE_STORAGE:
				parts.append("%s=%s" % [property["name"], resource.get(property["name"])])
	return "\n".join(parts)


func _player_definition() -> PlayerDefinition:
	return load("res://data/config/player.tres") as PlayerDefinition
