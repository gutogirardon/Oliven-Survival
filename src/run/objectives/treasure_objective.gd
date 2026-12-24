class_name TreasureObjective
extends WaveObjective
## Baús espalhados que somem com o tempo. Cada um pego já dá seu loot.

const CHEST: Texture2D = preload("res://assets/objectives/chest.png")
const REACH: float = 46.0
const SIZE: Vector2 = Vector2(64, 64)

var _chests: PackedVector2Array = PackedVector2Array()
var _total: int = 0
var _taken: int = 0


func start() -> void:
	for _index: int in definition.count:
		_chests.append(pick_place(_chests, 360.0))
	_total = _chests.size()
	director.spawn_endless(definition.duration)


func update(delta: float) -> Status:
	time += delta
	for index: int in range(_chests.size() - 1, -1, -1):
		if run.player.position.distance_to(_chests[index]) <= REACH:
			run.loot.roll(LootRules.Source.ELITE, _chests[index])
			run.effects.show_ring(_chests[index], 90.0, definition.color)
			run.waves.step_done.emit()
			_chests.remove_at(index)
			_taken += 1
	if _chests.is_empty():
		return Status.DONE
	if time >= definition.duration:
		return Status.DONE if _taken > 0 else Status.FAILED
	return Status.RUNNING


func get_progress() -> String:
	return tr(&"OBJECTIVE_TREASURE").format({"count": _taken, "total": _total, "seconds": get_time_left()})


func get_markers() -> PackedVector2Array:
	return _chests


func draw(canvas: CanvasItem) -> void:
	# Nos últimos segundos, piscam.
	var left: float = definition.duration - time
	var alpha: float = 1.0 if left > 6.0 else 0.55 + 0.45 * sin(time * 12.0)
	for place: Vector2 in _chests:
		canvas.draw_circle(place, 34.0, Color(definition.color, 0.16 * alpha))
		canvas.draw_texture_rect(CHEST, Rect2(place - Vector2(SIZE.x / 2.0, SIZE.y * 0.75), SIZE), false, Color(1, 1, 1, alpha))
