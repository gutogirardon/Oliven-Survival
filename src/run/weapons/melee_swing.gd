class_name MeleeSwing
extends Node2D
## Desenho do golpe em arco. O dano é aplicado antes, pelo WeaponMount.

const DURATION: float = 0.16
const SEGMENTS: int = 20

var _color: Color
var _reach: float
var _half_arc: float
var _time: float = 0.0


func _init(direction: Vector2, reach: float, arc_degrees: float, color: Color) -> void:
	rotation = direction.angle()
	_reach = reach
	_half_arc = deg_to_rad(arc_degrees) / 2.0
	_color = color


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var progress: float = _time / DURATION
	var lead: float = lerpf(-_half_arc, _half_arc, minf(1.0, progress * 1.6 + 0.25))
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in SEGMENTS + 1:
		points.append(Vector2.from_angle(lerpf(-_half_arc, lead, float(index) / SEGMENTS)) * _reach)
	for index: int in range(SEGMENTS, -1, -1):
		# Fino na cauda, grosso na ponta.
		var weight: float = float(index) / SEGMENTS
		points.append(Vector2.from_angle(lerpf(-_half_arc, lead, weight)) * _reach * (0.97 - 0.42 * weight))
	var color: Color = _color
	color.a = 0.75 * (1.0 - progress * progress)
	draw_colored_polygon(points, color)
