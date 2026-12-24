class_name ArenaCamera
extends Camera2D
## Segue o personagem sem nunca mostrar o exterior da arena.

## Aproximação padrão: deixa os personagens grandes também na tela do celular.
const BASE_ZOOM: float = 1.3
const SHAKE_DECAY: float = 7.0
## Na luta com o boss a câmera se afasta e se inclina para ele.
const BOSS_ZOOM: float = 1.08
const BOSS_LEAN: float = 0.24
const MAX_LEAN: float = 120.0
const FOCUS_TIME: float = 1.2
## Um pouco acima dos pés do personagem.
const REST: Vector2 = Vector2(0.0, -20.0)

var _bounds: Rect2
var _shake: float = 0.0
var _base_zoom: float = BASE_ZOOM
var _focus: Node2D
var _lean: Vector2 = Vector2.ZERO
## Ponto do mundo mostrado no lugar do personagem. INF: nenhum.
var showcase: Vector2 = Vector2.INF


func setup(bounds: Rect2) -> void:
	_bounds = bounds
	limit_left = floori(bounds.position.x)
	limit_top = floori(bounds.position.y)
	limit_right = ceili(bounds.end.x)
	limit_bottom = ceili(bounds.end.y)
	get_viewport().size_changed.connect(_fit_zoom)
	_fit_zoom()
	reset_smoothing()


## Zoom mínimo para que a área visível caiba na arena.
static func fit_zoom(view_size: Vector2, bounds_size: Vector2, base: float = BASE_ZOOM) -> float:
	return maxf(base, maxf(view_size.x / bounds_size.x, view_size.y / bounds_size.y))


func focus_on(target: Node2D) -> void:
	_focus = target
	create_tween().tween_method(func(value: float) -> void:
		_base_zoom = value
		_fit_zoom()
	, _base_zoom, BASE_ZOOM if target == null else BOSS_ZOOM, FOCUS_TIME).set_trans(Tween.TRANS_SINE)


func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _process(delta: float) -> void:
	_shake = lerpf(_shake, 0.0, minf(1.0, SHAKE_DECAY * delta))
	var goal: Vector2 = Vector2.ZERO
	if is_instance_valid(_focus):
		goal = ((_focus.global_position - (get_parent() as Node2D).global_position) * BOSS_LEAN).limit_length(MAX_LEAN)
	if showcase != Vector2.INF:
		goal = showcase - (get_parent() as Node2D).global_position
	_lean = _lean.lerp(goal, minf(1.0, 3.0 * delta))
	# Pela posição, e não pelo offset, para respeitar os limites da arena.
	position = REST + _lean
	offset = Vector2.ZERO
	if _shake > 0.1:
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake


## Área visível, em coordenadas do mundo.
func get_view_rect() -> Rect2:
	var size: Vector2 = get_viewport_rect().size / zoom
	return Rect2(get_screen_center_position() - size / 2.0, size)


func _fit_zoom() -> void:
	zoom = Vector2.ONE * fit_zoom(get_viewport_rect().size, _bounds.size, _base_zoom)
