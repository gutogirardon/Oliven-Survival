class_name CardTile
extends Button
## Carta pequena da coleção e do mercador.

enum Look { PLAIN, MARKED, LOCKED }

const GOLD: Color = Color(0.89, 0.74, 0.33)

var card: CardDefinition

static var _boxes: Dictionary[String, StyleBoxFlat] = {}

var _is_chosen: bool = false

@onready var _frame: Panel = %Frame
@onready var _icon: TextureRect = %Icon
@onready var _lock: TextureRect = %Lock
@onready var _name: Label = %TileName
@onready var _caption: Label = %Caption


func setup(p_card: CardDefinition) -> void:
	card = p_card
	_icon.texture = card.icon
	_name.text = card.name_key
	set_chosen(false)


func set_look(look: Look, caption: String) -> void:
	_icon.modulate = Color(0.3, 0.34, 0.38) if look == Look.LOCKED else Color.WHITE
	_lock.visible = look == Look.LOCKED
	_caption.text = caption
	_caption.add_theme_color_override(&"font_color", GOLD if look == Look.MARKED else Color(0.74, 0.77, 0.74))


func set_chosen(chosen: bool) -> void:
	_is_chosen = chosen
	_frame.add_theme_stylebox_override(
		&"panel", _get_box(ContentDB.rarities.get_color(card.rarity), _is_chosen)
	)


## As mesmas molduras servem a todas as cartas.
static func _get_box(color: Color, chosen: bool) -> StyleBoxFlat:
	var key: String = "%s%s" % [color.to_html(), chosen]
	if not _boxes.has(key):
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(0.16, 0.225, 0.235) if chosen else Color(0.075, 0.115, 0.125)
		box.border_color = color if chosen else color.darkened(0.35)
		box.set_border_width_all(5 if chosen else 3)
		box.set_corner_radius_all(12)
		_boxes[key] = box
	return _boxes[key]
