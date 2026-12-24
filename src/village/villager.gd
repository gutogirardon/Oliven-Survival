class_name Villager
extends Node2D
## Morador: respira e fala quando o personagem se aproxima. Uma fala por visita.

const FRAMES: int = 4
const FPS: float = 4.0
const TALK_DISTANCE: float = 190.0

@export var texture: Texture2D
@export var line_keys: Array[StringName] = []

var _time: float = 0.0
var _next_line: int = 0
var _is_near: bool = false
var _hero: Node2D
var _fade: Tween

@onready var _body: Sprite2D = $Body
@onready var _bubble: PanelContainer = %Bubble
@onready var _text: Label = %Line


func _ready() -> void:
	_body.texture = texture
	_next_line = randi() % maxi(1, line_keys.size())
	_bubble.modulate.a = 0.0


func _process(delta: float) -> void:
	_time += delta
	_body.frame = int(_time * FPS) % FRAMES
	if _hero == null:
		_hero = get_tree().get_first_node_in_group(&"player") as Node2D
		return
	var near: bool = global_position.distance_to(_hero.global_position) < TALK_DISTANCE
	if near != _is_near:
		_is_near = near
		_show_bubble(near)


func _show_bubble(shown: bool) -> void:
	if line_keys.is_empty():
		return
	if shown:
		_text.text = line_keys[_next_line]
		_next_line = (_next_line + 1) % line_keys.size()
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_bubble, ^"modulate:a", 1.0 if shown else 0.0, 0.2)
