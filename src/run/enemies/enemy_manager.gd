class_name EnemyManager
extends Node2D
## Cria, move e recolhe todos os monstros em um único laço. As colisões usam uma
## grade própria, sem física do Godot: é o que permite muitos monstros no celular.

signal enemy_hit(enemy: Enemy, result: DamageResult)
signal enemy_killed(enemy: Enemy)
signal enemy_shot
## Um elite percebeu o personagem.
signal elite_woke(enemy: Enemy)

const ENEMY_SCENE: PackedScene = preload("res://src/run/enemies/enemy.tscn")
const SEPARATION_WEIGHT: float = 1.4
## Parte da horda que ataca o cristal.
const DECOY_SHARE: float = 0.7
const KNOCKBACK_DECAY: float = 8.0
## Vizinhos considerados na separação. Limita o custo em aglomerações.
## Distância, em alcances de percepção, para largar a perseguição.
const GIVE_UP: float = 2.6
const WANDER_RADIUS: float = 130.0
const MAX_NEIGHBORS: int = 8
const BOSS_SCENE: PackedScene = preload("res://src/run/boss/boss.tscn")
const HOSTILE_COLOR: Color = Color(1.0, 0.45, 0.25)

## Inclui os mortos no tick atual; use alive_count para contar.
var enemies: Array[Enemy] = []
var alive_count: int = 0
var boss: Boss
## Cristal da wave de proteção; null nas outras.
var decoy: Crystal
## Dano extra por monstro, do bestiário.
var slayer: Dictionary[StringName, float] = {}

var _player: Player
var _projectiles: ProjectileManager
var _area: Rect2
var _obstacles: ObstacleMap
var _grid: SpatialGrid
var _positions: PackedVector2Array = PackedVector2Array()
var _pool: Array[Enemy] = []
var _rng: RandomNumberGenerator
var _max_resistance: float
var _tick: int = 0


func setup(
	player: Player, projectiles: ProjectileManager, arena: Arena,
	rng: RandomNumberGenerator, max_resistance: float
) -> void:
	_player = player
	_projectiles = projectiles
	_area = arena.get_walkable_area()
	_obstacles = arena.get_obstacles()
	_grid = SpatialGrid.new(_area)
	_rng = rng
	_max_resistance = max_resistance


func spawn(definition: EnemyDefinition, spawn_position: Vector2, wave: WavePlan = null) -> Enemy:
	var enemy: Enemy = null
	if _pool.is_empty():
		enemy = ENEMY_SCENE.instantiate() as Enemy
		add_child(enemy)
	else:
		enemy = _pool.pop_back()
	enemy.position = spawn_position
	enemy.setup(definition, wave)
	enemy.reset_physics_interpolation()
	enemy.hunts_decoy = decoy != null and definition.behavior == EnemyDefinition.Behavior.CHASE and _rng.randf() < DECOY_SHARE
	enemies.append(enemy)
	alive_count += 1
	return enemy


func spawn_boss(definition: BossDefinition, spawn_position: Vector2, run: RunController, rng_seed: int, wave: WavePlan) -> Boss:
	boss = BOSS_SCENE.instantiate() as Boss
	add_child(boss)
	boss.position = spawn_position
	boss.appear(definition, run, rng_seed, wave)
	boss.reset_physics_interpolation()
	enemies.append(boss)
	alive_count += 1
	return boss


## Tira os monstros comuns de cena, sem contar como abates.
func dismiss_minions() -> Array[Enemy]:
	var dismissed: Array[Enemy] = []
	for enemy: Enemy in enemies:
		if enemy == boss or enemy.health.is_dead:
			continue
		enemy.health.is_dead = true
		enemy.hide()
		alive_count -= 1
		dismissed.append(enemy)
	return dismissed


## Recolhe todos, sem contar como abates.
func clear() -> void:
	for enemy: Enemy in enemies:
		enemy.hide()
		if enemy == boss:
			enemy.queue_free()
			boss = null
		else:
			_pool.append(enemy)
	enemies.clear()
	alive_count = 0
	_rebuild_grid()


## Monstro mais próximo cujo corpo está dentro do alcance, ou null.
func get_nearest(origin: Vector2, reach: float) -> Enemy:
	var nearest: Enemy = null
	var nearest_distance: float = reach
	for enemy: Enemy in enemies:
		if enemy.health.is_dead:
			continue
		var distance: float = origin.distance_to(enemy.get_center()) - enemy.radius
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest = enemy
	return nearest


