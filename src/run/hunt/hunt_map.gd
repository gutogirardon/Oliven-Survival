class_name HuntMap
extends Arena
## Mapa de caça montado a partir da área. A semente é fixa: o lugar é sempre o
## mesmo, e cada andar tem o seu.

const FLOOR_TILES: int = 8
const WALL_TOP: int = 8
const WALL_FACE: int = 9
const PIXELS: int = 128
const TILE: float = 64.0
const SHADOW: Texture2D = preload("res://assets/sprites/shadow.png")
## Nada sólido a esta distância de um lugar importante.
const CLEARING: float = 230.0
const RIFT_SIZE: Vector2i = Vector2i(34, 24)

var camp: Vector2
var stairs_up: Vector2
var stairs_down: Vector2
var dens: PackedVector2Array = PackedVector2Array()
## Onde fica quem precisa ser encontrado.
var hideout: Vector2

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _size: Vector2i
var _blocks: Array[Rect2] = []


## Chamar antes de entrar na árvore.
func build(area: HuntAreaDefinition, floor_number: int, is_rift: bool = false, variation: int = 0) -> void:
	_rng.seed = hash([area.map_seed, floor_number, variation if is_rift else 0])
	_size = RIFT_SIZE if is_rift else area.map_size
	var world: Vector2 = Vector2(_size) * TILE
	if is_rift:
		camp = world / 2.0
		stairs_up = camp
		stairs_down = camp
		hideout = camp
	else:
		_place_landmarks(world)
	_build_tiles(area, 0 if is_rift else area.wall_blocks)
	_scatter_props(area, roundi(area.prop_count * (0.2 if is_rift else 1.0)))
	if not is_rift:
		_dig_dens(world)
	(get_node(^"%PlayerSpawn") as Marker2D).position = camp


## Acampamento em um canto; a descida, no lado oposto.
func _place_landmarks(world: Vector2) -> void:
	var flip: Vector2 = Vector2(_rng.randi() % 2, _rng.randi() % 2)
	var near: Vector2 = Vector2(0.14, 0.2)
	var place: Callable = func(ratio: Vector2) -> Vector2:
		var mirrored: Vector2 = Vector2(1.0 - ratio.x if flip.x > 0.0 else ratio.x, 1.0 - ratio.y if flip.y > 0.0 else ratio.y)
		return mirrored * world
	camp = place.call(near)
	stairs_up = camp
	stairs_down = place.call(Vector2(_rng.randf_range(0.8, 0.88), _rng.randf_range(0.7, 0.8)))
	hideout = place.call(Vector2(_rng.randf_range(0.78, 0.88), _rng.randf_range(0.16, 0.26)))


func _build_tiles(area: HuntAreaDefinition, blocks: int) -> void:
	var tiles: TileMapLayer = get_node(^"%Tiles") as TileMapLayer
	tiles.tile_set = _create_tile_set(area.tiles)
	for y: int in _size.y:
		for x: int in _size.x:
			var tile: int = 0
			if y == 0 or x == 0 or x == _size.x - 1 or y == _size.y - 1:
				tile = WALL_TOP
			elif y == 1:
				tile = WALL_FACE
			else:
				tile = _pick_floor()
			tiles.set_cell(Vector2i(x, y), 0, Vector2i(tile, 0))
	for _index: int in blocks * 6:
		if _blocks.size() >= blocks:
			break
		var size: Vector2i = Vector2i(_rng.randi_range(2, 6), _rng.randi_range(2, 3))
		var corner: Vector2i = Vector2i(_rng.randi_range(4, _size.x - size.x - 4), _rng.randi_range(5, _size.y - size.y - 4))
		var rect: Rect2 = Rect2(Vector2(corner) * TILE, Vector2(size) * TILE)
		if _is_reserved(rect.grow(150.0)) or _blocks.any(func(other: Rect2) -> bool: return other.grow(170.0).intersects(rect)):
			continue
		_blocks.append(rect)
		for y: int in size.y:
			for x: int in size.x:
				tiles.set_cell(corner + Vector2i(x, y), 0, Vector2i(WALL_FACE if y == size.y - 1 else WALL_TOP, 0))
		_add_block(rect)


func _pick_floor() -> int:
	var roll: float = _rng.randf()
	if roll < 0.74:
		return 0 if _rng.randf() < 0.5 else 2
	return _rng.randi_range(1, 3) if roll < 0.9 else _rng.randi_range(4, FLOOR_TILES - 1)


