class_name RosterPanel
extends TitlePanel
## Personagens da conta: jogar, criar em uma vaga livre ou excluir.

signal play_requested
signal create_requested
signal delete_confirmed
signal exit_requested
signal sound_requested

var _is_empty: bool = true

@onready var _name: Label = %CharacterName
@onready var _class: Label = %CharacterClass
@onready var _action: Button = %RosterAction
@onready var _delete: Button = %DeleteCharacter
@onready var _dialog: Control = %DeleteDialog
@onready var _question: Label = %DeleteQuestion
@onready var _cancel: Button = %CancelDelete


func _ready() -> void:
	_action.pressed.connect(func() -> void:
		(create_requested if _is_empty else play_requested).emit()
	)
	(%RosterExit as Button).pressed.connect(exit_requested.emit)
	(%RosterSound as Button).pressed.connect(sound_requested.emit)
	_delete.pressed.connect(_open_dialog)
	_cancel.pressed.connect(close_dialog)
	(%ConfirmDelete as Button).pressed.connect(func() -> void:
		close_dialog()
		delete_confirmed.emit()
	)


func get_first_focus() -> Control:
	return _action


func is_dialog_open() -> bool:
	return _dialog.visible


func close_dialog() -> void:
	_dialog.hide()
	_action.grab_focus()


## character é null em uma vaga livre.
func show_slot(character: CharacterData) -> void:
	_is_empty = character == null
	_delete.visible = not _is_empty
	if _is_empty:
		_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
		_name.text = &"ROSTER_EMPTY_TITLE"
		_name.remove_theme_color_override(&"font_color")
		_class.text = &"ROSTER_EMPTY_HINT"
		_action.text = &"ROSTER_CREATE"
		return
	var definition: ClassDefinition = ContentDB.get_class_definition(character.class_id)
	# Nome escrito pelo jogador nunca é tratado como chave de tradução.
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name.text = character.name
	_name.add_theme_color_override(&"font_color", definition.color.lightened(0.25))
	_class.text = "%s, %s" % [tr(definition.name_key), tr(definition.starting_weapon.name_key)]
	_action.text = &"SELECT_PLAY"
	_question.text = tr(&"DELETE_QUESTION").format({"name": character.name})


func _open_dialog() -> void:
	_dialog.show()
	_cancel.grab_focus()
