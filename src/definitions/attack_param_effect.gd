class_name AttackParamEffect
extends CardEffect
## Altera armas e habilidades: uma específica ou todas as que têm uma etiqueta.

const NAME_KEYS: Dictionary[AttackModifier.Param, StringName] = {
	AttackModifier.Param.DAMAGE: &"PARAM_DAMAGE",
	AttackModifier.Param.INTERVAL: &"PARAM_INTERVAL",
	AttackModifier.Param.AREA: &"PARAM_AREA",
	AttackModifier.Param.COUNT: &"PARAM_COUNT",
	AttackModifier.Param.PIERCE: &"PARAM_PIERCE",
	AttackModifier.Param.EXPLOSION_RADIUS: &"PARAM_EXPLOSION",
}

@export var param: AttackModifier.Param = AttackModifier.Param.DAMAGE
## Vazio: vale para todos os ataques com target_tag.
@export var target_id: StringName = &""
@export var target_tag: StringName = &""
## Multiplicador para dano, intervalo e área (1 = igual); soma para os demais.
@export var curve: LevelCurve


func apply(level: int, output: CardOutput) -> void:
	output.attack_modifiers.append(AttackModifier.new(param, target_id, target_tag, curve.at(level)))


func describe(level: int) -> PackedStringArray:
	var neutral: float = 1.0 if AttackModifier.is_multiplier(param) else 0.0
	var before: float = curve.at(level - 1) if level > from_level else neutral
	var after: float = curve.at(level)
	if is_equal_approx(before, after):
		return PackedStringArray()
	var label: String = TranslationServer.translate(NAME_KEYS[param])
	if param == AttackModifier.Param.EXPLOSION_RADIUS and before <= 0.0:
		return PackedStringArray([TranslationServer.translate(&"PARAM_EXPLOSION_NEW")])
	var before_text: String = "" if is_equal_approx(before, neutral) else _format(before)
	return PackedStringArray(["%s\n%s" % [label, format_change(before_text, _format(after))]])


func _format(value: float) -> String:
	if AttackModifier.is_multiplier(param):
		var percent: float = (value - 1.0) * 100.0
		return "%s%s%%" % ["+" if percent > 0.0 else "−", format_number(absf(percent))]
	return "+%s" % format_number(value)
