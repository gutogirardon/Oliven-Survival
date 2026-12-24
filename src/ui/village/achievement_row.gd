class_name AchievementRow
extends PanelContainer

var achievement: AchievementDefinition

@onready var _medal: TextureRect = %Medal
@onready var _name: Label = %AchievementName
@onready var _description: Label = %AchievementText
@onready var _bar: ProgressBar = %AchievementBar
@onready var _value: Label = %AchievementValue
@onready var _reward: Label = %Reward


func setup(p_achievement: AchievementDefinition) -> void:
	achievement = p_achievement
	_name.text = achievement.name_key
	_description.text = achievement.description_key
	_reward.text = "+%d" % achievement.reward_coins


func show_progress(character: CharacterData) -> void:
	var is_unlocked: bool = character.achievements.has(achievement.id)
	var current: int = mini(character.get_metric(achievement.metric), achievement.target)
	_medal.modulate = Color.WHITE if is_unlocked else Color(0.32, 0.36, 0.4)
	_bar.visible = not is_unlocked
	_bar.max_value = achievement.target
	_bar.value = current
	if is_unlocked:
		_value.text = tr(&"MONUMENT_DONE")
	else:
		_value.text = "%s / %s" % [
			MonumentPanel.format_number(current), MonumentPanel.format_number(achievement.target),
		]
	_value.add_theme_color_override(&"font_color", CardTile.GOLD if is_unlocked else Color(0.74, 0.79, 0.76))
