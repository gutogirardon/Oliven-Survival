class_name WeaponMount
extends Node2D
## Dispara armas e habilidades, cada uma no próprio intervalo e sem comando do jogador.

signal attacked(weapon: WeaponDefinition, direction: Vector2, reach: float)

## Folga para o projétil alcançar um alvo que se afasta.
const PROJECTILE_REACH_MARGIN: float = 1.25
const FAN_ANGLE: float = 0.21
const METEOR_DELAY: float = 0.6
## Explosões por abate são espalhadas nos ticks: uma cadeia não trava o jogo.
const MAX_BURSTS_PER_TICK: int = 3
const MAX_PENDING_BURSTS: int = 40

var loadout: AttackLoadout

var _cooldowns: Dictionary[StringName, float] = {}
var _enemies: EnemyManager
var _projectiles: ProjectileManager
var _zones: ZoneManager
var _effects: CombatEffects
var _hazards: HazardManager
var _bursts: PackedVector2Array = PackedVector2Array()


func setup(run: RunController, p_loadout: AttackLoadout) -> void:
	loadout = p_loadout
	_enemies = run.enemies
	_projectiles = run.projectiles
	_zones = run.zones
	_effects = run.effects
	_hazards = run.hazards
	_enemies.enemy_killed.connect(_on_enemy_killed)


func _physics_process(delta: float) -> void:
	_update_bursts()
	for weapon: WeaponDefinition in loadout.attacks:
		if weapon.attack_kind == WeaponDefinition.AttackKind.ON_KILL:
			continue
		# Subtrai sem zerar: o excedente entra no próximo intervalo e a cadência fica exata.
		var left: float = _cooldowns.get(weapon.id, 0.0) - delta
		if left <= 0.0:
			var attack: AttackStats = loadout.get_stats(weapon)
			if _try_attack(attack):
				left = maxf(left, -delta) + attack.interval
		_cooldowns[weapon.id] = left


func _try_attack(attack: AttackStats) -> bool:
	var origin: Vector2 = global_position
	var definition: WeaponDefinition = attack.definition
	var reach: float = attack.reach
	if definition.attack_kind == WeaponDefinition.AttackKind.NOVA:
		reach = attack.radius
	var target: Enemy = _enemies.get_nearest(origin, reach)
	if target == null:
		return false
	var direction: Vector2 = origin.direction_to(target.get_center())
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	match definition.attack_kind:
		WeaponDefinition.AttackKind.MELEE_ARC:
			for enemy: Enemy in _enemies.get_in_arc(origin, direction, reach, definition.arc_degrees):
				_enemies.damage(enemy, attack, origin.direction_to(enemy.get_center()))
			add_child(MeleeSwing.new(direction, reach, definition.arc_degrees, definition.color))
		WeaponDefinition.AttackKind.PROJECTILE:
			_fire(attack, origin, direction, reach)
		WeaponDefinition.AttackKind.NOVA:
			for enemy: Enemy in _enemies.get_in_radius(origin, reach):
				_enemies.damage(enemy, attack, origin.direction_to(enemy.get_center()))
			_effects.show_ring(origin, reach, definition.color)
		WeaponDefinition.AttackKind.ZONE:
			_zones.add(attack, target.position)
		WeaponDefinition.AttackKind.METEOR:
			var targets: Array[Enemy] = _enemies.get_in_radius(origin, reach)
			targets.shuffle()
			for index: int in attack.count:
				var place: Vector2 = targets[index % targets.size()].position
				if index >= targets.size():
					place += Vector2.from_angle(randf() * TAU) * randf() * attack.radius
				_hazards.add_attack(attack, place, METEOR_DELAY + index * 0.12)
	attacked.emit(definition, direction, reach)
	return true


## Cada projétil busca um alvo diferente; os que sobram abrem em leque.
func _fire(attack: AttackStats, origin: Vector2, direction: Vector2, reach: float) -> void:
	var targets: Array[Enemy] = _enemies.get_nearest_many(origin, reach, attack.count)
	for index: int in attack.count:
		var aim: Vector2 = direction
		if index < targets.size():
			aim = origin.direction_to(targets[index].get_center())
		else:
			var extra: int = index - targets.size() + 1
			aim = direction.rotated(FAN_ANGLE * ceilf(extra / 2.0) * (1.0 if extra % 2 == 1 else -1.0))
		_projectiles.fire_attack(attack, origin, aim if aim != Vector2.ZERO else direction, reach * PROJECTILE_REACH_MARGIN)


func _on_enemy_killed(enemy: Enemy) -> void:
	if not _get_burst_weapons().is_empty() and _bursts.size() < MAX_PENDING_BURSTS:
		_bursts.append(enemy.get_center())


func _update_bursts() -> void:
	if _bursts.is_empty():
		return
	var burst_weapons: Array[WeaponDefinition] = _get_burst_weapons()
	for _index: int in mini(MAX_BURSTS_PER_TICK, _bursts.size()):
		var point: Vector2 = _bursts[0]
		_bursts.remove_at(0)
		for weapon: WeaponDefinition in burst_weapons:
			var attack: AttackStats = loadout.get_stats(weapon)
			_effects.show_explosion(point, attack.radius, weapon.color)
			for enemy: Enemy in _enemies.get_in_radius(point, attack.radius):
				_enemies.damage(enemy, attack, point.direction_to(enemy.get_center()))


func _get_burst_weapons() -> Array[WeaponDefinition]:
	return loadout.attacks.filter(func(weapon: WeaponDefinition) -> bool:
		return weapon.attack_kind == WeaponDefinition.AttackKind.ON_KILL
	)
