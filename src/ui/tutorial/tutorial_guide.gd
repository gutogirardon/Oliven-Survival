class_name TutorialGuide
extends Control
## Guia dos primeiros passos. A cena informa o que aconteceu com notify(); o guia
## cuida do texto, do destaque e de avançar. Pular está sempre à vista.

signal step_changed(step: TutorialStep)
signal finished

const DEFINITION: TutorialDefinition = preload("res://data/tutorial/steps.tres")
const ACCENT: Color = Color(1.0, 0.84, 0.35)
const POINTER_MARGIN: Vector2 = Vector2(70, 130)
const BOX_WIDTH: float = 660.0
const COMPACT_WIDTH: float = 500.0

var step: TutorialStep

var _character: CharacterData
var _where: TutorialStep.Where
var _root: Node
## Lugar do mundo a indicar no passo atual, ou Vector2.INF.
var _get_target: Callable
var _index: int = -1
var _progress: int = 0
var _age: float = 0.0

@onready var _shade: ColorRect = %TutorialShade
@onready var _box: PanelContainer = %TutorialBox
@onready var _title: Label = %TutorialTitle
@onready var _text: Label = %TutorialText
@onready var _count: Label = %TutorialCount
@onready var _next: Button = %TutorialNext
@onready var _skip: Button = %TutorialSkip


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_next.pressed.connect(advance)
	_skip.pressed.connect(skip)


## get_target recebe o passo e devolve o ponto do mundo a indicar.
func setup(character: CharacterData, where: TutorialStep.Where, root: Node, get_target: Callable) -> void:
	_character = character
	_where = where
	_root = root
	_get_target = get_target
	resume()


## Continua do passo gravado. Passos da outra cena que ficaram para trás são pulados.
func resume() -> void:
	if _character == null or _character.tutorial_step < 0:
		_stop()
		return
	var steps: Array[TutorialStep] = DEFINITION.steps
	for index: int in range(_character.tutorial_step, steps.size()):
		if steps[index].where == _where:
			_show(index)
			return
		if _where == TutorialStep.Where.VILLAGE:
			break
	_complete()


## O jogador só pode avançar ou pular.
func is_blocking() -> bool:
	return visible and step != null and step.goal == TutorialStep.Goal.NEXT


func advance() -> void:
	if step == null:
		return
	Audio.play(&"page")
	var next: int = _index + 1
	if next >= DEFINITION.steps.size():
		_complete()
		return
	App.progress.set_tutorial_step(_character, next)
	if DEFINITION.steps[next].where == _where:
		_show(next)
	else:
		_stop()


func skip() -> void:
	Audio.play(&"ui_back")
	_complete()


## Algo que pode concluir o passo. place só importa para OPEN_PLACE.
func notify(goal: TutorialStep.Goal, amount: int = 1, place: int = -1) -> void:
	if step == null or step.goal != goal or (goal == TutorialStep.Goal.OPEN_PLACE and place != step.place):
		return
	_progress += amount
	_show_count()
	if _progress >= step.count:
		advance()


func _show(index: int) -> void:
	_index = index
	step = DEFINITION.steps[index]
	_progress = 0
	_age = 0.0
	show()
	_title.text = step.title_key
	var is_touch: bool = DisplayServer.is_touchscreen_available()
	_text.text = step.touch_text_key if is_touch and not step.touch_text_key.is_empty() else step.text_key
	_next.visible = step.goal == TutorialStep.Goal.NEXT
	_next.text = &"TUTORIAL_FINISH" if index == DEFINITION.steps.size() - 1 else &"TUTORIAL_NEXT"
	_shade.visible = is_blocking()
	mouse_filter = Control.MOUSE_FILTER_STOP if is_blocking() else Control.MOUSE_FILTER_IGNORE
	_show_count()
	if is_blocking():
		_next.grab_focus()
	step_changed.emit(step)
	if step.goal == TutorialStep.Goal.ACCEPT_QUEST and not _character.quests.is_empty():
		advance.call_deferred()


