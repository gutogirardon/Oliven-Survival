class_name MonumentPanel
extends VillagePanel
## Monumento: estatísticas e conquistas do personagem.

const ROW_SCENE: PackedScene = preload("res://src/ui/village/achievement_row.tscn")
## Rótulo e medida, na ordem em que aparecem.
const STATS: Array[Array] = [
	[&"MONUMENT_RUNS", &"runs"],
	[&"MONUMENT_VICTORIES", &"victories"],
	[&"MONUMENT_BEST_WAVE", &"best_wave"],
	[&"MONUMENT_LEVEL", &"level"],
	[&"MONUMENT_BEST_DUNGEON", &"best_dungeon"],
	[&"MONUMENT_KILLS", &"kills"],
	[&"MONUMENT_BEST_KILLS", &"best_kills"],
	[&"MONUMENT_DAMAGE", &"damage"],
	[&"MONUMENT_TIME", &"seconds"],
	[&"MONUMENT_COINS", &"coins_earned"],
	[&"MONUMENT_CARDS", &"cards_owned"],
	[&"MONUMENT_ITEMS", &"items_found"],
	[&"MONUMENT_LEGENDARIES", &"legendary_found"],
	[&"MONUMENT_BEST_UPGRADE", &"best_upgrade"],
	[&"MONUMENT_ELITES", &"kills_elite"],
	[&"MONUMENT_HUNTS", &"hunts"],
	[&"MONUMENT_HUNT_TIME", &"hunt_seconds"],
	[&"MONUMENT_QUESTS", &"quests_done"],
	[&"MONUMENT_RIFTS", &"rifts"],
]

var _rows: Array[AchievementRow] = []

@onready var _owner_name: Label = %OwnerName
@onready var _stats: GridContainer = %Stats
@onready var _list: VBoxContainer = %AchievementList
@onready var _count: Label = %AchievementCount


func _ready() -> void:
	super()
	for achievement: AchievementDefinition in ContentDB.get_all_achievements():
		var row: AchievementRow = ROW_SCENE.instantiate() as AchievementRow
		_list.add_child(row)
		row.setup(achievement)
		_rows.append(row)


func _on_opened() -> void:
	_owner_name.text = character.name
	for old: Node in _stats.get_children():
		_stats.remove_child(old)
		old.queue_free()
	for entry: Array in STATS:
		var value: int = character.get_metric(entry[1])
		_add_stat(tr(entry[0]), format_time(value) if entry[1] in [&"seconds", &"hunt_seconds"] else format_number(value))
	for boss: BossDefinition in ContentDB.get_all_bosses():
		_add_stat(
			tr(&"MONUMENT_KILLS_OF").format({"enemy": tr(boss.name_key)}),
			format_number(character.get_metric(StringName("kills_%s" % boss.id)))
		)
	var unlocked: int = 0
	for row: AchievementRow in _rows:
		row.show_progress(character)
		if character.achievements.has(row.achievement.id):
			unlocked += 1
	_count.text = tr(&"MONUMENT_COUNT").format({"count": unlocked, "total": _rows.size()})


static func format_number(value: int) -> String:
	var digits: String = str(value)
	var separator: String = "." if GameLanguage.uses_decimal_comma() else ","
	for position: int in range(digits.length() - 3, 0, -3):
		digits = digits.insert(position, separator)
	return digits


static func format_time(seconds: int) -> String:
	var minutes: int = floori(seconds / 60.0)
	if minutes < 60:
		return "%d min" % minutes
	return "%d h %02d min" % [floori(minutes / 60.0), minutes % 60]


func _add_stat(label_text: String, value: String) -> void:
	var label: Label = Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override(&"font_color", Color(0.74, 0.79, 0.76))
	_stats.add_child(label)
	var number: Label = Label.new()
	number.text = value
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats.add_child(number)
