class_name QuestRow
extends PanelContainer
## Uma quest: o que fazer, quanto falta, o que rende e o botão da vez.

signal accepted(quest: QuestDefinition)
signal claimed(quest: QuestDefinition)
signal abandoned(quest: QuestDefinition)

const DONE_COLOR: Color = Color(0.62, 0.85, 0.52)
const STORY_COLOR: Color = Color(1.0, 0.84, 0.35)


## can_answer é falso no diário: lá só se acompanha.
func setup(quest: QuestDefinition, character: CharacterData, can_answer: bool) -> void:
	var status: QuestService.Status = QuestService.get_status(character, quest)
	theme_type_variation = &"NoticePanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 20)
	add_child(row)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override(&"separation", 2)
	row.add_child(texts)
	var title: Label = _add_label(texts, tr(quest.name_key), 28, STORY_COLOR if quest.is_story else Color(0.96, 0.93, 0.86))
	title.theme_type_variation = &"DisplayLabel"
	_add_label(texts, tr(quest.description_key), 21, Color(0.8, 0.84, 0.81))
	_add_label(texts, describe_goal(quest, character), 21, DONE_COLOR if status == QuestService.Status.READY else Color(0.62, 0.86, 1.0))
	_add_label(texts, describe_reward(quest), 20, Color(0.95, 0.8, 0.5))
	var buttons: VBoxContainer = VBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(buttons)
	if can_answer and status == QuestService.Status.AVAILABLE:
		_add_button(buttons, &"QUEST_ACCEPT", true).pressed.connect(accepted.emit.bind(quest))
	elif can_answer and status == QuestService.Status.READY:
		_add_button(buttons, &"QUEST_CLAIM", true).pressed.connect(claimed.emit.bind(quest))
	elif not can_answer:
		_add_button(buttons, &"QUEST_ABANDON", false).pressed.connect(abandoned.emit.bind(quest))


static func describe_goal(quest: QuestDefinition, character: CharacterData) -> String:
	var place: String = TranslationServer.translate(&"QUEST_ANYWHERE")
	var area: HuntAreaDefinition = ContentDB.get_hunt(quest.area_id)
	if area != null:
		place = TranslationServer.translate(area.name_key)
		if quest.floor_number > 1:
			place = TranslationServer.translate(&"QUEST_PLACE_FLOOR").format({"area": place, "floor": quest.floor_number})
	return "%s  (%d/%d)" % [place, character.quests.get(quest.id, 0), quest.count]


static func describe_reward(quest: QuestDefinition) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if quest.reward_experience > 0:
		parts.append(TranslationServer.translate(&"QUEST_XP").format({"count": quest.reward_experience}))
	for id: StringName in quest.reward_materials:
		parts.append("%d %s" % [quest.reward_materials[id], String(TranslationServer.translate(ItemText.MATERIAL_KEYS[id])).to_lower()])
	if quest.reward_item != null:
		parts.append(TranslationServer.translate(&"QUEST_REWARD_ITEM").format({
			"slot": TranslationServer.translate(ItemDefinition.SLOT_KEYS[quest.reward_item.slot]),
		}))
	if quest.reward_card != null:
		parts.append(TranslationServer.translate(&"LOOT_CARD").format({"name": TranslationServer.translate(quest.reward_card.name_key)}))
	return TranslationServer.translate(&"QUEST_REWARD").format({"list": ", ".join(parts)})


func _add_label(parent: Node, text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)
	return label


func _add_button(parent: Node, key: StringName, is_primary: bool) -> Button:
	var button: Button = Button.new()
	button.text = key
	button.theme_type_variation = &"PrimaryButton" if is_primary else &"FilterButton"
	button.add_theme_font_size_override(&"font_size", 24 if is_primary else 19)
	button.custom_minimum_size = Vector2(170, 60) if is_primary else Vector2(140, 48)
	parent.add_child(button)
	return button
