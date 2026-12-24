class_name CombatEffects
extends Node2D
## Números de dano, desaparecimento de monstros e avisos no chão. Só visual, em um único nó.

signal warning_shown
signal explosion_shown

enum Kind { NUMBER, DEATH, WARNING, RING, EXPLOSION, TEXT }

const MAX_NUMBERS: int = 40
const NUMBER_TIME: float = 0.55
const RING_TIME: float = 0.32
const TEXT_TIME: float = 1.1
const DEATH_TIME: float = 0.2
const NORMAL_COLOR: Color = Color(1.0, 0.98, 0.92)
const CRITICAL_COLOR: Color = Color(1.0, 0.82, 0.3)
const OUTLINE_COLOR: Color = Color(0.08, 0.1, 0.11)
const WARNING_COLOR: Color = Color(1.0, 0.35, 0.25)

class Effect:
	var kind: Kind
	var position: Vector2
	var time: float = 0.0
	var duration: float
	var text: String
	var is_critical: bool
	var enemy: EnemyDefinition
	var radius: float
	var color: Color

var _effects: Array[Effect] = []
var _number_count: int = 0

@onready var _font: Font = ThemeDB.fallback_font


func show_damage(point: Vector2, result: DamageResult) -> void:
	# Com muitos golpes simultâneos, números extras só atrapalham a leitura.
	if _number_count >= MAX_NUMBERS and not result.is_critical:
		return
	var effect: Effect = _add(Kind.NUMBER, point + Vector2(randf_range(-10.0, 10.0), -26.0), NUMBER_TIME)
	effect.text = str(maxi(1, roundi(result.amount)))
	effect.is_critical = result.is_critical
	_number_count += 1


func show_death(enemy: Enemy) -> void:
	_add(Kind.DEATH, enemy.position, DEATH_TIME).enemy = enemy.definition


func show_warning(point: Vector2, radius: float, duration: float) -> void:
	_add(Kind.WARNING, point, duration).radius = radius
	warning_shown.emit()


func show_ring(point: Vector2, radius: float, color: Color) -> void:
	var effect: Effect = _add(Kind.RING, point, RING_TIME)
	effect.radius = radius
	effect.color = color


func show_explosion(point: Vector2, radius: float, color: Color) -> void:
	var effect: Effect = _add(Kind.EXPLOSION, point, RING_TIME)
	effect.radius = radius
	effect.color = color
	explosion_shown.emit()


func show_text(point: Vector2, text: String, color: Color) -> void:
	var effect: Effect = _add(Kind.TEXT, point, TEXT_TIME)
	effect.text = text
	effect.color = color


func _add(kind: Kind, point: Vector2, duration: float) -> Effect:
	var effect: Effect = Effect.new()
	effect.kind = kind
	effect.position = point
	effect.duration = duration
	_effects.append(effect)
	return effect


func _process(delta: float) -> void:
	if _effects.is_empty():
		return
	for index: int in range(_effects.size() - 1, -1, -1):
		var effect: Effect = _effects[index]
		effect.time += delta
		if effect.time >= effect.duration:
			if effect.kind == Kind.NUMBER:
				_number_count -= 1
			_effects.remove_at(index)
	queue_redraw()


func _draw() -> void:
	for effect: Effect in _effects:
		var progress: float = effect.time / effect.duration
		match effect.kind:
			Kind.NUMBER:
				_draw_number(effect, progress)
			Kind.DEATH:
				_draw_death(effect, progress)
			Kind.WARNING:
				_draw_warning(effect, progress)
			Kind.RING:
				_draw_ring(effect, progress, 0.16)
			Kind.EXPLOSION:
				_draw_ring(effect, progress, 0.5)
			Kind.TEXT:
				_draw_text(effect.text, effect.position, effect.color, 28, progress)


func _draw_number(effect: Effect, progress: float) -> void:
	var color: Color = CRITICAL_COLOR if effect.is_critical else NORMAL_COLOR
	_draw_text(effect.text, effect.position, color, 30 if effect.is_critical else 20, progress)


func _draw_text(text: String, origin: Vector2, color: Color, size: int, progress: float) -> void:
	var alpha: float = 1.0 - smoothstep(0.55, 1.0, progress)
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var point: Vector2 = origin + Vector2(-width / 2.0, -30.0 * ease(progress, 0.4))
	draw_string_outline(
		_font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(OUTLINE_COLOR, alpha)
	)
	draw_string(_font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(color, alpha))


## fill é a opacidade do miolo: alta em explosões, baixa em ondas.
func _draw_ring(effect: Effect, progress: float, fill: float) -> void:
	var radius: float = effect.radius * ease(progress, 0.35)
	var alpha: float = 1.0 - progress
	draw_circle(effect.position, radius, Color(effect.color, fill * alpha))
	draw_arc(effect.position, radius, 0.0, TAU, 48, Color(effect.color, 0.9 * alpha), 3.0 + 7.0 * alpha)


func _draw_death(effect: Effect, progress: float) -> void:
	var texture: Texture2D = effect.enemy.texture
	var frame: Vector2 = Vector2(texture.get_width() / float(effect.enemy.frame_count), texture.get_height() / 2.0)
	var stretch: Vector2 = (Vector2.ONE * Enemy.SPRITE_SCALE).lerp(Vector2(0.52, 0.08), progress)
	var size: Vector2 = frame * stretch
	var feet: Vector2 = effect.position + Vector2(0.0, Enemy.FOOT_MARGIN * stretch.y)
	draw_texture_rect_region(
		texture, Rect2(feet - Vector2(size.x / 2.0, size.y), size),
		Rect2(Vector2(0.0, frame.y), frame), Color(1.0, 1.0, 1.0, 1.0 - progress)
	)


func _draw_warning(effect: Effect, progress: float) -> void:
	draw_set_transform(effect.position, 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, effect.radius * 1.4, Color(WARNING_COLOR, 0.18))
	draw_circle(Vector2.ZERO, effect.radius * 1.4 * progress, Color(WARNING_COLOR, 0.35))
	draw_arc(Vector2.ZERO, effect.radius * 1.4, 0.0, TAU, 28, Color(WARNING_COLOR, 0.9), 2.5)
	draw_set_transform(Vector2.ZERO)
