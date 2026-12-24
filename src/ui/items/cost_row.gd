class_name CostRow
extends HBoxContainer
## Olivas e materiais: o que se tem ou o que algo custa.

const MISSING: Color = Color(0.98, 0.5, 0.42)


## Com character, o que falta aparece em vermelho.
func show_cost(cost: MaterialCost, character: CharacterData = null, prefix: String = "") -> void:
	var amounts: Dictionary[StringName, int] = cost.get_amounts()
	_clear()
	for id: StringName in amounts:
		var is_missing: bool = character != null and App.items.get_amount(character, id) < amounts[id]
		_add(id, prefix + str(amounts[id]), MISSING if is_missing else Color(0.96, 0.93, 0.86))


func show_wallet(character: CharacterData) -> void:
	_clear()
	for id: StringName in ItemText.MATERIAL_KEYS:
		_add(id, str(App.items.get_amount(character, id)), Color(0.96, 0.93, 0.86))


func show_amounts(amounts: Dictionary[StringName, int]) -> void:
	_clear()
	for id: StringName in amounts:
		_add(id, "+%d" % amounts[id], CardTile.GOLD)


func _clear() -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()


func _add(id: StringName, text: String, color: Color) -> void:
	var icon: TextureRect = TextureRect.new()
	icon.texture = ItemText.MATERIAL_ICONS[id]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(34, 34)
	icon.tooltip_text = ItemText.MATERIAL_KEYS[id]
	add_child(icon)
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", 24)
	add_child(label)
