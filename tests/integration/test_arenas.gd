extends GutTest
## Cada mapa, na cena real da partida.

const RUN_SCENE: PackedScene = preload("res://src/run/run.tscn")

var _run: RunController


func test_three_arenas_are_complete() -> void:
	var arenas: Array[ArenaDefinition] = ContentDB.get_all_arenas()
	assert_eq(arenas.size(), 3)
	for arena: ArenaDefinition in arenas:
		for path: String in [arena.scene, arena.music, arena.ambience]:
			assert_true(ResourceLoader.exists(path), path)
		assert_not_null(arena.thumbnail, arena.id)
		for key: StringName in [arena.name_key, arena.description_key]:
			assert_ne(tr(key), String(key))
		assert_eq(arena.wave_rules.budgets.size(), arena.wave_rules.max_waves)
		for template: WaveTemplate in arena.wave_rules.templates:
			assert_ne(tr(template.name_key), String(template.name_key), template.id)


func test_spawn_is_clear_and_everything_is_reachable() -> void:
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		await _start(arena.id)
		var area: Rect2 = _run.arena.get_walkable_area()
		var obstacles: ObstacleMap = _run.arena.get_obstacles()
		assert_gt(area.size.x, 2000.0, arena.id)
		assert_false(obstacles.is_blocked(_run.arena.get_player_spawn(), 40.0), arena.id)
		# Espaço para o maior monstro (raio 27) entre quaisquer dois obstáculos.
		for first: RoundedBox in obstacles.all:
			for second: RoundedBox in obstacles.all:
				if first == second:
					continue
				var gap: Vector2 = (first.center - second.center).abs() - first.half_size - second.half_size
				var distance: float = gap.max(Vector2.ZERO).length() - first.radius - second.radius
				assert_gt(distance, 56.0, "%s: %s e %s" % [arena.id, first.center, second.center])
		_run.free()


func test_walls_hold_in_every_arena() -> void:
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		await _start(arena.id)
		var inner: Rect2 = _run.arena.get_walkable_area()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_run.player.position = inner.get_center() + (inner.size / 2.0 - Vector2(60, 60)) * corner
			Input.action_press(&"move_right" if corner.x > 0.0 else &"move_left")
			Input.action_press(&"move_down" if corner.y > 0.0 else &"move_up")
			await wait_physics_frames(60)
			_release()
			assert_true(inner.grow(1.0).has_point(_run.player.position + Vector2(0, -6)), "%s %s" % [arena.id, corner])
		_run.free()


func test_enemies_reach_the_player_from_anywhere() -> void:
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		await _start(arena.id)
		_run.player.weapons.set_physics_process(false)
		_run.player.health.setup(1.0e9)
		var area: Rect2 = _run.arena.get_walkable_area()
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 5
		for _index: int in 24:
			_run.enemies.spawn(ContentDB.get_enemy(&"runner"), SpawnPlacement.pick(
				rng, area, Rect2(), Vector2.ZERO, _run.arena.get_obstacles(), 13.0
			))
		await wait_physics_frames(1200)
		for enemy: Enemy in _run.enemies.enemies:
			assert_lt(enemy.position.distance_to(_run.player.position), 160.0, "%s em %s" % [arena.id, enemy.position])
		_run.free()


func test_tree_fades_only_when_the_player_is_behind() -> void:
	await _start(&"grove")
	var tree: FadingObstacle = null
	for obstacle: Node in _run.arena.get_node("Obstacles").get_children():
		if obstacle is FadingObstacle:
			tree = obstacle as FadingObstacle
	var sprite: Sprite2D = tree.get_node("Sprite") as Sprite2D
	_run.player.global_position = tree.global_position + Vector2(0, -80)
	await wait_physics_frames(30)
	assert_lt(sprite.modulate.a, 0.5)
	_run.player.global_position = tree.global_position + Vector2(0, 60)
	await wait_physics_frames(30)
	assert_eq(sprite.modulate.a, 1.0)


func test_pause_stops_the_run_and_resumes() -> void:
	await _start(&"ruins")
	await wait_physics_frames(10)
	(_run.get_node("%MenuButton") as Button).pressed.emit()
	assert_true(get_tree().paused)
	var elapsed: float = _run.state.elapsed
	await get_tree().create_timer(0.3, true, false, true).timeout
	assert_eq(_run.state.elapsed, elapsed)
	(_run.get_node("%PausePanel") as PausePanel).close()
	assert_false(get_tree().paused)
	await wait_physics_frames(5)
	assert_gt(_run.state.elapsed, elapsed)


func test_leaving_a_paused_run_unpauses_the_game() -> void:
	await _start(&"ruins")
	(_run.get_node("%PausePanel") as PausePanel).open()
	assert_true(get_tree().paused)
	_run.free()
	assert_false(get_tree().paused)


func test_weapon_follows_the_facing_and_the_attack() -> void:
	await _start(&"ruins", &"knight")
	var visual: PlayerVisual = _run.player.visual
	var weapon: Sprite2D = visual.get_node("%Weapon") as Sprite2D
	visual.update_motion(Vector2.RIGHT, 1.0, 0.01)
	var right: float = weapon.position.x
	visual.update_motion(Vector2.LEFT, 1.0, 0.01)
	assert_almost_eq(weapon.position.x, -right, 6.0)
	assert_true((visual.get_node("%Body") as Sprite2D).flip_h)
	visual.update_motion(Vector2.UP, 1.0, 0.01)
	assert_true(weapon.show_behind_parent, "de costas, arma atrás")
	visual.attack(Vector2.RIGHT, 115.0, 1.0)
	visual.update_motion(Vector2.ZERO, 0.0, 0.05)
	assert_ne(weapon.rotation, 0.0)
	visual.update_motion(Vector2.ZERO, 0.0, 0.2)
	assert_eq(weapon.rotation, 0.0)


func _start(arena_id: StringName, class_id: StringName = &"knight") -> void:
	App.run_config = RunConfig.new(class_id, 7)
	App.run_config.arena_id = arena_id
	_run = RUN_SCENE.instantiate() as RunController
	_run.get_node("Waves").process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(_run)
	await wait_physics_frames(1)


func _release() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)
