class_name HuntPanel
extends VillagePanel
## Portão das áreas de caça: para onde ir e em que andar começar.

signal departed(area_id: StringName, floor_number: int)
signal quests_requested

static var _last: StringName = &""

var chosen: HuntAreaDefinition
var floor_number: int = 1

var _rows: Dictionary[HuntAreaDefinition, Button] = {}

@onready var _list: VBoxContainer = %AreaList
@onready var _name: Label = %AreaName
@onready var _level: Label = %AreaLevel
@onready var _text: Label = %AreaText
@onready var _monsters: HBoxContainer = %AreaMonsters
@onready var _boss: Label = %AreaBoss
@onready var _boss_icon: TextureRect = %AreaBossIcon
@onready var _floor: Label = %FloorText
@onready var _lower: Button = %FloorUp
@onready var _deeper: Button = %FloorDown
@onready var _go: Button = %GoHunt
@onready var _quests: Button = %OpenQuests


func _ready() -> void:
	super()
	for area: HuntAreaDefinition in ContentDB.get_all_hunts():
		var row: Button = Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode = true
		row.theme_type_variation = &"FilterButton"
		row.custom_minimum_size.y = 62.0
		row.add_theme_font_size_override(&"font_size", 22)
		row.pressed.connect(select.bind(area))
		_list.add_child(row)
		_rows[area] = row
	_lower.pressed.connect(func() -> void: set_floor(floor_number - 1))
	_deeper.pressed.connect(func() -> void: set_floor(floor_number + 1))
	_go.pressed.connect(func() -> void: departed.emit(chosen.id, floor_number))
	_quests.pressed.connect(quests_requested.emit)


func get_first_focus() -> Control:
	return _go if not _go.disabled else super()


func _on_opened() -> void:
	var area: HuntAreaDefinition = ContentDB.get_hunt(_last)
	if area == null:
		# A última área em que o personagem já dá conta.
		for candidate: HuntAreaDefinition in ContentDB.get_all_hunts():
			if area == null or (candidate.get_level(1) <= character.level and App.is_hunt_open(candidate)):
				area = candidate
	select(area)


func _on_changed() -> void:
	select(chosen)


func select(area: HuntAreaDefinition) -> void:
	chosen = area
	_last = area.id
	for other: HuntAreaDefinition in _rows:
		var row: Button = _rows[other]
		row.set_pressed_no_signal(other == area)
		row.text = tr(&"HUNT_ROW").format({
			"name": tr(other.name_key), "low": other.floor_levels[0], "high": other.floor_levels[-1],
		})
		row.modulate.a = 1.0 if App.is_hunt_open(other) else 0.5
	_name.text = area.name_key
	_text.text = "%s\n%s" % [tr(area.description_key), tr(&"HUNT_SPECIALTY").format({"text": tr(area.specialty_key)})]
	for old: Node in _monsters.get_children():
		_monsters.remove_child(old)
		old.queue_free()
	for monster: EnemyDefinition in area.monsters:
		var icon: TextureRect = TextureRect.new()
		icon.texture = JournalPanel.get_icon(monster)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(92, 92)
		icon.tooltip_text = tr(monster.name_key)
		_monsters.add_child(icon)
	_boss.visible = area.world_boss != null
	_boss_icon.visible = area.world_boss != null
	if area.world_boss != null:
		_boss_icon.texture = area.world_boss.portrait
		_boss.text = tr(&"HUNT_BOSS_CHARGE").format({
			"name": tr(area.world_boss.name_key), "count": character.get_metric(area.get_boss_charge_stat()), "total": area.boss_kills,
		})
	set_floor(floor_number)


## Só os andares já alcançados a pé podem ser escolhidos.
func set_floor(value: int) -> void:
	var deepest: int = clampi(character.get_metric(chosen.get_depth_stat()), 1, chosen.floor_levels.size())
	floor_number = clampi(value, 1, deepest)
	var level: int = chosen.get_level(floor_number)
	_floor.text = tr(&"HUNT_FLOOR_CHOICE").format({"floor": floor_number, "total": chosen.floor_levels.size()})
	_lower.disabled = floor_number <= 1
	_deeper.disabled = floor_number >= deepest
	var gap: int = level - character.level
	_level.text = tr(&"HUNT_MONSTER_LEVEL").format({"level": level, "own": character.level})
	_level.add_theme_color_override(
		&"font_color", Color(0.62, 0.85, 0.52) if gap <= 2 else Color(1.0, 0.84, 0.35) if gap <= 8 else Color(0.98, 0.45, 0.4)
	)
	var is_open: bool = App.is_hunt_open(chosen)
	_go.disabled = not is_open or not App.is_active_deck_ready()
	if not is_open:
		_level.text = tr(&"HUNT_CLOSED").format({"quest": tr(ContentDB.get_quest(chosen.required_quest).name_key)})
