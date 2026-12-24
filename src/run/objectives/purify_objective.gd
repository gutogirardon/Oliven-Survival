class_name PurifyObjective
extends WaveObjective
## Ficar dentro de cada área até limpá-la. Sair só pausa o progresso.

const RADIUS: float = 105.0

var _places: PackedVector2Array = PackedVector2Array()
var _progress: PackedFloat32Array = PackedFloat32Array()


func start() -> void:
	for _index: int in definition.count:
		_places.append(pick_place(_places, 420.0, 130.0))
		_progress.append(0.0)
	director.spawn_endless(definition.duration * definition.count * 1.8)


func update(delta: float) -> Status:
	time += delta
	var cleared: int = 0
	for index: int in _places.size():
		if _progress[index] < 1.0 and run.player.position.distance_to(_places[index]) <= RADIUS:
			_progress[index] = minf(1.0, _progress[index] + delta / definition.duration)
			if _progress[index] >= 1.0:
				run.effects.show_ring(_places[index], RADIUS * 2.0, definition.color)
				run.waves.step_done.emit()
		cleared += int(_progress[index] >= 1.0)
	return Status.DONE if cleared == _places.size() else Status.RUNNING


func get_progress() -> String:
	var cleared: int = 0
	for value: float in _progress:
		cleared += int(value >= 1.0)
	return tr(&"OBJECTIVE_PURIFY").format({"count": cleared, "total": _places.size()})


func get_markers() -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	for index: int in _places.size():
		if _progress[index] < 1.0:
			result.append(_places[index])
	return result


func draw(canvas: CanvasItem) -> void:
	for index: int in _places.size():
		if _progress[index] >= 1.0:
			continue
		canvas.draw_circle(_places[index], RADIUS, Color(0.35, 0.12, 0.42, 0.34))
		canvas.draw_circle(_places[index], RADIUS * sqrt(_progress[index]), Color(definition.color, 0.38))
		canvas.draw_arc(_places[index], RADIUS, 0.0, TAU, 56, Color(0.75, 0.5, 0.95, 0.8), 3.0, true)
		canvas.draw_arc(
			_places[index], RADIUS + 6.0, -PI / 2.0, -PI / 2.0 + TAU * _progress[index], 56, definition.color, 7.0, true
		)
