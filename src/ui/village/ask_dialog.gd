class_name AskDialog
extends ColorRect
## Pergunta com confirmar e cancelar, e um campo de texto opcional.
## Uso: var reply: Variant = await dialog.ask(...). null é cancelar.

signal answered(reply: Variant)

@onready var _question: Label = %Question
@onready var _field: LineEdit = %AnswerField
@onready var _confirm: Button = %Confirm
@onready var _cancel: Button = %Cancel


func _ready() -> void:
	hide()
	_field.max_length = DeckRules.NAME_MAX_LENGTH
	_confirm.pressed.connect(_accept)
	_cancel.pressed.connect(cancel)
	_field.text_submitted.connect(func(_text: String) -> void: _accept())
	_field.text_changed.connect(func(_text: String) -> void: _update_confirm())


func ask(
	question: String, confirm_key: StringName, is_dangerous: bool = false, cancel_key: StringName = &"CREATE_CANCEL"
) -> Variant:
	_field.hide()
	_cancel.text = cancel_key
	_open(question, confirm_key, is_dangerous)
	(_cancel if is_dangerous else _confirm).grab_focus()
	return await answered


func ask_text(question: String, confirm_key: StringName, initial: String) -> Variant:
	_field.text = initial
	_field.show()
	_open(question, confirm_key, false)
	_field.grab_focus()
	_field.select_all()
	return await answered


func cancel() -> void:
	hide()
	answered.emit(null)


func _open(question: String, confirm_key: StringName, is_dangerous: bool) -> void:
	_question.text = question
	_confirm.text = confirm_key
	_confirm.theme_type_variation = &"DangerButton" if is_dangerous else &"PrimaryButton"
	show()
	_update_confirm()


func _accept() -> void:
	if _confirm.disabled:
		return
	hide()
	answered.emit(_field.text)


func _update_confirm() -> void:
	_confirm.disabled = _field.visible and DeckRules.normalize_name(_field.text).is_empty()
