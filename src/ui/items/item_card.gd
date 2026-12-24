class_name ItemCard
extends VBoxContainer
## Tudo sobre um item: atributos, encantamento e conjunto.

const MUTED: Color = Color(0.62, 0.67, 0.66)

@onready var _icon: TextureRect = %ItemIcon
@onready var _name: Label = %ItemName
@onready var _kind: Label = %ItemKind
@onready var _main: Label = %ItemMain
@onready var _lines: VBoxContainer = %ItemLines


## character serve para contar as peças do conjunto já equipadas.
## is_short mostra só o cabeçalho e o encantamento, para telas com opções embaixo.
func show_item(item: ItemData, character: CharacterData, is_short: bool = false) -> void:
	modulate.a = 0.0 if item == null else 1.0
	if item == null:
		return
	var catalog: ItemCatalog = ContentDB.items
	var color: Color = ItemText.get_color(item)
	_icon.texture = catalog.get_base(item).icon
	_name.text = ItemText.get_title(item)
	_name.add_theme_color_override(&"font_color", color)
	_kind.text = ItemText.get_kind(item)
	_main.text = ItemText.get_main_line(item)
	for old: Node in _lines.get_children():
		_lines.remove_child(old)
		old.queue_free()
	for affix: ItemData.Affix in ([] as Array[ItemData.Affix] if is_short else item.affixes):
		_add(ItemText.get_affix_line(item, affix), Color(0.62, 0.82, 0.98))
	var enchant: EnchantDefinition = catalog.enchants.get(item.enchant_id) as EnchantDefinition
	if enchant != null:
		_add("%s: %s" % [tr(enchant.name_key), tr(enchant.description_key)], Color(0.98, 0.72, 0.42))
	var item_set: ItemSetDefinition = catalog.get_set(item)
	if item_set == null or is_short:
		return
	var worn: int = catalog.count_sets(character.get_worn_items()).get(item_set.id, 0)
	_add(tr(&"SET_TITLE").format({"name": tr(item_set.name_key), "count": worn}), CardTile.GOLD)
	for bonus: ItemSetBonus in item_set.bonuses:
		_add(
			tr(&"SET_BONUS").format({"count": bonus.pieces, "text": tr(bonus.description_key)}),
			CharacterSheet.GAIN if worn >= bonus.pieces else MUTED
		)


func _add(text: String, color: Color) -> void:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", 20)
	_lines.add_child(label)
