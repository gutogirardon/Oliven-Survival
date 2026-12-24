class_name MapCard
extends Button
## Cartão de um mapa: imagem, nome, descrição e dificuldade.

const PIP: Texture2D = preload("res://assets/title/pip.png")

var arena: ArenaDefinition

@onready var _thumbnail: TextureRect = %Thumbnail
@onready var _name: Label = %MapName
@onready var _description: Label = %MapDescription
@onready var _pips: HBoxContainer = %Pips


func setup(p_arena: ArenaDefinition) -> void:
	arena = p_arena
	_thumbnail.texture = arena.thumbnail
	_name.text = arena.name_key
	_description.text = arena.description_key
	for index: int in 3:
		var pip: TextureRect = TextureRect.new()
		pip.texture = PIP
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pip.custom_minimum_size = Vector2(30, 30)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.modulate = Color.WHITE if index < arena.difficulty else Color(1, 1, 1, 0.2)
		_pips.add_child(pip)


func set_chosen(chosen: bool) -> void:
	button_pressed = chosen
	_thumbnail.modulate = Color.WHITE if chosen else Color(0.62, 0.65, 0.7)
