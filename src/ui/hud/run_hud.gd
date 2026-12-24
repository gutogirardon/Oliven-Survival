class_name RunHud
extends HBoxContainer

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _health_label: Label = %HealthLabel
@onready var _wave_label: Label = %WaveLabel
@onready var _level_label: Label = %LevelLabel
@onready var _experience: ProgressBar = %Experience
@onready var _kills_label: Label = %KillsLabel
@onready var _objective_box: Control = %ObjectiveBox
@onready var _objective_icon: TextureRect = %ObjectiveIcon
@onready var _objective_name: Label = %ObjectiveName
@onready var _objective_text: Label = %ObjectiveText

var _run: RunController
var _plan: WavePlan
var _total: int = 0


func _ready() -> void:
	_health_bar.add_theme_stylebox_override(&"background", _create_box(Color(0.08, 0.1, 0.11, 0.85)))
	_health_bar.add_theme_stylebox_override(&"fill", _create_box(Color(0.78, 0.27, 0.27)))
	_experience.add_theme_stylebox_override(&"background", _create_box(Color(0.05, 0.08, 0.1, 0.8), 0))
	_experience.add_theme_stylebox_override(&"fill", _create_box(Color(0.36, 0.68, 0.94), 0))
	_objective_box.hide()


func setup(run: RunController) -> void:
	_run = run
	run.experience.changed.connect(_show_experience)
	run.waves.wave_started.connect(_show_wave)
	run.waves.wave_finished.connect(func(_plan: WavePlan, _success: bool) -> void: _objective_box.hide())
	run.player.health.health_changed.connect(_show_health)
	run.player.barrier_changed.connect(_show_barrier)
	run.state.kills_changed.connect(_show_kills)
	_show_health(run.player.health.current, run.player.health.maximum)
	_refresh_texts()


func _process(_delta: float) -> void:
	if _run != null and _run.waves.objective != null:
		var text: String = _run.waves.objective.get_progress()
		if text != _objective_text.text:
			_objective_text.text = text


func _show_health(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	# Arredonda para cima: vivo nunca aparece como 0.
	_health_label.text = "%d / %d" % [ceili(current), roundi(maximum)]


## Com barreira, a barra de vida fica azulada: o próximo golpe não conta.
func _show_barrier(is_up: bool) -> void:
	_health_bar.modulate = Color(0.75, 1.0, 1.5) if is_up else Color.WHITE


func _show_kills(count: int) -> void:
	_kills_label.text = tr(&"HUD_KILLS").format({"count": count})


func _show_wave_number() -> void:
	_wave_label.text = tr(&"HUD_NEXT_WAVE") if _plan == null else tr(&"HUD_WAVE").format({"number": _plan.number, "total": _total})


func _refresh_texts() -> void:
	_show_wave_number()
	_show_kills(_run.state.kills)
	_show_experience(_run.experience.level, _run.experience.current, _run.experience.get_required())


func _show_wave(plan: WavePlan, total: int) -> void:
	_plan = plan
	_total = total
	_show_wave_number()
	_objective_icon.texture = plan.objective.icon
	_objective_name.text = plan.objective.name_key
	_objective_name.add_theme_color_override(&"font_color", plan.objective.color)
	_objective_text.text = ""
	_objective_box.show()


func _show_experience(level: int, current: int, required: int) -> void:
	_level_label.text = tr(&"HUD_LEVEL").format({"level": level})
	_experience.max_value = required
	_experience.value = current


func _create_box(color: Color, radius: int = 6) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _run != null:
		_refresh_texts()
