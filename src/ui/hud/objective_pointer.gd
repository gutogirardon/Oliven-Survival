class_name ObjectivePointer
extends Control
## Setas na borda da tela: retrato do boss e lugares do objetivo fora de vista.

const RADIUS: float = 34.0
## Folga até a borda; maior em cima (Pausa e objetivo) e embaixo (vida do boss).
const MARGIN: Vector4 = Vector4(56, 196, 56, 124)

var _run: RunController
var _boss: Boss


func setup(run: RunController) -> void:
	_run = run


func set_boss(boss: Boss) -> void:
	_boss = boss


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if is_instance_valid(_boss) and not _boss.health.is_dead:
		_draw_pointer(_boss.position + Vector2(0.0, -90.0), _boss.boss.accent, _boss.boss.portrait)
	if _run == null:
		return
	for marker: RunController.Marker in _run.get_markers():
		_draw_pointer(marker.position, marker.color, marker.icon)
	if _run.waves.objective == null:
		return
	var objective: WaveObjective = _run.waves.objective
	for marker: Vector2 in objective.get_markers():
		_draw_pointer(marker, objective.definition.color, objective.definition.icon)


func _draw_pointer(world: Vector2, color: Color, icon: Texture2D) -> void:
	var target: Vector2 = _run.get_viewport().get_canvas_transform() * world
	if get_rect().grow(10.0).has_point(target):
		return
	var place: Vector2 = target.clamp(Vector2(MARGIN.x, MARGIN.y), size - Vector2(MARGIN.z, MARGIN.w))
	var direction: Vector2 = place.direction_to(target)
	var side: Vector2 = direction.orthogonal() * 13.0
	draw_colored_polygon(PackedVector2Array([
		place + direction * (RADIUS + 20.0), place + direction * RADIUS + side, place + direction * RADIUS - side,
	]), color)
	draw_circle(place, RADIUS, Color(0.05, 0.08, 0.09, 0.85))
	draw_arc(place, RADIUS, 0.0, TAU, 40, color, 3.0, true)
	var half: float = RADIUS * (1.0 if icon == null or icon.get_width() > 200 else 0.7)
	if icon != null:
		draw_texture_rect(icon, Rect2(place - Vector2.ONE * half, Vector2.ONE * half * 2.0), false)
