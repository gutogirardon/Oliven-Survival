class_name QuestPanel
extends VillagePanel
## Conversa com quem dá quests, na vila ou em um acampamento.

signal experience_gained(amount: int)
signal accepted

var giver: StringName = &"village"

@onready var _list: VBoxContainer = %QuestList
@onready var _empty: Label = %QuestEmpty
@onready var _note: Label = %QuestNote


func _ready() -> void:
	super()
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_giver(id: StringName) -> void:
	giver = id
	open()


func _on_opened() -> void:
	_note.text = ""
	_on_changed()


func _on_changed() -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var quests: Array[QuestDefinition] = App.quests.get_offered(character, giver)
	_empty.visible = quests.is_empty()
	for quest: QuestDefinition in quests:
		var row: QuestRow = QuestRow.new()
		_list.add_child(row)
		row.setup(quest, character, true)
		row.accepted.connect(_accept)
		row.claimed.connect(_claim)


func _accept(quest: QuestDefinition) -> void:
	if await App.quests.accept(character, quest) == OK:
		_note.text = &"QUEST_ACCEPTED"
		accepted.emit()
		Audio.play(&"quest_accept")


func _claim(quest: QuestDefinition) -> void:
	var error: Error = await App.quests.claim(character, quest)
	if error == OK:
		_note.text = tr(&"QUEST_CLAIMED").format({"name": tr(quest.name_key)})
		experience_gained.emit(quest.reward_experience)
		Audio.play(&"quest_done")
	elif error == ERR_CANT_CREATE:
		_note.text = &"FORGE_BAG_FULL"
