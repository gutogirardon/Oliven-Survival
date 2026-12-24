class_name Arena
extends Node2D
## Arena editável no Godot: o desenho do TileMapLayer define piso, muros e limites.

var _walkable_area: Rect2
var _obstacles: ObstacleMap

@onready var _tiles: TileMapLayer = %Tiles
@onready var _player_spawn: Marker2D = %PlayerSpawn
@onready var _obstacle_root: Node2D = $Obstacles


## Retângulo de toda a arena, incluindo os muros, em coordenadas globais.
func get_bounds() -> Rect2:
	var used: Rect2i = _tiles.get_used_rect()
	var tile_size: Vector2 = _get_tile_size()
	return Rect2(_tiles.global_position + Vector2(used.position) * tile_size, Vector2(used.size) * tile_size)


func get_player_spawn() -> Vector2:
	return _player_spawn.global_position


## Área de piso, sem os muros: envolve todos os blocos sem colisão.
func get_walkable_area() -> Rect2:
	if _walkable_area.has_area():
		return _walkable_area
	var tile_size: Vector2 = _get_tile_size()
	for cell: Vector2i in _tiles.get_used_cells():
		if _tiles.get_cell_tile_data(cell).get_collision_polygons_count(0) > 0:
			continue
		var rect: Rect2 = Rect2(_tiles.global_position + Vector2(cell) * tile_size, tile_size)
		_walkable_area = rect if not _walkable_area.has_area() else _walkable_area.merge(rect)
	return _walkable_area


## Obstáculos em forma simplificada, para o movimento centralizado dos monstros.
func get_obstacles() -> ObstacleMap:
	if _obstacles == null:
		var boxes: Array[RoundedBox] = []
		for node: Node in _obstacle_root.find_children("*", "CollisionShape2D", true, false):
			boxes.append(_to_rounded_box(node as CollisionShape2D))
		_obstacles = ObstacleMap.new(get_walkable_area(), boxes)
	return _obstacles


## Os blocos são desenhados em dobro e exibidos pela metade, para ficarem nítidos.
func _get_tile_size() -> Vector2:
	return Vector2(_tiles.tile_set.tile_size) * _tiles.scale


func _to_rounded_box(node: CollisionShape2D) -> RoundedBox:
	var half_size: Vector2 = Vector2.ZERO
	var radius: float = 0.0
	if node.shape is RectangleShape2D:
		half_size = (node.shape as RectangleShape2D).size / 2.0
	elif node.shape is CapsuleShape2D:
		var capsule: CapsuleShape2D = node.shape as CapsuleShape2D
		radius = capsule.radius
		half_size = Vector2(0.0, capsule.height / 2.0 - capsule.radius)
	elif node.shape is CircleShape2D:
		radius = (node.shape as CircleShape2D).radius
	else:
		push_error("Forma de obstáculo não suportada: %s" % node.get_path())
	# Só rotações de 90 graus são representadas com exatidão.
	return RoundedBox.new(node.global_position, half_size.rotated(node.global_rotation).abs(), radius)
