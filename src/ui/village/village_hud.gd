class_name VillageHud
extends Control
## Nome, olivas, botão do lugar próximo e avisos de conquista.

signal interact_requested
signal menu_requested
signal character_requested
signal journal_requested

const NOTICE_TIME: float = 3.2

var _character: CharacterData
var _coins_shown: int = 0
var _point: InteractionPoint
var _notices: Array[AchievementDefinition] = []
var _is_showing: bool = false

@onready var _name: Label = %HeroName
@onready var _class: Label = %HeroClass
@onready var _coins: Label = %HudCoins
@onready var _prompt: Button = %Prompt
@onready var _notice: PanelContainer = %Notice
@onready var _notice_text: Label = %NoticeText


func setup(character: CharacterData) -> void:
	_character = character
	_name.text = character.name
	_show_class(character)
	_coins_shown = character.coins
	_coins.text = str(_coins_shown)
	_prompt.hide()
	_notice.hide()
	_prompt.pressed.connect(interact_requested.emit)
	(%VillageMenu as Button).pressed.connect(menu_requested.emit)
	(%CharacterButton as Button).pressed.connect(character_requested.emit)
	(%JournalButton as Button).pressed.connect(journal_requested.emit)
	App.progress.changed.connect(_on_progress_changed)
	App.progress.achievement_unlocked.connect(_on_achievement_unlocked)


func _show_class(character: CharacterData) -> void:
	_class.text = tr(&"HUD_CLASS_LEVEL").format({
		"class": tr(ContentDB.get_class_definition(character.class_id).name_key), "level": character.level,
	})
	for monster: EnemyDefinition in ContentDB.get_bestiary():
		if monster.id == character.title:
			_class.text += "\n" + tr(&"TITLE_SLAYER").format({"name": tr(monster.name_key)})


func show_prompt(point: InteractionPoint) -> void:
	if point == _point:
		return
	_point = point
	_prompt.visible = point != null
	_write_prompt()


func _write_prompt() -> void:
	if _point != null:
		_prompt.text = tr(_point.prompt_key)
		if not DisplayServer.is_touchscreen_available():
			_prompt.text += "  (E)"


func _on_progress_changed(character: CharacterData) -> void:
	_coins.text = str(character.coins)
	_show_class(character)


func _on_achievement_unlocked(achievement: AchievementDefinition) -> void:
	_notices.append(achievement)
	if not _is_showing:
		_show_notices()


func _show_notices() -> void:
	_is_showing = true
	while not _notices.is_empty():
		var achievement: AchievementDefinition = _notices.pop_front()
		_notice_text.text = tr(&"ACHIEVEMENT_NOTICE").format({
			"name": tr(achievement.name_key), "coins": achievement.reward_coins,
		})
		_notice.show()
		Audio.play(&"achievement")
		# O temporizador do nó termina junto com ele se a vila for fechada.
		var tween: Tween = create_tween()
		tween.tween_interval(NOTICE_TIME)
		await tween.finished
	_notice.hide()
	_is_showing = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _character != null:
		_show_class(_character)
		_write_prompt()
