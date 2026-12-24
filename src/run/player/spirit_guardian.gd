class_name SpiritGuardian
extends Node2D
## Guardião espiritual: bônus de quatro peças. Ataca quem ameaça o personagem e
## o protege com uma barreira de tempos em tempos.

const SHEET: String = "res://assets/bosses/guardian.webp"
const SPEED: float = 330.0
const SEARCH_RADIUS: float = 300.0
const BARRIER_TIME: float = 10.0
const HOME: Vector2 = Vector2(-54, -8)

var _run: RunController
var _weapon: WeaponDefinition
var _cooldown: float = 0.0
var _barrier_left: float = 3.0
var _time: float = 0.0
var _strike_left: float = 0.0

@onready var _sprite: Sprite2D = %Sprite


func setup(run: RunController, weapon: WeaponDefinition) -> void:
	_run = run
	_weapon = weapon
	_sprite.texture = load(SHEET) as Texture2D
	position = run.player.position + HOME


func _physics_process(delta: float) -> void:
	if _run.player.health.is_dead:
		return
	_time += delta
	_cooldown -= delta
	_strike_left -= delta
	_barrier_left -= delta
	if _barrier_left <= 0.0:
		_barrier_left = BARRIER_TIME
		_run.player.raise_barrier()
	var attack: AttackStats = _run.player.loadout.get_stats(_weapon)
	var prey: Enemy = _run.enemies.get_nearest(_run.player.position, SEARCH_RADIUS)
	var goal: Vector2 = _run.player.position + HOME
	if prey != null:
		goal = prey.position + prey.position.direction_to(position) * (prey.radius + 26.0)
		if _cooldown <= 0.0 and position.distance_to(prey.position) < attack.radius + prey.radius:
			_cooldown = attack.interval
			_strike_left = 0.3
			for enemy: Enemy in _run.enemies.get_in_radius(position, attack.radius):
				_run.enemies.damage(enemy, attack, position.direction_to(enemy.get_center()))
			_run.effects.show_ring(position, attack.radius, _weapon.color)
	var before: Vector2 = position
	position = position.move_toward(goal, SPEED * delta)
	var is_moving: bool = position.distance_to(before) > 0.5
	_sprite.flip_h = goal.x < position.x
	_sprite.frame = 15 if _strike_left > 0.0 else (6 if is_moving else 0) + int(_time * 9.0) % 6