static func _create_tile_set(texture: Texture2D) -> TileSet:
	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i.ONE * PIXELS
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1)
	tile_set.set_physics_layer_collision_mask(0, 0)
	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i.ONE * PIXELS
	tile_set.add_source(source, 0)
	var half: float = PIXELS / 2.0
	for index: int in FLOOR_TILES + 2:
		source.create_tile(Vector2i(index, 0))
		if index >= FLOOR_TILES:
			var data: TileData = source.get_tile_data(Vector2i(index, 0), 0)
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half),
			]))
	return tile_set


## Os monstros não usam a física: a parede entra também como obstáculo.
func _add_block(rect: Rect2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.position = rect.get_center()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	body.add_child(_create_shape(shape))
	get_node(^"Obstacles").add_child(body)


func _scatter_props(area: HuntAreaDefinition, count: int) -> void:
	var weights: PackedFloat32Array = PackedFloat32Array()
	for prop: MapPropDefinition in area.props:
		weights.append(prop.weight)
	var placed: PackedVector2Array = PackedVector2Array()
	for _index: int in count * 4:
		if placed.size() >= count or weights.is_empty():
			return
		var prop: MapPropDefinition = area.props[_rng.rand_weighted(weights)]
		var point: Vector2 = Vector2(_rng.randf_range(2.0, _size.x - 2.0), _rng.randf_range(3.6, _size.y - 1.6)) * TILE
		if _is_reserved(Rect2(point, Vector2.ZERO)) or not _is_free(point, placed, 125.0 + prop.half_width):
			continue
		placed.append(point)
		_add_prop(prop, point)


func _is_free(point: Vector2, others: PackedVector2Array, distance: float) -> bool:
	for block: Rect2 in _blocks:
		if block.grow(distance * 0.8).has_point(point):
			return false
	for other: Vector2 in others:
		if other.distance_to(point) < distance:
			return false
	return true


func _is_reserved(rect: Rect2) -> bool:
	for place: Vector2 in [camp, stairs_down, hideout]:
		if rect.grow(CLEARING).has_point(place):
			return true
	return false


func _add_prop(prop: MapPropDefinition, point: Vector2) -> void:
	var size: Vector2 = prop.texture.get_size() * prop.scale
	var body: StaticBody2D = FadingObstacle.new() if prop.is_tall else StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = point
	var shadow: Sprite2D = Sprite2D.new()
	shadow.texture = SHADOW
	shadow.z_index = -1
	shadow.position = Vector2(4, -4)
	shadow.scale = Vector2((prop.half_width + prop.radius) * 2.7 / 96.0, (prop.radius + 8.0) * 2.0 / 48.0)
	body.add_child(shadow)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = prop.texture
	sprite.scale = Vector2.ONE * prop.scale
	sprite.flip_h = _rng.randf() < 0.5
	sprite.position.y = prop.foot_margin * prop.scale - size.y / 2.0
	body.add_child(sprite)
	var collision: CollisionShape2D = null
	if prop.half_width > 0.0:
		var capsule: CapsuleShape2D = CapsuleShape2D.new()
		capsule.radius = prop.radius
		capsule.height = (prop.half_width + prop.radius) * 2.0
		collision = _create_shape(capsule)
		collision.rotation = PI / 2.0
	else:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = prop.radius
		collision = _create_shape(circle)
	collision.position.y = -prop.radius * 0.6
	body.add_child(collision)
	if body is FadingObstacle:
		(body as FadingObstacle).cover = Rect2(-size.x * 0.42, -size.y * 0.92, size.x * 0.84, size.y * 0.8)
	get_node(^"Obstacles").add_child(body)


static func _create_shape(shape: Shape2D) -> CollisionShape2D:
	var node: CollisionShape2D = CollisionShape2D.new()
	node.shape = shape
	return node


## Tocas em uma grade irregular, longe do acampamento.
func _dig_dens(world: Vector2) -> void:
	var step: Vector2 = Vector2(520.0, 470.0)
	for row: int in floori((world.y - 300.0) / step.y):
		for column: int in floori((world.x - 260.0) / step.x):
			var point: Vector2 = Vector2(200.0, 260.0) + (Vector2(column, row) + Vector2(0.5, 0.5)) * step
			point += Vector2(_rng.randf_range(-110.0, 110.0), _rng.randf_range(-90.0, 90.0))
			if point.distance_to(camp) > 620.0 and _is_free(point, PackedVector2Array(), 60.0):
				dens.append(point)
