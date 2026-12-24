class_name StatEffect
extends CardEffect
## Altera um atributo do personagem.

const NAME_KEYS: Dictionary[StatBlock.Stat, StringName] = {
	StatBlock.Stat.MAX_HEALTH: &"STAT_MAX_HEALTH",
	StatBlock.Stat.HEALTH_REGEN: &"STAT_HEALTH_REGEN",
	StatBlock.Stat.MOVE_SPEED: &"STAT_MOVE_SPEED",
	StatBlock.Stat.ATTACK_SPEED: &"STAT_ATTACK_SPEED",
	StatBlock.Stat.PHYSICAL_DAMAGE: &"STAT_PHYSICAL_DAMAGE",
	StatBlock.Stat.MAGIC_DAMAGE: &"STAT_MAGIC_DAMAGE",
	StatBlock.Stat.CRIT_CHANCE: &"STAT_CRIT_CHANCE",
	StatBlock.Stat.CRIT_DAMAGE: &"STAT_CRIT_DAMAGE",
	StatBlock.Stat.ATTACK_RANGE: &"STAT_ATTACK_RANGE",
	StatBlock.Stat.LIFE_STEAL: &"STAT_LIFE_STEAL",
	StatBlock.Stat.COOLDOWN_REDUCTION: &"STAT_COOLDOWN_REDUCTION",
	StatBlock.Stat.DAMAGE_REDUCTION: &"STAT_DAMAGE_REDUCTION",
	StatBlock.Stat.POWER: &"STAT_POWER",
	StatBlock.Stat.ARMOR: &"STAT_ARMOR",
	StatBlock.Stat.EXPERIENCE_GAIN: &"STAT_EXPERIENCE_GAIN",
	StatBlock.Stat.LOOT_LUCK: &"STAT_LOOT_LUCK",
	StatBlock.Stat.COIN_GAIN: &"STAT_COIN_GAIN",
	StatBlock.Stat.THORNS: &"STAT_THORNS",
}
## Atributos somados que são frações: 0,05 aparece como 5%.
const FRACTIONS: Array[StatBlock.Stat] = [
	StatBlock.Stat.CRIT_CHANCE, StatBlock.Stat.CRIT_DAMAGE,
	StatBlock.Stat.LIFE_STEAL, StatBlock.Stat.COOLDOWN_REDUCTION, StatBlock.Stat.DAMAGE_REDUCTION,
	StatBlock.Stat.EXPERIENCE_GAIN, StatBlock.Stat.LOOT_LUCK, StatBlock.Stat.COIN_GAIN,
	StatBlock.Stat.THORNS,
]

@export var stat: StatBlock.Stat = StatBlock.Stat.MAX_HEALTH
@export var operation: StatModifier.Operation = StatModifier.Operation.PERCENT
@export var curve: LevelCurve


func apply(level: int, output: CardOutput) -> void:
	output.stats.append(StatModifier.new(stat, operation, curve.at(level)))


func describe(level: int) -> PackedStringArray:
	var before: String = _format(curve.at(level - 1)) if level > from_level else ""
	return PackedStringArray([
		"%s\n%s" % [TranslationServer.translate(NAME_KEYS[stat]), format_change(before, _format(curve.at(level)))],
	])


func _format(value: float) -> String:
	return format_value(stat, operation, value)


static func format_value(stat: StatBlock.Stat, operation: StatModifier.Operation, value: float) -> String:
	if operation == StatModifier.Operation.FLAT and stat not in FRACTIONS:
		return "+%s" % format_number(value)
	return "+%s%%" % format_number(value * 100.0)
