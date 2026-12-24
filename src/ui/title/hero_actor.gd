class_name HeroActor
extends Node2D
## Um herói do acampamento: classe na criação, personagem salvo ou vaga livre.

signal chosen

const EMPTY_TEXTURE: Texture2D = preload("res://assets/title/hero_empty.png")
const FRAME_COUNT: int = 4
const FPS: float = 4.0
const REST_SCALE: float = 0.52
const LINE_SCALE: float = 0.58
const SELECTED_SCALE: float = 0.8
const DIMMED: Color = Color(0.7, 0.71, 0.79)

var _time: float = randf() * FRAME_COUNT
var _hop: float = 0.0:
	set(value):
		_hop = value
		_sprite.position.y = -166.0 - sin(value * PI) * 34.0
var _tween: Tween
var _walk: Tween
var _presence: Tween

@onready var _sprite: Sprite2D = %Sprite
@onready var _spot: Sprite2D = %Spot
@onready var _button: Button = %Button
@onready var _caption: Label = %Caption


func _ready() -> void:
	_button.pressed.connect(chosen.emit)


func show_class(definition: ClassDefinition) -> void:
	_show(definition.portrait, definition.color, "")


func show_character(character: CharacterData) -> void:
	var definition: ClassDefinition = ContentDB.get_class_definition(character.class_id)
	_show(definition.portrait, definition.color, character.name)


func show_empty(caption_key: StringName) -> void:
	_show(EMPTY_TEXTURE, Color(0.89, 0.74, 0.33), tr(caption_key))


func _show(texture: Texture2D, color: Color, caption: String) -> void:
	_sprite.texture = texture
	_spot.modulate = Color(color, _spot.modulate.a)
	_caption.text = caption
	_caption.visible = not caption.is_empty()


func set_clickable(clickable: bool) -> void:
	_button.visible = clickable


## Aparece ou some por inteiro.
func set_present(present: bool, duration: float) -> void:
	if _presence != null:
		_presence.kill()
	set_clickable(present)
	if duration <= 0.0:
		visible = present
		modulate.a = 1.0 if present else 0.0
		return
	if present:
		show()
	_presence = create_tween()
	_presence.tween_property(self, ^"modulate:a", 1.0 if present else 0.0, duration)
	if not present:
		_presence.tween_callback(hide)


func move_to(target: Vector2, duration: float) -> void:
	if _walk != null:
		_walk.kill()
		_hop = 0.0
	if duration <= 0.0:
		position = target
		return
	_walk = create_tween().set_parallel()
	_walk.tween_property(self, ^"position", target, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Passinhos: um salto curto a cada quarto de segundo.
	var steps: float = maxf(1.0, roundf(duration / 0.25))
	_walk.tween_method(func(value: float) -> void: _hop = fmod(value, 1.0) * 0.45, 0.0, steps, duration)
	_walk.chain().tween_callback(func() -> void: _hop = 0.0)


## Estado em repouso, volta da fogueira.
func rest(duration: float) -> void:
	_animate(REST_SCALE, Color.WHITE, 0.0, duration)


func set_selected(selected: bool, duration: float) -> void:
	_animate(
		SELECTED_SCALE if selected else LINE_SCALE, Color.WHITE if selected else DIMMED,
		0.55 if selected else 0.0, duration
	)
	# O nome do escolhido já aparece grande na interface.
	_caption.visible = not selected and not _caption.text.is_empty()


func hop() -> void:
	create_tween().tween_property(self, ^"_hop", 1.0, 0.32).from(0.0)


func _animate(target_scale: float, color: Color, spot_alpha: float, duration: float) -> void:
	if _tween != null:
		_tween.kill()
	if duration <= 0.0:
		scale = Vector2.ONE * target_scale
		_sprite.modulate = color
		_spot.modulate.a = spot_alpha
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, ^"scale", Vector2.ONE * target_scale, duration)
	_tween.tween_property(_sprite, ^"modulate", color, duration).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_spot, ^"modulate:a", spot_alpha, duration).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_time += delta * FPS
	_sprite.frame = int(_time) % FRAME_COUNT
