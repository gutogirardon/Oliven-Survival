class_name SpatialGrid
extends RefCounted
## Grade para achar vizinhos sem comparar todos com todos. Guarda índices em listas
## encadeadas (heads aponta o primeiro da célula, next o seguinte), sem alocar por quadro.

const CELL_SIZE: float = 48.0
const NONE: int = -1

var columns: int
var rows: int
var heads: PackedInt32Array = PackedInt32Array()
var next: PackedInt32Array = PackedInt32Array()

var _origin: Vector2


func _init(area: Rect2) -> void:
	_origin = area.position
	columns = maxi(1, ceili(area.size.x / CELL_SIZE))
	rows = maxi(1, ceili(area.size.y / CELL_SIZE))
	heads.resize(columns * rows)
	heads.fill(NONE)


func rebuild(positions: PackedVector2Array) -> void:
	heads.fill(NONE)
	next.resize(positions.size())
	for index: int in positions.size():
		var cell: int = get_cell(positions[index])
		next[index] = heads[cell]
		heads[cell] = index


func get_column(x: float) -> int:
	return clampi(int((x - _origin.x) / CELL_SIZE), 0, columns - 1)


func get_row(y: float) -> int:
	return clampi(int((y - _origin.y) / CELL_SIZE), 0, rows - 1)


func get_cell(point: Vector2) -> int:
	return get_row(point.y) * columns + get_column(point.x)
