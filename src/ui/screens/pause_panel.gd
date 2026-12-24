class_name PausePanel
extends Control
## Pausa da partida, com volume e idioma. Continua processando enquanto o jogo está parado.

signal leave_requested
signal tutorial_requested

## Texto do botão de sair.
@export var leave_key: StringName = &"PAUSE_LEAVE"
## Só na vila: oferece rever o tutorial.
@export var offers_tutorial: bool = false

@onready var _resume: Button = %Resume


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_resume.pressed.connect(close)
	(%Leave as Button).text = leave_key
	(%Replay as Button).visible = offers_tutorial
	(%Replay as Button).pressed.connect(func() -> void:
		close()
		tutorial_requested.emit()
	)
	(%Leave as Button).pressed.connect(func() -> void:
		get_tree().paused = false
		hide()
		leave_requested.emit()
	)
	SceneRouter.back_requested.connect(func() -> void:
		if visible:
			close()
	, CONNECT_DEFERRED)


func _exit_tree() -> void:
	get_tree().paused = false


func open() -> void:
	if visible:
		return
	get_tree().paused = true
	show()
	_resume.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
