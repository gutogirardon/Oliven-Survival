class_name CharacterSheet
extends GridContainer
## Atributos finais do personagem, somando nível, equipamentos e cartas.

enum Format { NUMBER, PERCENT, BONUS }

const LINES: Array[Array] = [
	[StatBlock.Stat.MAX_HEALTH, Format.NUMBER], [StatBlock.Stat.ARMOR, Format.NUMBER],
	[StatBlock.Stat.POWER, Format.NUMBER], [StatBlock.Stat.PHYSICAL_DAMAGE, Format.BONUS],
	[StatBlock.Stat.MAGIC_DAMAGE, Format.BONUS], [StatBlock.Stat.ATTACK_SPEED, Format.BONUS],
	[StatBlock.Stat.CRIT_CHANCE, Format.PERCENT], [StatBlock.Stat.CRIT_DAMAGE, Format.PERCENT],
	[StatBlock.Stat.HEALTH_REGEN, Format.NUMBER], [StatBlock.Stat.LIFE_STEAL, Format.PERCENT],
	[StatBlock.Stat.MOVE_SPEED, Format.NUMBER], [StatBlock.Stat.ATTACK_RANGE, Format.BONUS],
	[StatBlock.Stat.COOLDOWN_REDUCTION, Format.PERCENT], [StatBlock.Stat.DAMAGE_REDUCTION, Format.PERCENT],
	[StatBlock.Stat.THORNS, Format.PERCENT], [StatBlock.Stat.EXPERIENCE_GAIN, Format.BONUS],
	[StatBlock.Stat.LOOT_LUCK, Format.BONUS], [StatBlock.Stat.COIN_GAIN, Format.BONUS],
]
const GAIN: Color = Color(0.6, 0.9, 0.52)
const LOSS: Color = Color(0.98, 0.55, 0.45)


## Com preview, mostra ao lado o quanto cada atributo mudaria.
func show_stats(current: StatBlock, preview: StatBlock = null) -> void:
	columns = 3
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for line: Array in LINES:
		var stat: StatBlock.Stat = line[0]
		var value: float = current.get_value(stat)
		_add(tr(StatEffect.NAME_KEYS[stat]), Color(0.74, 0.79, 0.76), HORIZONTAL_ALIGNMENT_LEFT, true)
		_add(format(value, line[1]), Color(0.96, 0.93, 0.86), HORIZONTAL_ALIGNMENT_RIGHT, false)
		var change: float = 0.0 if preview == null else preview.get_value(stat) - value
		var text: String = ""
		if absf(change) > 0.0005:
			text = ("+" if change > 0.0 else "−") + format(absf(change), Format.PERCENT if line[1] == Format.BONUS else line[1])
		_add(text, GAIN if change > 0.0 else LOSS, HORIZONTAL_ALIGNMENT_RIGHT, false)


static func format(value: float, kind: Format) -> String:
	match kind:
		Format.PERCENT:
			return "%s%%" % CardEffect.format_number(value * 100.0)
		Format.BONUS:
			return "+%s%%" % CardEffect.format_number((value - 1.0) * 100.0)
	return CardEffect.format_number(value)


func _add(text: String, color: Color, alignment: HorizontalAlignment, expands: bool) -> void:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", 19)
	if expands:
		label.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(label)
