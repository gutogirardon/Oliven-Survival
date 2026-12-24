class_name StatBlock
extends RefCounted
## Atributos de uma entidade: valores base mais modificadores agrupados por origem.
##
## valor = (base + soma dos FLAT) * (1 + soma dos PERCENT) * produto dos MULTIPLIER

signal changed

enum Stat {
	MAX_HEALTH,
	HEALTH_REGEN,
	MOVE_SPEED,
	ATTACK_SPEED,
	PHYSICAL_DAMAGE,
	MAGIC_DAMAGE,
	CRIT_CHANCE,
	CRIT_DAMAGE,
	ATTACK_RANGE,
	LIFE_STEAL,
	COOLDOWN_REDUCTION,
	DAMAGE_REDUCTION,
	## Dano dos equipamentos: 50 dobra o dano de armas e habilidades.
	POWER,
	ARMOR,
	EXPERIENCE_GAIN,
	LOOT_LUCK,
	COIN_GAIN,
	## Fração do dano por contato devolvida ao monstro.
	THORNS,
}

var _base: Dictionary[Stat, float] = {}
var _modifiers: Dictionary[StringName, Array] = {}
var _cache: Dictionary[Stat, float] = {}


func set_base(stat: Stat, value: float) -> void:
	_base[stat] = value
	_invalidate()


func get_value(stat: Stat) -> float:
	if not _cache.has(stat):
		_cache[stat] = _calculate(stat)
	return _cache[stat]


## Substitui todos os modificadores da origem. Aplicar de novo não acumula.
func set_source(source: StringName, modifiers: Array[StatModifier]) -> void:
	_modifiers[source] = modifiers.duplicate()
	_invalidate()


func remove_source(source: StringName) -> void:
	if _modifiers.erase(source):
		_invalidate()


func _calculate(stat: Stat) -> float:
	var flat: float = 0.0
	var percent: float = 0.0
	var multiplier: float = 1.0
	for source: StringName in _modifiers:
		for modifier: StatModifier in _modifiers[source]:
			if modifier.stat != stat:
				continue
			match modifier.operation:
				StatModifier.Operation.FLAT:
					flat += modifier.value
				StatModifier.Operation.PERCENT:
					percent += modifier.value
				StatModifier.Operation.MULTIPLIER:
					multiplier *= modifier.value
	return maxf(0.0, (_base.get(stat, 0.0) + flat) * (1.0 + percent) * multiplier)


func _invalidate() -> void:
	_cache.clear()
	changed.emit()
