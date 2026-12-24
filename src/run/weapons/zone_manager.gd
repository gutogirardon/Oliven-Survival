class_name ZoneManager
extends Node2D
## Áreas no chão que causam dano repetido, como a nuvem de veneno.

const FADE_TIME: float = 0.35

class Zone:
	var attack: AttackStats
	var position: Vector2
	var age: float = 0.0
	var tick_left: float = 0.0
	var seed_offset: float = randf() * TAU

var _zones: Array[Zone] = []
var _enemies: EnemyManager


func setup(enemies: EnemyManager) -> void:
	_enemies = enemies


func add(attack: AttackStats, point: Vector2) -> void:
	var zone: Zone = Zone.new()
	zone.attack = attack
	zone.position = point
	_zones.append(zone)


func get_count() -> int:
	return _zones.size()


func _physics_process(delta: float) -> void:
	for index: int in range(_zones.size() - 1, -1, -1):
		var zone: Zone = _zones[index]
		zone.age += delta
		zone.tick_left -= delta
		if zone.tick_left <= 0.0:
			zone.tick_left += zone.attack.definition.tick_interval
			for enemy: Enemy in _enemies.get_in_radius(zone.position, zone.attack.radius):
				_enemies.damage(enemy, zone.attack, Vector2.ZERO)
		if zone.age >= zone.attack.definition.duration:
			_zones.remove_at(index)


func _process(_delta: float) -> void:
	if not _zones.is_empty() or visible:
		queue_redraw()
	visible = not _zones.is_empty()


func _draw() -> void:
	for zone: Zone in _zones:
		var left: float = zone.attack.definition.duration - zone.age
		var alpha: float = clampf(minf(zone.age, left) / FADE_TIME, 0.0, 1.0)
		var color: Color = zone.attack.definition.color
		var radius: float = zone.attack.radius
		draw_set_transform(zone.position, 0.0, Vector2(1.0, 0.72))
		draw_circle(Vector2.ZERO, radius, Color(color, 0.20 * alpha))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(color, 0.55 * alpha), 2.5)
		# Bolhas girando devagar.
		for index: int in 9:
			var angle: float = zone.seed_offset + index * 2.4 + zone.age * (0.5 if index % 2 == 0 else -0.4)
			var distance: float = radius * (0.25 + 0.6 * fposmod(index * 0.37, 1.0))
			var size: float = radius * (0.17 + 0.05 * sin(zone.age * 3.0 + index))
			draw_circle(Vector2.from_angle(angle) * distance, size, Color(color, 0.30 * alpha))
	draw_set_transform(Vector2.ZERO)
