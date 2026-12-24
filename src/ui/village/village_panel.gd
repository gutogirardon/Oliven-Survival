class_name VillagePanel
extends Control
## Base das telas abertas na vila.

signal closed

const APPEAR_TIME: float = 0.18

var character: CharacterData


func _ready() -> void:
	hide()
	(%ClosePanel as Button).pressed.connect(close)
	App.progress.changed.connect(_on_progress_changed)


func open() -> void:
	character = App.character
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, APPEAR_TIME)
	_on_opened()
	var focus: Control = get_first_focus()
	if focus != null:
		focus.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


## Botão voltar: fecha primeiro uma pergunta aberta, se houver.
func go_back() -> void:
	var dialog: AskDialog = get_node_or_null(^"%AskDialog") as AskDialog
	if dialog != null and dialog.visible:
		dialog.cancel()
		return
	Audio.play(&"ui_back")
	close()


func get_first_focus() -> Control:
	return %ClosePanel as Control


func _on_opened() -> void:
	pass


## O personagem mudou enquanto a tela está aberta.
func _on_changed() -> void:
	pass


func _on_progress_changed(_character: CharacterData) -> void:
	if visible:
		_on_changed()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()
