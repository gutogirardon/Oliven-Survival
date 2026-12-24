extends GutTest


func test_push_takes_a_circle_out_from_any_point() -> void:
	var boxes: Array[RoundedBox] = [
		RoundedBox.new(Vector2(50, 50), Vector2(30, 14), 0.0),
		RoundedBox.new(Vector2(50, 50), Vector2(20, 0), 26.0),
		RoundedBox.new(Vector2(50, 50), Vector2.ZERO, 30.0),
	]
	for box: RoundedBox in boxes:
		for x: int in range(-20, 121, 5):
			for y: int in range(-20, 121, 5):
				var point: Vector2 = Vector2(x, y)
				var moved: Vector2 = point + box.get_push(point, 16.0)
				assert_lt(box.get_push(moved, 15.9).length(), 0.001, "%s de %s" % [point, box.half_size])


func test_spawn_is_inside_the_area_hidden_and_free() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var area: Rect2 = Rect2(0, 0, 2400, 1500)
	var view: Rect2 = Rect2(500, 300, 1280, 720)
	var box: RoundedBox = RoundedBox.new(Vector2(200, 200), Vector2(150, 150), 0.0)
	var obstacles: ObstacleMap = ObstacleMap.new(area, [box])
	for _index: int in 300:
		var point: Vector2 = SpawnPlacement.pick(rng, area, view, view.get_center(), obstacles, 16.0)
		assert_true(area.grow(-15.9).has_point(point))
		assert_false(view.grow(16.0).has_point(point))
		assert_eq(box.get_push(point, 16.0), Vector2.ZERO)


func test_spawn_falls_back_away_from_the_player_when_all_is_visible() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var area: Rect2 = Rect2(0, 0, 1000, 600)
	var player: Vector2 = Vector2(100, 100)
	for _index: int in 50:
		var point: Vector2 = SpawnPlacement.pick(rng, area, area, player, ObstacleMap.new(area, []), 16.0)
		assert_gt(point.distance_to(player), 300.0)


func test_obstacle_map_agrees_with_checking_every_obstacle() -> void:
	var area: Rect2 = Rect2(64, 128, 1000, 700)
	var boxes: Array[RoundedBox] = [
		RoundedBox.new(Vector2(300, 300), Vector2(30, 14), 0.0),
		RoundedBox.new(Vector2(600, 500), Vector2(20, 0), 26.0),
	]
	var map: ObstacleMap = ObstacleMap.new(area, boxes)
	for x: int in range(64, 1064, 11):
		for y: int in range(128, 828, 11):
			var point: Vector2 = Vector2(x, y)
			var expected: bool = false
			for box: RoundedBox in boxes:
				expected = expected or box.get_push(point, 27.0) != Vector2.ZERO
			if map.is_blocked(point, 27.0) != expected:
				fail_test("divergência em %s" % point)
				return
	pass_test("mapa consistente")
