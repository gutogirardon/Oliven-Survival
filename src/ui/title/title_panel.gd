class_name TitlePanel
extends Control
## Base das interfaces da tela inicial: login, personagens e criação.

var _fade: Tween


## Onde o foco começa, para teclado e gamepad.
func get_first_focus() -> Control:
	return null


## Quem sai deixa de receber toques imediatamente, antes de sumir.
func set_present(present: bool, duration: float) -> void:
	if _fade != null:
		_fade.kill()
	process_mode = Node.PROCESS_MODE_INHERIT if present else Node.PROCESS_MODE_DISABLED
	mouse_behavior_recursive = MOUSE_BEHAVIOR_INHERITED if present else MOUSE_BEHAVIOR_DISABLED
	focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED if present else FOCUS_BEHAVIOR_DISABLED
	if duration <= 0.0:
		visible = present
		modulate.a = 1.0
	elif present:
		show()
		modulate.a = 0.0
		# O tween é da árvore: este painel pode estar com o processamento desligado.
		_fade = get_tree().create_tween()
		_fade.tween_property(self, ^"modulate:a", 1.0, duration * 0.35).set_delay(duration * 0.6)
	elif visible:
		_fade = get_tree().create_tween()
		_fade.tween_property(self, ^"modulate:a", 0.0, minf(0.25, duration * 0.3))
		_fade.tween_callback(hide)
	if present and get_first_focus() != null:
		get_first_focus().grab_focus()


func _exit_tree() -> void:
	if _fade != null:
		_fade.kill()
