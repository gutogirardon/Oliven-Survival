class_name SpawnPlacement
## Escolhe onde um monstro surge: dentro da arena, fora da visão e livre de obstáculos.

const ATTEMPTS: int = 24


static func pick(
	rng: RandomNumberGenerator,
	area: Rect2,
	view: Rect2,
	player_position: Vector2,
	obstacles: ObstacleMap,
	radius: float
) -> Vector2:
	var inner: Rect2 = area.grow(-radius)
	var hidden: Rect2 = view.grow(radius * 2.0)
	var fallback: Vector2 = inner.get_center()
	var fallback_distance: float = -1.0
	for _attempt: int in ATTEMPTS:
		var point: Vector2 = Vector2(
			rng.randf_range(inner.position.x, inner.end.x),
			rng.randf_range(inner.position.y, inner.end.y)
		)
		if obstacles.is_blocked(point, radius):
			continue
		if not hidden.has_point(point):
			return point
		# Sem lugar fora da visão, vale o ponto mais distante do jogador.
		var distance: float = point.distance_squared_to(player_position)
		if distance > fallback_distance:
			fallback_distance = distance
			fallback = point
	return fallback
