class_name GrantAttackEffect
extends CardEffect
## Dá ao personagem uma arma ou habilidade.

@export var attack: WeaponDefinition


func apply(_level: int, output: CardOutput) -> void:
	output.attacks.append(attack)


func describe(level: int) -> PackedStringArray:
	if level != from_level:
		return PackedStringArray()
	return PackedStringArray([TranslationServer.translate(attack.description_key)])
