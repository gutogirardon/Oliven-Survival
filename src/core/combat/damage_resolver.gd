class_name DamageResolver
## dano = base * bônus do tipo * crítico * (1 - resistência)

enum DamageType { PHYSICAL, MAGIC }


## critical_roll é um número de 0 a 1 sorteado por quem chama, o que mantém a função pura.
static func resolve(
	base_damage: float,
	type: DamageType,
	attacker: StatBlock,
	resistance: float,
	max_resistance: float,
	critical_roll: float
) -> DamageResult:
	var bonus_stat: StatBlock.Stat = StatBlock.Stat.PHYSICAL_DAMAGE
	if type == DamageType.MAGIC:
		bonus_stat = StatBlock.Stat.MAGIC_DAMAGE
	var amount: float = base_damage * attacker.get_value(bonus_stat)
	var is_critical: bool = critical_roll < attacker.get_value(StatBlock.Stat.CRIT_CHANCE)
	if is_critical:
		amount *= attacker.get_value(StatBlock.Stat.CRIT_DAMAGE)
	amount *= 1.0 - minf(resistance, max_resistance)
	var result: DamageResult = DamageResult.new(maxf(0.0, amount), is_critical)
	result.type = type
	return result
