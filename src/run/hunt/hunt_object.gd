class_name HuntObject
extends Node2D
## Algo do mundo com que se pode interagir: saída, escada, fenda, morador.

enum Kind { EXIT, STAIRS_DOWN, STAIRS_UP, RIFT, NPC, LOST }

const REACH: float = 96.0
const PROMPT_KEYS: Dictionary[Kind, StringName] = {
	Kind.EXIT: &"HUNT_PROMPT_EXIT", Kind.STAIRS_DOWN: &"HUNT_PROMPT_DOWN", Kind.STAIRS_UP: &"HUNT_PROMPT_UP",
	Kind.RIFT: &"HUNT_PROMPT_RIFT", Kind.NPC: &"HUNT_PROMPT_TALK", Kind.LOST: &"HUNT_PROMPT_HELP",
}

var kind: Kind
## Segundos até sumir; 0 = fica para sempre.
var time_left: float = 0.0
## Aviso sobre a cabeça: "!" novidade, "?" entrega.
var mark: String = "":
	set(value):
		mark = value
		if _mark != null:
			_mark.text = value

var _sprite: Sprite2D = Sprite2D.new()
var _mark: Label
var _is_person: bool = false
var _spins: bool = false
var _age: float = 0.0


static func create(p_kind: Kind, texture: Texture2D, point: Vector2, scale_factor: float = 0.5) -> HuntObject:
	var object: HuntObject = HuntObject.new()
	object.kind = p_kind
	object.position = point
	object._is_person = p_kind == Kind.NPC or p_kind == Kind.LOST
	object._spins = p_kind == Kind.RIFT
	object._sprite.texture = texture
	object._sprite.scale = Vector2.ONE * scale_factor
	if object._is_person:
		object._sprite.hframes = 4
		object._sprite.offset.y = -73.0
	elif object._spins:
		object._sprite.position.y = -40.0
	elif p_kind == Kind.EXIT:
		object._sprite.position.y = -texture.get_height() * scale_factor * 0.5 + 4.0
	else:
		object.z_index = -4
	object.add_child(object._sprite)
	return object


func _ready() -> void:
	if not _is_person:
		return
	_mark = Label.new()
	_mark.text = mark
	_mark.theme_type_variation = &"DisplayLabel"
	_mark.add_theme_font_size_override(&"font_size", 44)
	_mark.add_theme_color_override(&"font_color", Color(1.0, 0.84, 0.35))
	_mark.add_theme_color_override(&"font_outline_color", Color(0.08, 0.1, 0.11))
	_mark.add_theme_constant_override(&"outline_size", 10)
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark.position = Vector2(-40, -122)
	_mark.size = Vector2(80, 50)
	_mark.z_index = 12
	add_child(_mark)


func _process(delta: float) -> void:
	_age += delta
	if _is_person:
		_sprite.frame = int(_age * 4.0) % 4
		_mark.position.y = -122.0 + 4.0 * sin(_age * 4.0)
	if _spins:
		_sprite.rotation = _age * 1.6
		_sprite.scale = Vector2.ONE * (0.46 + 0.03 * sin(_age * 3.0)) * clampf(_age * 2.5, 0.0, 1.0)
	if time_left > 0.0:
		time_left -= delta
		if time_left <= 0.0:
			queue_free()


func tint(color: Color) -> void:
	_sprite.modulate = color
