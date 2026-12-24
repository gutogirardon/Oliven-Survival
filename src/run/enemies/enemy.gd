class_name Enemy
extends Node2D
## Corpo de um monstro. Quem o move e decide seus ataques é o EnemyManager.
## É reutilizado: setup() precisa redefinir tudo o que muda durante a vida dele.

enum Elite {
	## Muito mais rápido.
	SWIFT,
	## Aguenta o dobro das outras elites.
	ARMORED,
	## Explode ao morrer.
	VOLATILE,
}

const ELITE_COLORS: Dictionary[Elite, Color] = {
	Elite.SWIFT: Color(0.55, 0.95, 1.0), Elite.ARMORED: Color(1.0, 0.85, 0.4), Elite.VOLATILE: Color(1.0, 0.5, 0.4),
}
const ELITE_NAME_KEYS: Dictionary[Elite, StringName] = {
	Elite.SWIFT: &"ELITE_SWIFT", Elite.ARMORED: &"ELITE_ARMORED", Elite.VOLATILE: &"ELITE_VOLATILE",
}
const ELITE_SCALE: float = 1.5
const FLASH_TIME: float = 0.09
const WINDUP_COLOR: Color = Color(1.0, 0.62, 0.35)
## Espaço, em pixels da folha, entre os pés e a borda inferior do quadro.
const FOOT_MARGIN: float = 30.6
const SPRITE_SCALE: float = 0.345

var definition: EnemyDefinition
## Cópia de definition.body_radius, lida milhares de vezes por segundo.
var radius: float = 16.0
var move_speed: float = 0.0
var contact_damage: float = 0.0
var shot_damage: float = 0.0
var knockback: Vector2 = Vector2.ZERO
var separation: Vector2 = Vector2.ZERO
var contact_cooldown: float = 0.0
var shot_cooldown: float = 0.0
## Maior que zero enquanto prepara um tiro.
var windup_left: float = 0.0
var stun_left: float = 0.0
var slow_left: float = 0.0
## Fração da velocidade perdida enquanto slow_left durar.
var slow: float = 0.0
var is_elite: bool = false
var elite: Elite = Elite.SWIFT
## Persegue o cristal, e não o personagem.
var hunts_decoy: bool = false
## Nas áreas de caça: só ataca quem chega perto. 0 = sempre atrás do personagem.
var aggro_range: float = 0.0
var is_awake: bool = false
var home: Vector2 = Vector2.ZERO
var wander: Vector2 = Vector2.ZERO
var wander_left: float = 0.0
## Toca a que pertence, para renascer.
var den: int = -1

var _animation_time: float = 0.0
var _flash_left: float = 0.0
var _fps: float = 1.0
var _frame_count: int = 1
var _frame: int = 0
var _is_tinted: bool = false
var _is_flipped: bool = false
var _tint: Color = Color.WHITE

@onready var health: HealthComponent = %Health
@onready var _sprite: Sprite2D = %Sprite
@onready var _shadow: Sprite2D = %Shadow


func setup(p_definition: EnemyDefinition, wave: WavePlan) -> void:
	definition = p_definition
	radius = definition.body_radius
	var health_multiplier: float = 1.0 if wave == null else wave.health_multiplier
	var damage_multiplier: float = 1.0 if wave == null else wave.damage_multiplier
	health.setup(definition.max_health * health_multiplier)
	move_speed = definition.move_speed * (1.0 if wave == null else wave.speed_multiplier)
	contact_damage = definition.contact_damage * damage_multiplier
	shot_damage = definition.shot_damage * damage_multiplier
	knockback = Vector2.ZERO
	separation = Vector2.ZERO
	contact_cooldown = 0.0
	shot_cooldown = definition.shot_interval * 0.5
	windup_left = 0.0
	stun_left = 0.0
	slow_left = 0.0
	slow = 0.0
	is_elite = false
	hunts_decoy = false
	aggro_range = 0.0
	is_awake = false
	wander = Vector2.ZERO
	wander_left = 0.0
	den = -1
	_tint = Color.WHITE
	scale = Vector2.ONE
	_animation_time = 0.0
	_flash_left = 0.0
	_sprite.texture = definition.texture
	_sprite.hframes = definition.frame_count
	_sprite.vframes = 2
	_sprite.frame = 0
	_fps = definition.fps
	_frame_count = definition.frame_count
	_frame = 0
	_is_tinted = false
	_sprite.modulate = Color.WHITE
	_sprite.position.y = get_sprite_offset(definition)
	_shadow.scale = Vector2(0.55, 0.5) * (definition.body_radius / 16.0)
	show()


## Maior, mais forte e com um traço próprio. Chamado logo depois de setup().
func make_elite(kind: Elite, strength: float) -> void:
	is_elite = true
	elite = kind
	health.setup(health.maximum * (7.0 if kind != Elite.ARMORED else 13.0) * strength)
	contact_damage *= 1.5
	shot_damage *= 1.5
	move_speed *= 1.55 if kind == Elite.SWIFT else 1.05
	radius = minf(40.0, radius * 1.35)
	scale = Vector2.ONE * ELITE_SCALE
	_tint = ELITE_COLORS[kind]
	_sprite.modulate = _tint


static func get_sprite_offset(p_definition: EnemyDefinition) -> float:
	return -(p_definition.texture.get_height() / 4.0 - FOOT_MARGIN) * SPRITE_SCALE


func get_center() -> Vector2:
	return position + Vector2(0.0, -radius * 0.75)


## Onde aparecem os números de dano.
func get_number_anchor() -> Vector2:
	return global_position


func flash() -> void:
	_flash_left = FLASH_TIME


func animate(direction_x: float, delta: float) -> void:
	_animation_time += delta * _fps
	_flash_left = maxf(0.0, _flash_left - delta)
	# Só toca no Sprite2D quando algo muda: cada escrita refaz o desenho.
	var frame: int = int(_animation_time) % _frame_count
	if _flash_left > 0.0:
		frame += _frame_count
	if frame != _frame:
		_frame = frame
		_sprite.frame = frame
	var is_winding_up: bool = windup_left > 0.0
	if is_winding_up != _is_tinted:
		_is_tinted = is_winding_up
		_sprite.modulate = WINDUP_COLOR if is_winding_up else _tint
	if absf(direction_x) > 4.0 and _is_flipped != (direction_x < 0.0):
		_is_flipped = not _is_flipped
		_sprite.flip_h = _is_flipped