func _show_count() -> void:
	_count.text = "%d/%d" % [_index + 1, DEFINITION.steps.size()]
	if step.count > 1 and step.goal != TutorialStep.Goal.MOVE:
		_count.text = "%d/%d   %s" % [_index + 1, DEFINITION.steps.size(), tr(&"TUTORIAL_PROGRESS").format({
			"count": mini(_progress, step.count), "total": step.count,
		})]


func _complete() -> void:
	if _character != null and _character.tutorial_step >= 0:
		App.progress.set_tutorial_step(_character, CharacterData.TUTORIAL_DONE)
	_stop()
	finished.emit()


func _stop() -> void:
	step = null
	hide()


func _input(event: InputEvent) -> void:
	# E também avança, já que é a tecla de interagir.
	if is_blocking() and event.is_action_pressed(&"interact") and not event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		advance()


func _process(delta: float) -> void:
	if step == null:
		return
	_age += delta
	_place_box()
	(_shade.material as ShaderMaterial).set_shader_parameter(&"view", size)
	var hole: Rect2 = _get_hole()
	(_shade.material as ShaderMaterial).set_shader_parameter(
		&"hole", Vector4(hole.position.x, hole.position.y, hole.size.x, hole.size.y)
	)
	queue_redraw()


## Embaixo quando explica; em cima quando o jogador anda; no canto sobre outra tela.
func _place_box() -> void:
	var has_panel: bool = _find_control() != null and not is_blocking()
	var width: float = minf(COMPACT_WIDTH if has_panel else BOX_WIDTH, size.x - 40.0)
	_box.custom_minimum_size.x = width
	_box.size = Vector2(width, 0.0)
	if has_panel:
		_box.position = Vector2(26.0, size.y - _box.size.y - 22.0)
	elif is_blocking():
		_box.position = Vector2((size.x - width) / 2.0, size.y - _box.size.y - 30.0)
	else:
		_box.position = Vector2((size.x - width) / 2.0, 104.0)


func _find_control() -> Control:
	for path: NodePath in step.controls:
		var control: Control = _root.get_node_or_null(path) as Control
		if control != null and control.is_visible_in_tree():
			return control
	return null


func _get_hole() -> Rect2:
	var control: Control = _find_control()
	if control != null:
		return control.get_global_rect().grow(12.0)
	var target: Vector2 = _get_target.call(step)
	if target == Vector2.INF:
		return Rect2()
	var center: Vector2 = _root.get_viewport().get_canvas_transform() * target
	return Rect2(center - Vector2(200, 270), Vector2(400, 350))


func _draw() -> void:
	if step == null:
		return
	var pulse: float = 0.5 + 0.5 * sin(_age * 5.0)
	var control: Control = _find_control()
	if control != null:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.draw_center = false
		style.border_color = Color(ACCENT, 0.6 + 0.4 * pulse)
		style.set_border_width_all(4)
		style.set_corner_radius_all(18)
		draw_style_box(style, control.get_global_rect().grow(8.0 + 5.0 * pulse))
		return
	var target: Vector2 = _get_target.call(step)
	if target == Vector2.INF or is_blocking():
		return
	var point: Vector2 = _root.get_viewport().get_canvas_transform() * target
	var area: Rect2 = Rect2(POINTER_MARGIN, size - POINTER_MARGIN * 2.0)
	if area.has_point(point):
		# Seta pulando sobre o alvo.
		_draw_arrow(point + Vector2(0, -96.0 - 14.0 * pulse), Vector2.DOWN)
	else:
		var place: Vector2 = point.clamp(area.position, area.end)
		_draw_arrow(place, place.direction_to(point))


func _draw_arrow(tip: Vector2, direction: Vector2) -> void:
	var side: Vector2 = direction.orthogonal()
	for layer: Array in [[7.0, Color(0.08, 0.1, 0.11)], [0.0, ACCENT]]:
		var grow: float = layer[0]
		draw_colored_polygon(PackedVector2Array([
			tip + direction * (26.0 + grow * 1.5), tip - direction * grow + side * (26.0 + grow * 1.5),
			tip - direction * grow - side * (26.0 + grow * 1.5),
		]), layer[1])
		draw_line(tip - direction * (30.0 + grow), tip + direction * 2.0, layer[1], 16.0 + grow * 2.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and step != null:
		_show_count()
