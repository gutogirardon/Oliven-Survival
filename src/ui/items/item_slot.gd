class_name ItemSlot
extends Button
## Quadrado de um item ou de um espaço vazio.

const EMPTY_ICONS: Array[Texture2D] = [
	preload("res://assets/items/slot_helmet.png"), preload("res://assets/items/slot_armor.png"),
	preload("res://assets/items/slot_gloves.png"), preload("res://assets/items/slot_weapon.png"),
	preload("res://assets/items/slot_amulet.png"), preload("res://assets/items/slot_boots.png"),
	preload("res://assets/items/slot_ring.png"), preload("res://assets/items/slot_belt.png"),
]

var item: ItemData

static var _boxes: Dictionary[String, StyleBoxFlat] = {}

@onready var _frame: Panel = %Frame
@onready var _icon: TextureRect = %Icon
@onready var _upgrade: Label = %Upgrade
@onready var _lock: TextureRect = %Lock
@onready var _tag: Label = %Tag


## Vazio com slot >= 0 mostra a silhueta da peça que falta.
func show_item(p_item: ItemData, slot: int = -1) -> void:
	item = p_item
	_upgrade.text = ""
	_lock.hide()
	_tag.text = ""
	if item == null:
		_icon.texture = EMPTY_ICONS[slot] if slot >= 0 else null
	else:
		_icon.texture = ContentDB.items.get_base(item).icon
		_upgrade.text = "+%d" % item.upgrade if item.upgrade > 0 else ""
		_lock.visible = item.is_locked
	set_chosen(false)


## Também mostra cartas, na tela de resultado.
func show_card(card: CardDefinition, tag: String) -> void:
	item = null
	_icon.texture = card.icon
	_upgrade.text = ""
	_lock.hide()
	_tag.text = tag
	_frame.add_theme_stylebox_override(&"panel", _get_box(ContentDB.rarities.get_color(card.rarity), false, true))


## Marca curta no canto: E de equipado, por exemplo.
func set_tag(text: String) -> void:
	_tag.text = text


func set_chosen(chosen: bool) -> void:
	var color: Color = Color(0.25, 0.32, 0.33) if item == null else ItemText.get_color(item)
	_frame.add_theme_stylebox_override(&"panel", _get_box(color, chosen, item != null))


static func _get_box(color: Color, chosen: bool, filled: bool) -> StyleBoxFlat:
	var key: String = "%s%s%s" % [color.to_html(), chosen, filled]
	if not _boxes.has(key):
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(0.06, 0.09, 0.1) if not filled else Color(0.075, 0.115, 0.125).lerp(color, 0.3 if chosen else 0.14)
		box.border_color = Color(0.98, 0.95, 0.85) if chosen else color
		box.set_border_width_all(4 if chosen else 3)
		box.set_corner_radius_all(10)
		_boxes[key] = box
	return _boxes[key]
