class_name ObstacleMap
extends RefCounted
## Para cada célula da arena, os obstáculos próximos o bastante para importar.

const REACH: float = 48.0

var all: Array[RoundedBox] = []

var _grid: SpatialGrid
var _cells: Array[Array] = []


func _init(area: Rect2, obstacles: Array[RoundedBox]) -> void:
	all = obstacles
	_grid = SpatialGrid.new(area)
	var half_diagonal: float = SpatialGrid.CELL_SIZE * 0.7072
	for _index: int in _grid.rows * _grid.columns:
		_cells.append([] as Array[RoundedBox])
	for obstacle: RoundedBox in obstacles:
		# Só as células em volta: mapas grandes têm milhares delas.
		var extent: Vector2 = obstacle.half_size + Vector2.ONE * (obstacle.radius + REACH + half_diagonal)
		for row: int in range(_grid.get_row(obstacle.center.y - extent.y), _grid.get_row(obstacle.center.y + extent.y) + 1):
			for column: int in range(_grid.get_column(obstacle.center.x - extent.x), _grid.get_column(obstacle.center.x + extent.x) + 1):
				var center: Vector2 = area.position + (Vector2(column, row) + Vector2(0.5, 0.5)) * SpatialGrid.CELL_SIZE
				if obstacle.get_push(center, REACH + half_diagonal) != Vector2.ZERO:
					_cells[row * _grid.columns + column].append(obstacle)


func get_nearby(point: Vector2) -> Array[RoundedBox]:
	return _cells[_grid.get_cell(point)]


func is_blocked(point: Vector2, radius: float) -> bool:
	for obstacle: RoundedBox in get_nearby(point):
		if obstacle.get_push(point, radius) != Vector2.ZERO:
			return true
	return false