func get_in_arc(origin: Vector2, direction: Vector2, reach: float, arc_degrees: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	var half_arc: float = deg_to_rad(arc_degrees) / 2.0
	for enemy: Enemy in enemies:
		if enemy.health.is_dead:
			continue
		var offset: Vector2 = enemy.get_center() - origin
		var distance: float = offset.length()
		var radius: float = enemy.radius
		if distance - radius > reach:
			continue
		# Encostado no jogador conta sempre; longe, soma-se a largura do corpo ao arco.
		if distance <= radius or absf(direction.angle_to(offset)) <= half_arc + asin(radius / distance):
			result.append(enemy)
	return result


## Primeiro monstro vivo tocado por um círculo, ou null. Usa a grade do tick atual.
func get_touching(point: Vector2, radius: float, ignored: Array[Enemy] = []) -> Enemy:
	var column: int = _grid.get_column(point.x)
	var row: int = _grid.get_row(point.y)
	# O centro do corpo fica acima dos pés, que são a posição usada na grade.
	for y: int in range(maxi(0, row - 1), mini(_grid.rows, row + 3)):
		for x: int in range(maxi(0, column - 1), mini(_grid.columns, column + 2)):
			var index: int = _grid.heads[y * _grid.columns + x]
			while index != SpatialGrid.NONE:
				var enemy: Enemy = enemies[index]
				index = _grid.next[index]
				if enemy.health.is_dead or (not ignored.is_empty() and ignored.has(enemy)):
					continue
				var reach: float = radius + enemy.radius
				if point.distance_squared_to(enemy.get_center()) <= reach * reach:
					return enemy
	# O boss é maior que as células vizinhas consultadas acima.
	if boss != null and not boss.health.is_dead and not ignored.has(boss):
		var boss_reach: float = radius + boss.radius
		if point.distance_squared_to(boss.get_center()) <= boss_reach * boss_reach:
			return boss
	return null


func get_in_radius(point: Vector2, radius: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for enemy: Enemy in enemies:
		var reach: float = radius + enemy.radius
		if not enemy.health.is_dead and point.distance_squared_to(enemy.get_center()) <= reach * reach:
			result.append(enemy)
	return result


## Até count monstros dentro do alcance, do mais próximo ao mais distante.
func get_nearest_many(origin: Vector2, reach: float, count: int) -> Array[Enemy]:
	var result: Array[Enemy] = []
	if count == 1:
		var nearest: Enemy = get_nearest(origin, reach)
		if nearest != null:
			result.append(nearest)
		return result
	result = get_in_radius(origin, reach)
	result.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return origin.distance_squared_to(a.get_center()) < origin.distance_squared_to(b.get_center())
	)
	return result.slice(0, count)


func damage(enemy: Enemy, attack: AttackStats, direction: Vector2) -> void:
	if enemy.health.is_dead:
		return
	var definition: EnemyDefinition = enemy.definition
	var weapon: WeaponDefinition = attack.definition
	var result: DamageResult = DamageResolver.resolve(
		attack.damage, weapon.damage_type, _player.stats,
		definition.get_resistance(weapon.damage_type), _max_resistance, _rng.randf()
	)
	result.amount *= 1.0 + slayer.get(definition.id, 0.0)
	if enemy != boss:
		_apply_control(enemy, weapon)
	enemy.knockback += direction * weapon.knockback * (1.0 - definition.knockback_resistance)
	_apply(enemy, result)


## Dano sem arma, como o dos espinhos: não usa atributos nem crítico.
func damage_flat(enemy: Enemy, amount: float) -> void:
	if not enemy.health.is_dead:
		_apply(enemy, DamageResult.new(amount, false))


func _apply(enemy: Enemy, result: DamageResult) -> void:
	if enemy == boss:
		result.amount = boss.limit_damage(result.amount)
		if result.amount <= 0.0:
			return
	result.dealt = minf(result.amount, enemy.health.current)
	enemy.is_awake = true
	enemy.flash()
	enemy.health.take_damage(result.amount)
	enemy_hit.emit(enemy, result)
	if enemy.health.is_dead:
		# Sai da lista só no próximo tick, para não invalidar os índices da grade.
		alive_count -= 1
		if enemy != boss:
			enemy.hide()
		enemy_killed.emit(enemy)


func _physics_process(delta: float) -> void:
	_tick += 1
	_recycle_dead()
	_rebuild_grid()
	for index: int in enemies.size():
		var enemy: Enemy = enemies[index]
		if enemy == boss:
			_update_contact(enemy, _player.position.distance_to(enemy.position), delta)
			boss.tick(delta)
			continue
		# A separação custa caro e muda pouco: metade dos monstros por tick.
		if (index + _tick) % 2 == 0:
			enemy.separation = _get_separation(index)
		_update_enemy(enemy, delta)


func _recycle_dead() -> void:
	for index: int in range(enemies.size() - 1, -1, -1):
		if enemies[index].health.is_dead:
			if enemies[index] == boss:
				# Fica em cena até a animação de derrota acabar.
				boss.tick(get_physics_process_delta_time())
				if boss.visible:
					continue
				boss.queue_free()
				boss = null
			else:
				_pool.append(enemies[index])
			enemies[index] = enemies[-1]
			enemies.pop_back()


## Move um corpo grande, contornando obstáculos.
func move_large(enemy: Enemy, direction: Vector2, speed: float, radius: float, delta: float) -> void:
	var nearby: Array[RoundedBox] = _obstacles.get_nearby(enemy.position)
	var heading: Vector2 = direction
	if not nearby.is_empty():
		heading = _steer_around(nearby, enemy.position, direction, radius)
	var next: Vector2 = enemy.position + heading * speed * delta
	for obstacle: RoundedBox in nearby:
		next += obstacle.get_push(next, radius)
	enemy.position = next.clamp(_area.position + Vector2.ONE * radius, _area.end - Vector2.ONE * radius)


## Encosta em obstáculo ou sai da área de piso?
func is_blocked(point: Vector2, radius: float) -> bool:
	return not _area.grow(-radius).has_point(point) or _obstacles.is_blocked(point, radius)


## Bosses são imunes a atordoamento e lentidão.
func _apply_control(enemy: Enemy, weapon: WeaponDefinition) -> void:
	if weapon.stun_time > 0.0:
		enemy.stun_left = maxf(enemy.stun_left, weapon.stun_time)
		enemy.windup_left = 0.0
	if weapon.slow > 0.0:
		enemy.slow = maxf(enemy.slow if enemy.slow_left > 0.0 else 0.0, weapon.slow)
		enemy.slow_left = weapon.slow_time


func _rebuild_grid() -> void:
	_positions.resize(enemies.size())
	for index: int in enemies.size():
		_positions[index] = enemies[index].position
	_grid.rebuild(_positions)


func _update_enemy(enemy: Enemy, delta: float) -> void:
	var definition: EnemyDefinition = enemy.definition
	var radius: float = enemy.radius
	var hunts_decoy: bool = enemy.hunts_decoy and decoy != null and not decoy.health.is_dead
	var target: Vector2 = decoy.position if hunts_decoy else _player.position
	var to_player: Vector2 = target - enemy.position
	var distance: float = to_player.length()
	var player_alive: bool = not _player.health.is_dead
	var heading: Vector2 = Vector2.ZERO
	enemy.slow_left = maxf(0.0, enemy.slow_left - delta)
	if enemy.stun_left > 0.0:
		enemy.stun_left -= delta
	elif player_alive and _is_asleep(enemy, distance):
		heading = _wander(enemy, delta)
	elif player_alive:
		heading = _get_heading(enemy, to_player, distance)
		if definition.behavior == EnemyDefinition.Behavior.KEEP_DISTANCE:
			_update_shot(enemy, distance, delta)
		if hunts_decoy:
			_update_decoy_contact(enemy, distance, delta)
		else:
			_update_contact(enemy, distance, delta)
	var nearby: Array[RoundedBox] = _obstacles.get_nearby(enemy.position)
	if heading != Vector2.ZERO and not nearby.is_empty():
		heading = _steer_around(nearby, enemy.position, heading, radius)
	var desired: Vector2 = (heading + enemy.separation * SEPARATION_WEIGHT).limit_length(1.0)
	var speed: float = enemy.move_speed * (1.0 - enemy.slow if enemy.slow_left > 0.0 else 1.0)
	var next: Vector2 = enemy.position + (desired * speed + enemy.knockback) * delta
	enemy.knockback = enemy.knockback.lerp(Vector2.ZERO, minf(1.0, KNOCKBACK_DECAY * delta))
	for obstacle: RoundedBox in nearby:
		next += obstacle.get_push(next, radius)
	enemy.position = next.clamp(_area.position + Vector2.ONE * radius, _area.end - Vector2.ONE * radius)
	enemy.animate(to_player.x, delta)


## Desiste da perseguição quando o personagem se afasta bastante.
func _is_asleep(enemy: Enemy, distance: float) -> bool:
	if enemy.aggro_range <= 0.0:
		return false
	if enemy.is_awake:
		if distance > enemy.aggro_range * GIVE_UP:
			enemy.is_awake = false
	elif distance < enemy.aggro_range:
		enemy.is_awake = true
		if enemy.is_elite:
			elite_woke.emit(enemy)
	return not enemy.is_awake


## Passeia devagar perto de casa.
func _wander(enemy: Enemy, delta: float) -> Vector2:
	enemy.wander_left -= delta
	if enemy.wander_left <= 0.0:
		enemy.wander_left = _rng.randf_range(1.2, 3.2)
		var away: Vector2 = enemy.home - enemy.position
		if away.length() > WANDER_RADIUS:
			enemy.wander = away.normalized() * 0.5
		else:
			enemy.wander = Vector2.ZERO if _rng.randf() < 0.5 else Vector2.from_angle(_rng.randf() * TAU) * 0.3
	return enemy.wander


## Tira de cena um monstro distante, sem contar como abate.
func dismiss(enemy: Enemy) -> void:
	if enemy != boss and not enemy.health.is_dead:
		enemy.health.is_dead = true
		enemy.hide()
		alive_count -= 1


func _get_heading(enemy: Enemy, to_player: Vector2, distance: float) -> Vector2:
	var definition: EnemyDefinition = enemy.definition
	if definition.behavior == EnemyDefinition.Behavior.KEEP_DISTANCE:
		if enemy.windup_left > 0.0:
			return Vector2.ZERO
		if distance < definition.retreat_range and distance > 0.01:
			return -to_player / distance
		if distance < definition.shot_range * 0.85:
			return Vector2.ZERO
	if distance <= enemy.radius + _player.definition.body_radius:
		return Vector2.ZERO
	return to_player / distance


func _update_shot(enemy: Enemy, distance: float, delta: float) -> void:
	var definition: EnemyDefinition = enemy.definition
	if enemy.windup_left > 0.0:
		enemy.windup_left -= delta
		if enemy.windup_left <= 0.0:
			var origin: Vector2 = enemy.get_center()
			_projectiles.fire_hostile(
				origin, origin.direction_to(_player.get_center()), definition.shot_speed,
				definition.shot_range * 1.5, enemy.shot_damage, HOSTILE_COLOR
			)
			enemy.shot_cooldown = definition.shot_interval
			enemy_shot.emit()
		return
	enemy.shot_cooldown -= delta
	if enemy.shot_cooldown <= 0.0 and distance <= definition.shot_range:
		enemy.windup_left = maxf(0.001, definition.shot_windup)


func _update_contact(enemy: Enemy, distance: float, delta: float) -> void:
	enemy.contact_cooldown = maxf(0.0, enemy.contact_cooldown - delta)
	if enemy.contact_cooldown > 0.0 or enemy.contact_damage <= 0.0:
		return
	if distance <= enemy.radius + _player.definition.body_radius + 4.0:
		enemy.contact_cooldown = enemy.definition.contact_interval
		_player.hurt(enemy.contact_damage)
		var thorns: float = _player.stats.get_value(StatBlock.Stat.THORNS)
		if thorns > 0.0:
			damage_flat(enemy, enemy.contact_damage * thorns)


func _update_decoy_contact(enemy: Enemy, distance: float, delta: float) -> void:
	enemy.contact_cooldown = maxf(0.0, enemy.contact_cooldown - delta)
	if enemy.contact_cooldown <= 0.0 and distance <= enemy.radius + Crystal.RADIUS + 6.0:
		enemy.contact_cooldown = enemy.definition.contact_interval
		decoy.health.take_damage(enemy.contact_damage)


## Contorna o obstáculo à frente pelo lado mais curto, em vez de empurrá-lo.
func _steer_around(nearby: Array[RoundedBox], point: Vector2, heading: Vector2, radius: float) -> Vector2:
	for obstacle: RoundedBox in nearby:
		var push: Vector2 = obstacle.get_push(point + heading * 6.0, radius + 4.0)
		if push == Vector2.ZERO:
			continue
		var normal: Vector2 = push.normalized()
		if heading.dot(normal) >= 0.0:
			continue
		var tangent: Vector2 = normal.orthogonal()
		var side: float = tangent.dot(_player.position - obstacle.center)
		if absf(side) < 1.0:
			side = 1.0
		return tangent * signf(side)
	return heading


func _get_separation(index: int) -> Vector2:
	var enemy: Enemy = enemies[index]
	var point: Vector2 = _positions[index]
	var radius: float = enemy.radius
	var push: Vector2 = Vector2.ZERO
	var neighbors: int = 0
	var column: int = _grid.get_column(point.x)
	var row: int = _grid.get_row(point.y)
	for y: int in range(maxi(0, row - 1), mini(_grid.rows, row + 2)):
		for x: int in range(maxi(0, column - 1), mini(_grid.columns, column + 2)):
			var other: int = _grid.heads[y * _grid.columns + x]
			while other != SpatialGrid.NONE:
				if other != index:
					var offset: Vector2 = point - _positions[other]
					var distance: float = offset.length()
					var reach: float = radius + enemies[other].radius
					if distance < 0.01:
						# Mesma posição: cada um sai para um lado.
						push += Vector2.from_angle(float(index) * 2.4)
					elif distance < reach:
						push += offset / distance * (1.0 - distance / reach)
						neighbors += 1
						if neighbors >= MAX_NEIGHBORS:
							return push
				other = _grid.next[other]
	return push
