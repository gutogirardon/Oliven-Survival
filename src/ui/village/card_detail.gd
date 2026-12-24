class_name CardDetail
extends VBoxContainer
## Tudo sobre uma carta: raridade, condição e o que cada nível faz.

## Níveis mostrados nas cartas sem limite.
const UNLIMITED_PREVIEW: int = 5
const TAG_KEYS: Dictionary[StringName, StringName] = {
	&"projectile": &"TAG_PROJECTILE", &"area": &"TAG_AREA", &"skill": &"TAG_SKILL",
}

@onready var _icon: TextureRect = %DetailIcon
@onready var _name: Label = %DetailName
@onready var _kind: Label = %DetailKind
@onready var _requirement: Label = %Requirement
@onready var _levels: VBoxContainer = %Levels
@onready var _scroll: ScrollContainer = %LevelScroll


## current destaca o nível atual da carta; 0 se ainda não é do personagem.
func show_card(card: CardDefinition, current: int = 0) -> void:
	modulate.a = 0.0 if card == null else 1.0
	if card == null:
		return
	_icon.texture = card.icon
	_name.text = card.name_key
	_kind.text = tr(&"CARD_KIND").format({
		"category": tr(CardDefinition.CATEGORY_KEYS[card.category]), "rarity": tr(CardDefinition.RARITY_KEYS[card.rarity]),
	})
	_kind.add_theme_color_override(&"font_color", ContentDB.rarities.get_color(card.rarity))
	var notes: PackedStringArray = PackedStringArray()
	var source: BossDefinition = ContentDB.get_card_source(card.id)
	if source != null:
		notes.append(tr(&"CARD_WORLD_SOURCE" if ContentDB.get_boss_arena(source) is HuntAreaDefinition else &"CARD_SOURCE").format({
			"boss": tr(source.name_key),
			"arena": tr(ContentDB.get_boss_arena(source).name_key),
			"chance": roundi(source.get_drop_chance(card.id) * 100.0),
		}))
	var monster: EnemyDefinition = ContentDB.get_card_monster(card.id)
	if monster != null:
		notes.append(tr(&"CARD_MONSTER_SOURCE").format({
			"name": tr(monster.name_key), "count": ContentDB.bestiary.get_marks(false)[BestiaryRules.Tier.CARD - 1],
		}))
	if not card.required_tags.is_empty():
		notes.append(tr(TAG_KEYS.get(card.required_tags[0], &"")))
	_requirement.visible = not notes.is_empty()
	_requirement.text = "\n".join(notes)
	for old: Node in _levels.get_children():
		_levels.remove_child(old)
		old.queue_free()
	var last: int = card.max_level if card.max_level > 0 else UNLIMITED_PREVIEW
	last = maxi(last, current + 1) if card.max_level == 0 else last
	for level: int in range(1, last + 1):
		var row: HBoxContainer = _create_row(card, level)
		row.modulate.a = 1.0 if current == 0 or level <= current else 0.5
		_levels.add_child(row)
	if card.max_level == 0:
		var note: Label = Label.new()
		note.text = &"CARD_UNLIMITED"
		note.add_theme_font_size_override(&"font_size", 22)
		note.add_theme_color_override(&"font_color", CardTile.GOLD)
		_levels.add_child(note)
	_scroll.scroll_vertical = 0


func _create_row(card: CardDefinition, level: int) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	row.mouse_filter = MOUSE_FILTER_PASS
	var number: Label = Label.new()
	number.text = str(level)
	number.theme_type_variation = &"DisplayLabel"
	number.add_theme_font_size_override(&"font_size", 28)
	number.add_theme_color_override(&"font_color", CardTile.GOLD)
	number.custom_minimum_size.x = 18.0
	number.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(number)
	var lines: PackedStringArray = PackedStringArray()
	for line: String in card.describe_level(level):
		lines.append(line.replace("\n", "  "))
	var text: Label = Label.new()
	text.text = "\n".join(lines)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_font_size_override(&"font_size", 22)
	row.add_child(text)
	return row
