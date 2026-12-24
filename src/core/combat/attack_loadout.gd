class_name AttackLoadout
extends RefCounted
## Armas e habilidades da partida, com as alterações agrupadas por origem.

const MIN_INTERVAL: float = 0.05
## Dano de equipamento que dobra o dano base.
const POWER_SCALE: float = 50.0

var attacks: Array[WeaponDefinition] = []

var _stats: StatBlock
var _max_cooldown_reduction: float
var _modifiers: Dictionary[StringName, Array] = {}
var _cache: Dictionary[StringName, AttackStats] = {}


func _init(stats: StatBlock, max_cooldown_reduction: float) -> void:
	_stats = stats
	_max_cooldown_reduction = max_cooldown_reduction
	_stats.changed.connect(_invalidate)


## Falso se já tinha.
func add(attack: WeaponDefinition) -> bool:
	if attacks.has(attack):
		return false
	attacks.append(attack)
	_cache.clear()
	return true


## Substitui as alterações da origem: aplicar de novo não acumula.
func set_source(source: StringName, modifiers: Array[AttackModifier]) -> void:
	_modifiers[source] = modifiers.duplicate()
	_cache.clear()


func get_tags() -> Array[StringName]:
	var tags: Array[StringName] = []
	for attack: WeaponDefinition in attacks:
		for tag: StringName in attack.tags:
			if not tags.has(tag):
				tags.append(tag)
	return tags


func get_stats(attack: WeaponDefinition) -> AttackStats:
	if not _cache.has(attack.id):
		_cache[attack.id] = _calculate(attack)
	return _cache[attack.id]


func _invalidate() -> void:
	_cache.clear()


func _calculate(attack: WeaponDefinition) -> AttackStats:
	var result: AttackStats = AttackStats.new(attack)
	result.damage *= 1.0 + _stats.get_value(StatBlock.Stat.POWER) / POWER_SCALE
	var area: float = 1.0
	for source: StringName in _modifiers:
		for modifier: AttackModifier in _modifiers[source]:
			if not modifier.affects(attack):
				continue
			match modifier.param:
				AttackModifier.Param.DAMAGE:
					result.damage *= modifier.value
				AttackModifier.Param.INTERVAL:
					result.interval *= modifier.value
				AttackModifier.Param.AREA:
					area *= modifier.value
				AttackModifier.Param.COUNT:
					result.count += int(modifier.value)
				AttackModifier.Param.PIERCE:
					result.pierce += int(modifier.value)
				AttackModifier.Param.EXPLOSION_RADIUS:
					result.explosion_radius += modifier.value
	result.radius *= area
	result.explosion_radius *= area
	result.reach *= _stats.get_value(StatBlock.Stat.ATTACK_RANGE)
	if attack.attack_kind == WeaponDefinition.AttackKind.MELEE_ARC:
		result.reach *= area
	# Armas usam velocidade de ataque; habilidades, redução de recarga.
	if attack.is_skill:
		var reduction: float = minf(_stats.get_value(StatBlock.Stat.COOLDOWN_REDUCTION), _max_cooldown_reduction)
		result.interval *= 1.0 - reduction
	else:
		result.interval /= maxf(0.01, _stats.get_value(StatBlock.Stat.ATTACK_SPEED))
	result.interval = maxf(MIN_INTERVAL, result.interval)
	return result
