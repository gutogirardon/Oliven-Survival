class_name WatchingEyes
extends Node2D
## Olhos da horda que aparecem, piscam e somem na mata escura.

const COLOR: Color = Color(1.0, 0.84, 0.47)
const FADE_SPEED: float = 5.0

## Onde cada par aparece, em coordenadas da ilustração. z é o tamanho.
@export var places: PackedVector3Array = PackedVector3Array()

class Pair:
	var openness: float = 0.0
	var target: float = 0.0
	var wait: float = 0.0
	var blinks_left: int = 0

var _pairs: Array[Pair] = []


func _ready() -> void:
	for _place: Vector3 in places:
		var pair: Pair = Pair.new()
		pair.wait = randf_range(0.3, 6.0)
		_pairs.append(pair)


func _process(delta: float) -> void:
	for pair: Pair in _pairs:
		pair.wait -= delta
		if pair.wait <= 0.0:
			_advance(pair)
		pair.openness = move_toward(pair.openness, pair.target, delta * FADE_SPEED)
	queue_redraw()


func _advance(pair: Pair) -> void:
	if pair.target > 0.0:
		pair.target = 0.0
		pair.blinks_left -= 1
		# Entre piscadas fecha por um instante; no fim, some por vários segundos.
		pair.wait = 0.22 if pair.blinks_left > 0 else randf_range(3.0, 9.0)
	else:
		if pair.blinks_left <= 0:
			pair.blinks_left = randi_range(1, 3)
		pair.target = 1.0
		pair.wait = randf_range(1.0, 2.8)


func _draw() -> void:
	for index: int in places.size():
		var openness: float = _pairs[index].openness
		if openness <= 0.02:
			continue
		var place: Vector3 = places[index]
		for side: float in [-1.0, 1.0]:
			var center: Vector2 = Vector2(place.x + side * place.z * 1.5, place.y)
			draw_set_transform(center, side * 0.25, Vector2(1.0, 0.75 * openness))
			draw_circle(Vector2.ZERO, place.z * 1.9, Color(COLOR, 0.13))
			draw_circle(Vector2.ZERO, place.z, COLOR)
			draw_circle(Vector2(0.0, 0.0), place.z * 0.42, Color(0.1, 0.12, 0.16))
