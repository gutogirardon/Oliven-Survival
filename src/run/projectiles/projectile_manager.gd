class_name ProjectileManager
extends Node2D
## Move, colide e desenha todos os projéteis, sem criar um nó para cada um.

const TEXTURE: Texture2D = preload("res://assets/sprites/projectile.png")
## Raio com que a textura é desenhada em tamanho normal.
const BASE_RADIUS: float = 8.0
const HOSTILE_RADIUS: float = 7.0

class Projectile:
	var position: Vector2
	var previous: Vector2
	var velocity: Vector2
	var distance_left: float
	var color: Color
	## Ataque do jogador; null em projéteis inimigos.
	var attack: AttackStats
	var damage: float
	var radius: float
	var pierce_left: int
	## Já atingidos, para não acertar o mesmo duas vezes ao atravessar.
	var struck: Array[Enemy] = []

var _active: Array[Projectile] = []
var _pool: Array[Projectile] = []
var _enemies: EnemyManager
var _player: Player
var _obstacles: ObstacleMap
var _effects: CombatEffects


func setup(enemies: EnemyManager, player: Player, obstacles: ObstacleMap, effects: CombatEffects) -> void:
	_enemies = enemies
	_player = player
	_obstacles = obstacles
	_effects = effects


func get_count() -> int:
	return _active.size()


func fire_attack(attack: AttackStats, origin: Vector2, direction: Vector2, reach: float) -> void:
	var definition: WeaponDefinition = attack.definition
	var projectile: Projectile = _add(origin, direction, definition.projectile_speed, reach, definition.color)
	projectile.attack = attack
	projectile.radius = definition.projectile_radius
	projectile.pierce_left = attack.pierce


## Projéteis inimigos param nos obstáculos: dá para se proteger atrás deles.
func fire_hostile(
	origin: Vector2, direction: Vector2, speed: float, reach: float, damage: float, color: Color,
	radius: float = HOSTILE_RADIUS
) -> void:
	var projectile: Projectile = _add(origin, direction, speed, reach, color)
	projectile.attack = null
	projectile.damage = damage
	projectile.radius = radius


func clear_hostile() -> void:
	for index: int in range(_active.size() - 1, -1, -1):
		if _active[index].attack == null:
			_pool.append(_active[index])
			_active.remove_at(index)


func _add(origin: Vector2, direction: Vector2, speed: float, reach: float, color: Color) -> Projectile:
	var projectile: Projectile = Projectile.new() if _pool.is_empty() else _pool.pop_back()
	projectile.position = origin
	projectile.previous = origin
	projectile.velocity = direction * speed
	projectile.distance_left = reach
	projectile.color = color
	projectile.struck.clear()
	_active.append(projectile)
	return projectile


func _physics_process(delta: float) -> void:
	for index: int in range(_active.size() - 1, -1, -1):
		# Derrotar o boss limpa projéteis no meio do laço.
		if index >= _active.size():
			continue
		var projectile: Projectile = _active[index]
		projectile.previous = projectile.position
		var step: Vector2 = projectile.velocity * delta
		projectile.position += step
		projectile.distance_left -= step.length()
		if projectile.distance_left <= 0.0 or _collide(projectile):
			_active.erase(projectile)
			_pool.append(projectile)


func _collide(projectile: Projectile) -> bool:
	if projectile.attack != null:
		return _collide_with_enemies(projectile)
	if not _player.health.is_dead:
		var reach: float = projectile.radius + _player.definition.body_radius
		if projectile.position.distance_squared_to(_player.get_center()) <= reach * reach:
			_player.hurt(projectile.damage)
			return true
	# O projétil é desenhado na altura do corpo; o obstáculo ocupa o chão.
	return _obstacles.is_blocked(projectile.position + Vector2(0.0, Player.CENTER_HEIGHT), 2.0)


func _collide_with_enemies(projectile: Projectile) -> bool:
	var enemy: Enemy = _enemies.get_touching(projectile.position, projectile.radius, projectile.struck)
	if enemy == null:
		return false
	var attack: AttackStats = projectile.attack
	_enemies.damage(enemy, attack, projectile.velocity.normalized())
	if attack.explosion_radius > 0.0:
		for other: Enemy in _enemies.get_in_radius(projectile.position, attack.explosion_radius):
			if other != enemy:
				_enemies.damage(other, attack, projectile.position.direction_to(other.get_center()))
		_effects.show_explosion(projectile.position, attack.explosion_radius, projectile.color)
	projectile.struck.append(enemy)
	projectile.pierce_left -= 1
	return projectile.pierce_left < 0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var size: Vector2 = TEXTURE.get_size()
	for projectile: Projectile in _active:
		var hostile: bool = projectile.attack == null
		var point: Vector2 = projectile.previous.lerp(projectile.position, fraction)
		var stretch: Vector2 = Vector2.ONE * 0.1 * projectile.radius if hostile else Vector2(0.8, 0.6) * projectile.radius / BASE_RADIUS
		if not hostile and projectile.attack.definition.projectile_texture != null:
			_draw_picture(projectile, point)
			continue
		draw_set_transform(point, projectile.velocity.angle(), stretch)
		draw_texture(TEXTURE, -size / 2.0, projectile.color)


## Projétil com desenho próprio: fica sempre em pé, com um rastro.
func _draw_picture(projectile: Projectile, point: Vector2) -> void:
	var texture: Texture2D = projectile.attack.definition.projectile_texture
	var size: Vector2 = Vector2.ONE * projectile.radius * 3.4
	var direction: Vector2 = projectile.velocity.normalized()
	draw_set_transform(Vector2.ZERO)
	for step: int in range(3, -1, -1):
		var place: Vector2 = point - direction * step * projectile.radius * 0.6
		draw_texture_rect(texture, Rect2(place - size / 2.0, size), false, Color(1.0, 1.0, 1.0, 1.0 - step * 0.27))
