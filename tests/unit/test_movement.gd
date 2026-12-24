extends GutTest


func test_direction_order_matches_the_sprite_sheet() -> void:
	var vectors: Array[Vector2] = [
		Vector2.RIGHT, Vector2(1, 1), Vector2.DOWN, Vector2(-1, 1),
		Vector2.LEFT, Vector2(-1, -1), Vector2.UP, Vector2(1, -1),
	]
	for index: int in vectors.size():
		assert_eq(Direction8.from_vector(vectors[index]), index, str(vectors[index]))


func test_analog_angles_snap_to_the_nearest_direction() -> void:
	assert_eq(Direction8.from_vector(Vector2.from_angle(deg_to_rad(20))), 0)
	assert_eq(Direction8.from_vector(Vector2.from_angle(deg_to_rad(25))), 1)
	assert_eq(Direction8.from_vector(Vector2.from_angle(deg_to_rad(-20))), 0)
	assert_eq(Direction8.from_vector(Vector2.from_angle(deg_to_rad(179))), 4)


func test_zoom_only_grows_when_the_view_exceeds_the_arena() -> void:
	var arena: Vector2 = Vector2(2560, 1664)
	var base: float = ArenaCamera.BASE_ZOOM
	assert_eq(ArenaCamera.fit_zoom(Vector2(1280, 720), arena), base)
	assert_eq(ArenaCamera.fit_zoom(Vector2(1680, 720), arena), base)
	assert_almost_eq(ArenaCamera.fit_zoom(Vector2(1280, 2275), arena), 2275.0 / 1664.0, 0.001)
