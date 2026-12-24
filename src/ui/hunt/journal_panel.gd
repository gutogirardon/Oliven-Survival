class_name JournalPanel
extends VillagePanel
## Diário: quests em andamento e o bestiário.

const TIER_KEYS: Array[StringName] = [
	&"BESTIARY_INFO", &"BESTIARY_LOOT", &"BESTIARY_CARD", &"BESTIARY_BONUS", &"BESTIARY_TITLE",
]
const REACHED: Color = Color(0.62, 0.85, 0.52)
const PENDING: Color = Color(0.62, 0.67, 0.66)

var chosen: EnemyDefinition

var _tiles: Dictionary[EnemyDefinition, Button] = {}

@onready var _quests_tab: Button = %QuestsTab
@onready var _bestiary_tab: Button = %BestiaryTab
@onready var _quest_page: Control = %QuestPage
@onready var _bestiary_page: Control = %BestiaryPage
@onready var _list: VBoxContainer = %QuestList
@onready var _empty: Label = %QuestEmpty
@onready var _grid: HFlowContainer = %MonsterGrid
@onready var _portrait: TextureRect = %MonsterPortrait
@onready var _name: Label = %MonsterName
@onready var _kind: Label = %MonsterKind
@onready var _bar: ProgressBar = %MonsterBar
@onready var _details: VBoxContainer = %MonsterDetails
@onready var _title_button: Button = %UseTitle


func _ready() -> void:
	super()
	var group: ButtonGroup = ButtonGroup.new()
	_quests_tab.button_group = group
	_bestiary_tab.button_group = group
	_quests_tab.pressed.connect(show_page.bind(false))
	_bestiary_tab.pressed.connect(show_page.bind(true))
	_title_button.pressed.connect(_toggle_title)
	for monster: EnemyDefinition in ContentDB.get_bestiary():
		var tile: Button = Button.new()
		tile.custom_minimum_size = Vector2(104, 112)
		tile.theme_type_variation = &"FilterButton"
		tile.icon = get_icon(monster)
		tile.expand_icon = true
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		tile.add_theme_font_size_override(&"font_size", 17)
		tile.toggle_mode = true
		tile.pressed.connect(choose.bind(monster))
		_grid.add_child(tile)
		_tiles[monster] = tile


## O primeiro quadro da animação, ou o retrato do boss.
static func get_icon(monster: EnemyDefinition) -> Texture2D:
	if monster is BossDefinition:
		return (monster as BossDefinition).portrait
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = monster.texture
	var size: float = monster.texture.get_height() / 2.0
	atlas.region = Rect2(0, 0, size, size)
	return atlas


func show_page(is_bestiary: bool) -> void:
	_quests_tab.set_pressed_no_signal(not is_bestiary)
	_bestiary_tab.set_pressed_no_signal(is_bestiary)
	_quest_page.visible = not is_bestiary
	_bestiary_page.visible = is_bestiary


func _on_opened() -> void:
	show_page(App.quests.get_active(character).is_empty())
	if chosen == null:
		chosen = ContentDB.get_bestiary()[0]
	_on_changed()


func _on_changed() -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var active: Array[QuestDefinition] = App.quests.get_active(character)
	_empty.visible = active.is_empty()
	for quest: QuestDefinition in active:
		var row: QuestRow = QuestRow.new()
		_list.add_child(row)
		row.setup(quest, character, false)
		row.abandoned.connect(func(target: QuestDefinition) -> void: await App.quests.abandon(character, target))
	for monster: EnemyDefinition in _tiles:
		var count: int = _get_kills(monster)
		_tiles[monster].text = MonumentPanel.format_number(count) if count > 0 else "?"
		_tiles[monster].self_modulate = Color.WHITE
		_tiles[monster].add_theme_color_override(&"icon_normal_color", Color.WHITE if count > 0 else Color(0.05, 0.06, 0.07))
		_tiles[monster].add_theme_color_override(&"icon_pressed_color", Color.WHITE if count > 0 else Color(0.05, 0.06, 0.07))
		_tiles[monster].add_theme_color_override(&"icon_hover_color", Color.WHITE if count > 0 else Color(0.05, 0.06, 0.07))
	choose(chosen)


