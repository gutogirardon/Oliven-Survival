extends GutTest
## Move o personagem de verdade, pelas mesmas input actions do jogo.

const RUN_SCENE: PackedScene = preload("res://src/run/run.tscn")
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const DIRECTIONS: Array[Array] = [
	[&"move_right"], [&"move_right", &"move_down"], [&"move_down"], [&"move_down", &"move_left"],
	[&"move_left"], [&"move_left", &"move_up"], [&"move_up"], [&"move_up", &"move_right"],
]
const BODY_RADIUS: float = 14.0

var _run: RunController


func before_each() -> void:
	App.run_config = RunConfig.new(&"monk")
	_run = RUN_SCENE.instantiate() as RunController
	add_child_autofree(_run)
	_run.get_node("Waves").process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(2)


func after_each() -> void:
	_release_all()


func test_player_starts_at_the_spawn_with_the_class_look() -> void:
	assert_eq(_run.player.global_position, _run.arena.get_player_spawn())
	var body: Sprite2D = _run.player.visual.get_node("%Body") as Sprite2D
	assert_eq(body.texture.resource_path, ContentDB.get_class_definition(&"monk").run_sheet)


func test_same_speed_in_all_eight_directions() -> void:
	var speed: float = _run.player.definition.move_speed
	for index: int in DIRECTIONS.size():
		_run.player.global_position = _run.arena.get_player_spawn()
		_press(DIRECTIONS[index])
		await wait_physics_frames(3)
		assert_almost_eq(_run.player.velocity.length(), speed, 0.5, str(DIRECTIONS[index]))
		assert_eq(_run.player.visual.facing, index)
		assert_true(_run.player.visual.is_walking)
		_release_all()
	await wait_physics_frames(3)
	assert_eq(_run.player.velocity, Vector2.ZERO)
	assert_false(_run.player.visual.is_walking)


func test_analog_input_moves_slower() -> void:
	Input.action_press(&"move_right", 0.6)
	await wait_physics_frames(3)
	var speed: float = _run.player.definition.move_speed
	assert_between(_run.player.velocity.length(), speed * 0.3, speed * 0.8)


func test_walls_hold_in_every_direction() -> void:
	# Muro: 1 bloco nas laterais e embaixo, 2 em cima.
	var inner: Rect2 = _run.arena.get_bounds().grow_individual(-64, -128, -64, -64)
	var player: Player = _run.player
	Engine.time_scale = 4.0
	for direction: Array in DIRECTIONS:
		player.global_position = Vector2(1180, 790)
		_press(direction)
		await wait_physics_frames(200)
		var center: Vector2 = player.global_position + Vector2(0, -6)
		assert_true(inner.grow(-BODY_RADIUS + 1.0).has_point(center), "%s em %s" % [direction, center])
		var gap: Vector2 = (inner.size / 2.0 - (center - inner.get_center()).abs())
		assert_lt(minf(gap.x, gap.y), BODY_RADIUS + 1.0, "%s chegou ao muro" % [direction])
		_release_all()
	Engine.time_scale = 1.0


func test_obstacles_block_from_every_side() -> void:
	var player: Player = _run.player
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	for obstacle: Node2D in _run.arena.get_node("Obstacles").get_children():
		var shape: CollisionShape2D = obstacle.get_node("Collision") as CollisionShape2D
		for direction: Array in DIRECTIONS:
			var heading: Vector2 = _vector(direction)
			player.global_position = shape.global_position - heading * 110.0 + Vector2(0, 6)
			_press(direction)
			for _step: int in 8:
				await wait_physics_frames(5)
				var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
				query.position = player.global_position + Vector2(0, -6)
				query.collision_mask = 1
				assert_true(space.intersect_point(query).is_empty(), "%s %s" % [obstacle.name, direction])
			_release_all()


func test_camera_never_shows_outside_the_arena() -> void:
	var bounds: Rect2 = _run.arena.get_bounds()
	for corner: Vector2 in [
		bounds.position + Vector2(90, 150), bounds.end - Vector2(90, 90),
		Vector2(bounds.end.x - 90, bounds.position.y + 150), Vector2(bounds.position.x + 90, bounds.end.y - 90),
	]:
		_run.player.global_position = corner
		await wait_physics_frames(2)
		_run.camera.reset_smoothing()
		await wait_physics_frames(2)
		var size: Vector2 = _run.get_viewport_rect().size / _run.camera.zoom
		var view: Rect2 = Rect2(_run.camera.get_screen_center_position() - size / 2.0, size)
		assert_true(bounds.grow(1.0).encloses(view), "canto %s, visão %s" % [corner, view])
		assert_true(view.has_point(corner))


func test_touch_controls_hide_with_keyboard_and_return_with_touch() -> void:
	var controls: TouchControls = _run.get_node("HUD/TouchControls") as TouchControls
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	controls._input(touch)
	assert_true(controls.visible)
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	controls._input(key)
	assert_false(controls.visible)


func test_leaving_the_run_releases_movement() -> void:
	_press([&"move_right"])
	_run.get_node("HUD/TouchControls").free()
	assert_false(Input.is_action_pressed(&"move_right"))


func test_menu_back_action_does_not_outlive_the_menu() -> void:
	var before: int = SceneRouter.back_requested.get_connections().size()
	var menu: Node = (load("res://src/ui/title/title_screen.tscn") as PackedScene).instantiate()
	add_child(menu)
	await wait_physics_frames(1)
	assert_eq(SceneRouter.back_requested.get_connections().size(), before + 1)
	menu.free()
	assert_eq(SceneRouter.back_requested.get_connections().size(), before)


func _press(actions: Array) -> void:
	for action: StringName in actions:
		Input.action_press(action)


func _release_all() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


func _vector(actions: Array) -> Vector2:
	var x: float = float(actions.has(&"move_right")) - float(actions.has(&"move_left"))
	var y: float = float(actions.has(&"move_down")) - float(actions.has(&"move_up"))
	return Vector2(x, y).normalized()
