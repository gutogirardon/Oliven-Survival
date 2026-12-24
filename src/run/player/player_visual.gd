class_name PlayerVisual
extends Node2D
## Corpo animado e arma na mão. A folha tem cinco vistas (frente, diagonal, lado,
## costas em diagonal, costas); as direções à esquerda são as mesmas, espelhadas.

const COLUMNS: int = 10
const ROWS: int = 5
const IDLE_FRAMES: int = 4
const WALK_FRAMES: int = 6
## Pixels da folha por unidade do desenho original, em que o corpo mede cerca de 100.
const UNIT: float = 1.46
const ATTACK_TIME: float = 0.16
const THRUST: float = 13.0
## Distância da mão ao corpo durante o giro, e o exagero da arma nele.
const SWING_RADIUS: float = 21.0
const SWING_SCALE: float = 1.35
## Vista e espelhamento de cada direção, na ordem de Direction8.
const VIEW_OF: Array[int] = [2, 1, 0, 1, 2, 3, 4, 3]
const MIRRORED: Array[bool] = [false, false, false, true, true, true, false, false]

var facing: int = Direction8.SOUTH
var is_walking: bool = false

var _time: float = 0.0
var _idle_fps: float = 4.0
var _walk_fps: float = 10.0
var _attack_left: float = 0.0
var _attack_direction: Vector2 = Vector2.RIGHT
var _attack_reach: float = 0.0
var _attack_half_arc: float = 0.0

@onready var _body: Sprite2D = %Body
@onready var _weapon: Sprite2D = %Weapon


func setup(definition: PlayerDefinition, class_definition: ClassDefinition) -> void:
	_idle_fps = definition.idle_fps
	_walk_fps = definition.walk_fps
	_body.texture = load(class_definition.run_sheet) as Texture2D
	_weapon.texture = load(class_definition.run_weapon) as Texture2D
	_update_pose(0)


## intensity vai de 0 a 1 e acompanha a inclinação do analógico.
func update_motion(direction: Vector2, intensity: float, delta: float) -> void:
	var walking: bool = intensity > 0.0
	if walking != is_walking:
		is_walking = walking
		_time = 0.0
	if walking:
		facing = Direction8.from_vector(direction)
		_time += delta * _walk_fps * intensity
	else:
		_time += delta * _idle_fps
	_attack_left = maxf(0.0, _attack_left - delta)
	var column: int = int(_time) % IDLE_FRAMES
	if walking:
		column = IDLE_FRAMES + int(_time) % WALK_FRAMES
	_update_pose(column)


## half_arc zero é um golpe reto: soco ou disparo.
func attack(direction: Vector2, reach: float, half_arc: float) -> void:
	_attack_left = ATTACK_TIME
	_attack_direction = direction
	_attack_reach = reach
	_attack_half_arc = half_arc
	if not is_walking:
		facing = Direction8.from_vector(direction)


func flash() -> void:
	modulate = Color(1.0, 0.35, 0.3)
	create_tween().tween_property(self, ^"modulate", Color.WHITE, 0.25)


func play_death() -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, ^"rotation", PI / 2.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(self, ^"modulate", Color(0.6, 0.6, 0.6), 0.35).set_delay(0.25)


func _update_pose(column: int) -> void:
	var mirrored: bool = MIRRORED[facing]
	_body.frame_coords = Vector2i(column, VIEW_OF[facing])
	_body.flip_h = mirrored
	_weapon.flip_h = mirrored
	var progress: float = 1.0 - _attack_left / ATTACK_TIME
	if _attack_left > 0.0 and _attack_half_arc > 0.0:
		_pose_swing(progress)
		return
	var look: Vector2 = Vector2.from_angle(facing * TAU / Direction8.COUNT)
	if mirrored:
		look.x = -look.x
	var hand: Vector2 = _get_hand(look, column) * UNIT
	if mirrored:
		hand.x = -hand.x
	_weapon.position = hand
	_weapon.rotation = 0.0
	_weapon.scale = Vector2.ONE
	# De costas, a arma fica atrás do corpo.
	_weapon.show_behind_parent = look.y < -0.1
	if _attack_left > 0.0:
		_weapon.position += _attack_direction * THRUST * UNIT * sin(progress * PI) / scale.x * 0.5
		_weapon.show_behind_parent = _attack_direction.y < -0.3


## A arma percorre o arco junto com o desenho do golpe.
func _pose_swing(progress: float) -> void:
	var lead: float = lerpf(-_attack_half_arc, _attack_half_arc, minf(1.0, progress * 1.6 + 0.25))
	var angle: float = _attack_direction.angle() + lead
	var center: Vector2 = Vector2(0.0, -Player.CENTER_HEIGHT) / scale.y
	_weapon.flip_h = false
	_weapon.scale = Vector2.ONE * SWING_SCALE
	_weapon.position = center + Vector2.from_angle(angle) * minf(_attack_reach * 0.2, SWING_RADIUS) / scale.x
	_weapon.rotation = angle + PI / 2.0
	_weapon.show_behind_parent = sin(angle) < -0.5


## Posição da mão da arma em unidades do desenho, com o mesmo balanço do corpo.
func _get_hand(look: Vector2, column: int) -> Vector2:
	var bob: float = -1.4 * sin(column / float(IDLE_FRAMES) * TAU)
	var stride: float = 0.0
	if column >= IDLE_FRAMES:
		var phase: float = (column - IDLE_FRAMES) / float(WALK_FRAMES) * TAU
		bob = -3.0 * absf(sin(phase))
		stride = sin(phase)
	return Vector2(
		look.y * 24.0 + look.x * (15.0 + stride * 7.0),
		-24.0 + bob + look.x * 4.0 + look.y * stride * 4.0
	)
