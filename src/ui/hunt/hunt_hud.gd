class_name HuntHud
extends Control
## O que só a caça mostra: lugar, inventário, quests, world boss e fenda.

signal interact_requested

const MAX_QUESTS: int = 3

var _run: HuntController
var _shown: HuntObject

@onready var _place: Label = %WaveLabel
@onready var _kills: Label = %KillsLabel
@onready var _bag: Label = %BagLabel
@onready var _charge: Label = %ChargeLabel
@onready var _quests: Label = %QuestTracker
@onready var _timer: Label = %RiftTimer
@onready var _prompt: Button = %HuntPrompt


func setup(run: HuntController) -> void:
	_run = run
	_prompt.hide()
	_prompt.pressed.connect(interact_requested.emit)
	_timer.visible = run.rift != null
	run.director.charge_changed.connect(func(_charge_now: int) -> void: _show_charge())
	run.state.kills_changed.connect(func(_count: int) -> void: _show_kills())
	run.loot.collected.connect(func(_drop: LootManager.Drop) -> void:
		_show_bag()
		refresh_quests()
	)
	run.enemies.enemy_killed.connect(func(_enemy: Enemy) -> void: refresh_quests.call_deferred())
	refresh()


func refresh() -> void:
	_place.text = tr(&"HUNT_HUD_PLACE").format({
		"name": tr(_run.rift.name_key if _run.rift != null else _run.area.name_key),
		"floor": _run.hunt.floor_number, "level": _run.config.dungeon_level,
	})
	_show_kills()
	_show_bag()
	_show_charge()
	refresh_quests()


func _process(_delta: float) -> void:
	if _run == null:
		return
	if _run.rift != null:
		_timer.text = "%d:%02d" % [floori(maxf(0.0, _run.rift_left) / 60.0), int(maxf(0.0, _run.rift_left)) % 60]
	var object: HuntObject = null if _run.state.is_over else _run.get_nearest_object()
	if object == _shown and is_instance_valid(object) == _prompt.visible:
		return
	_shown = object
	_prompt.visible = object != null
	if object == null:
		return
	var level: int = _run.config.dungeon_level
	if object.kind == HuntObject.Kind.STAIRS_DOWN:
		level = _run.area.get_level(_run.hunt.floor_number + 1)
	_prompt.text = tr(HuntObject.PROMPT_KEYS[object.kind]).format({
		"level": level, "rift": "" if _run.get_rift_offer() == null else tr(_run.get_rift_offer().name_key),
	})
	if not DisplayServer.is_touchscreen_available():
		_prompt.text += "  (E)"


## Abates da sessão inteira, e não só do trecho ainda não gravado.
func _show_kills() -> void:
	_kills.text = tr(&"HUD_KILLS").format({"count": _run.hunt.total.kills + _run.state.kills})


func _show_bag() -> void:
	if App.character == null:
		return
	var used: int = App.character.inventory.size() + _run.state.found_items.size()
	var size: int = App.character.inventory_size
	_bag.text = tr(&"HUNT_BAG_FULL") if used >= size else tr(&"HUNT_BAG").format({"used": used, "size": size})
	_bag.add_theme_color_override(&"font_color", Color(1.0, 0.6, 0.45) if used >= size else Color(0.92, 0.94, 0.9))


func _show_charge() -> void:
	_charge.visible = _run.area.world_boss != null and _run.rift == null
	if _charge.visible:
		_charge.text = tr(&"HUNT_BOSS_CHARGE").format({
			"name": tr(_run.area.world_boss.name_key), "count": _run.director.charge, "total": _run.area.boss_kills,
		})


func refresh_quests() -> void:
	var lines: PackedStringArray = PackedStringArray()
	for quest: QuestDefinition in _run.config.active_quests:
		if lines.size() >= MAX_QUESTS:
			break
		if not quest.area_id.is_empty() and quest.area_id != _run.area.id:
			continue
		var progress: int = _run.get_quest_progress(quest)
		lines.append(tr(&"QUEST_TRACK_DONE" if progress >= quest.count else &"QUEST_TRACK").format({
			"name": tr(quest.name_key), "count": progress, "total": quest.count,
		}))
	_quests.text = "\n".join(lines)
	_quests.visible = not lines.is_empty()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _run != null:
		# Depois do HUD comum, que escreve nos mesmos rótulos.
		refresh.call_deferred()
		# Refaz o botão do objeto próximo no quadro seguinte.
		_shown = null