func choose(monster: EnemyDefinition) -> void:
	chosen = monster
	for other: EnemyDefinition in _tiles:
		_tiles[other].set_pressed_no_signal(other == monster)
	var is_boss: bool = monster is BossDefinition
	var count: int = _get_kills(monster)
	var tier: int = App.progress.get_bestiary_tier(character, monster)
	_portrait.texture = get_icon(monster)
	_portrait.modulate = Color.WHITE if count > 0 else Color(0.05, 0.06, 0.07)
	_name.text = tr(monster.name_key) if count > 0 else tr(&"BESTIARY_UNKNOWN")
	var marks: PackedInt32Array = ContentDB.bestiary.get_marks(is_boss)
	var next: int = marks[mini(tier, marks.size() - 1)]
	_kind.text = tr(&"BESTIARY_KILLS").format({
		"kind": tr(monster.category_key), "count": MonumentPanel.format_number(count), "next": MonumentPanel.format_number(next),
	})
	_bar.max_value = next
	_bar.value = mini(count, next)
	for old: Node in _details.get_children():
		_details.remove_child(old)
		old.queue_free()
	for index: int in marks.size():
		_add_line("%s  %s" % [
			MonumentPanel.format_number(marks[index]), tr(TIER_KEYS[index]).format({
				"bonus": roundi(100.0 * (ContentDB.bestiary.damage_bonus if index == 3 else ContentDB.bestiary.title_damage_bonus)),
			}),
		], REACHED if tier > index else PENDING)
	if tier >= BestiaryRules.Tier.INFO:
		_add_info(monster)
	if tier >= BestiaryRules.Tier.LOOT:
		_add_loot(monster)
	_title_button.visible = tier >= BestiaryRules.Tier.TITLE
	_title_button.text = &"BESTIARY_DROP_TITLE" if character.title == monster.id else &"BESTIARY_USE_TITLE"


func _add_info(monster: EnemyDefinition) -> void:
	_add_line("", PENDING)
	_add_line(tr(&"BESTIARY_STATS").format({
		"health": roundi(monster.max_health), "damage": roundi(maxf(monster.contact_damage, monster.shot_damage)),
		"speed": roundi(monster.move_speed), "xp": monster.experience,
	}), Color(0.9, 0.92, 0.88))
	for entry: Array in [[monster.physical_resistance, &"BESTIARY_PHYSICAL"], [monster.magic_resistance, &"BESTIARY_MAGIC"]]:
		if entry[0] > 0.0:
			_add_line(tr(entry[1]).format({"value": roundi(entry[0] * 100.0)}), Color(0.9, 0.92, 0.88))
	var places: PackedStringArray = PackedStringArray()
	for area: HuntAreaDefinition in ContentDB.get_habitats(monster):
		places.append(tr(area.name_key))
	if not places.is_empty():
		_add_line(tr(&"BESTIARY_PLACES").format({"list": ", ".join(places)}), Color(0.9, 0.92, 0.88))


func _add_loot(monster: EnemyDefinition) -> void:
	for area: HuntAreaDefinition in ContentDB.get_habitats(monster):
		if monster is BossDefinition and area.boss_item != null:
			_add_line(tr(&"BESTIARY_UNIQUE").format({
				"name": tr(area.boss_item.name_key), "chance": roundi(area.boss_item_chance * 100.0),
			}), Color(1.0, 0.72, 0.42))
		elif monster is not BossDefinition:
			var rules: LootRules = ContentDB.loot_rules
			_add_line(tr(&"BESTIARY_DROPS").format({
				"area": tr(area.name_key),
				"item": _percent(rules.item_chance[0] * area.loot.items),
				"card": _percent(rules.card_chance[0] * area.loot.cards),
				"material": _percent(rules.material_chance[0] * area.loot.materials),
				"coins": _percent(area.loot.coin_chance),
			}), Color(1.0, 0.84, 0.5))


func _percent(value: float) -> String:
	return CardEffect.format_number(minf(1.0, value) * 100.0)


func _add_line(text: String, color: Color) -> void:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", 20)
	label.add_theme_color_override(&"font_color", color)
	_details.add_child(label)


func _get_kills(monster: EnemyDefinition) -> int:
	return character.get_metric(StringName("kills_%s" % monster.id))


func _toggle_title() -> void:
	await App.progress.set_title(character, &"" if character.title == chosen.id else chosen.id)
