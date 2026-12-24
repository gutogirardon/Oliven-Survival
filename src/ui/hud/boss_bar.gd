class_name BossBar
extends VBoxContainer
## Nome, vida e fases do boss. A faixa clara mostra o dano recente.

const GHOST_SPEED: float = 0.35

@onready var _name: Label = %BossName
@onready var _bar: ProgressBar = %BossHealth
@onready var _ghost: ProgressBar = %BossGhost
@onready var _marks: Control = %PhaseMarks


func setup(boss: Boss) -> void:
	_name.text = boss.boss.name_key
	for bar: ProgressBar in [_bar, _ghost]:
		bar.max_value = 1.0
		bar.value = 1.0
	_bar.add_theme_stylebox_override(&"fill", _create_box(boss.boss.accent.darkened(0.12)))
	_bar.add_theme_stylebox_override(&"background", StyleBoxEmpty.new())
	_ghost.add_theme_stylebox_override(&"fill", _create_box(Color(0.98, 0.93, 0.82)))
	_ghost.add_theme_stylebox_override(&"background", _create_box(Color(0.05, 0.07, 0.08, 0.9)))
	for old: Node in _marks.get_children():
		old.queue_free()
	for phase: BossPhase in boss.boss.phases:
		if phase.from_health < 1.0:
			var mark: ColorRect = ColorRect.new()
			mark.color = Color(0.05, 0.07, 0.08)
			mark.set_anchors_preset(Control.PRESET_LEFT_WIDE)
			mark.anchor_left = phase.from_health
			mark.anchor_right = phase.from_health
			mark.offset_left = -2.0
			mark.offset_right = 2.0
			mark.mouse_filter = MOUSE_FILTER_IGNORE
			_marks.add_child(mark)
	boss.health.health_changed.connect(func(current: float, maximum: float) -> void:
		_bar.value = current / maximum
	)
	modulate.a = 0.0
	show()
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.5)


func close() -> void:
	create_tween().tween_property(self, ^"modulate:a", 0.0, 0.8)


func _process(delta: float) -> void:
	if visible and _ghost.value > _bar.value:
		_ghost.value = maxf(_bar.value, _ghost.value - GHOST_SPEED * delta)


func _create_box(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(5)
	return box
