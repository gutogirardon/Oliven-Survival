class_name HazardManager
extends Node2D
## Golpes avisados no chão: mostra a área, espera e só então causa dano.
## Serve aos bosses e às habilidades do jogador que caem do céu.

signal telegraphed
signal struck(hazard: Hazard)

const IMPACT_TIME: float = 0.5
const IMPACT_FRAMES: int = 5
const FALL_TIME: float = 0.45
const FALL_HEIGHT: float = 420.0
const LINGER_TICK: float = 0.5
## Depois de atingido por uma área, o jogador ignora outras por este tempo:
## golpes sobrepostos não se somam.
const GRACE: float = 0.45
const DANGER_COLOR: Color = Color(1.0, 0.27, 0.16)
const FRIENDLY_COLOR: Color = Color(1.0, 0.76, 0.35)
const IMPACTS: Dictionary[BossDefinition.Style, Texture2D] = {
	BossDefinition.Style.STONE: preload("res://assets/bosses/impact_stone.png"),
	BossDefinition.Style.ROOT: preload("res://assets/bosses/impact_root.png"),
	BossDefinition.Style.FIRE: preload("res://assets/bosses/impact_fire.png"),
}
const FALLING: Dictionary[BossDefinition.Style, Texture2D] = {
	BossDefinition.Style.STONE: preload("res://assets/bosses/boulder.png"),
	BossDefinition.Style.ROOT: preload("res://assets/bosses/boulder.png"),
	BossDefinition.Style.FIRE: preload("res://assets/bosses/meteor.png"),
}
const POOLS: Dictionary[BossDefinition.Style, Texture2D] = {
	BossDefinition.Style.STONE: preload("res://assets/bosses/pool_root.png"),
	BossDefinition.Style.ROOT: preload("res://assets/bosses/pool_root.png"),
	BossDefinition.Style.FIRE: preload("res://assets/bosses/pool_fire.png"),
}

class Hazard:
	var shape: HazardShape
	var style: BossDefinition.Style
	var windup: float
	var damage: float
	var linger: float = 0.0
	var linger_damage: float = 0.0
	var falls: bool = false
	## Só avisa: quem causa o dano é outro, como na investida.
	var is_marker: bool = false
	## Ataque do jogador; null em golpes de boss.
	var attack: AttackStats
	var age: float = 0.0
	var has_struck: bool = false
	var tick_left: float = 0.0
	var points: PackedVector2Array

	func get_end() -> float:
		return windup if is_marker else windup + maxf(linger, IMPACT_TIME)

var hazards: Array[Hazard] = []

var _player: Player
var _enemies: EnemyManager
var _grace_left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Impactos ficam acima dos personagens; avisos e poças, abaixo.
@onready var _front: Node2D = %Front


func setup(player: Player, enemies: EnemyManager) -> void:
	_player = player
	_enemies = enemies
	_front.draw.connect(_draw_front)


func add(shape: HazardShape, windup: float, damage: float, style: BossDefinition.Style) -> Hazard:
	var hazard: Hazard = Hazard.new()
	hazard.shape = shape
	hazard.windup = windup
	hazard.damage = damage
	hazard.style = style
	hazard.points = shape.sample(54.0 if shape.kind == HazardShape.Kind.LINE else 80.0, _rng)
	hazards.append(hazard)
	telegraphed.emit()
	return hazard


func add_attack(attack: AttackStats, point: Vector2, delay: float) -> void:
	var hazard: Hazard = Hazard.new()
	hazard.shape = HazardShape.circle(point, attack.radius)
	hazard.windup = delay
	hazard.style = BossDefinition.Style.FIRE
	hazard.attack = attack
	hazard.falls = true
	hazard.points = PackedVector2Array([point])
	hazards.append(hazard)


## Retira os golpes do boss; os do jogador continuam.
func clear_hostile() -> void:
	hazards = hazards.filter(func(hazard: Hazard) -> bool: return hazard.attack != null)


## Há perigo para o jogador neste ponto nos próximos segundos?
func is_dangerous(point: Vector2) -> bool:
	for hazard: Hazard in hazards:
		if hazard.attack != null or not hazard.shape.contains(point):
			continue
		if not hazard.has_struck or hazard.linger_damage > 0.0:
			return true
	return false


func _physics_process(delta: float) -> void:
	_grace_left = maxf(0.0, _grace_left - delta)
	# Em cópia: um golpe pode derrotar o boss, o que limpa a lista no meio do laço.
	for hazard: Hazard in hazards.duplicate():
		hazard.age += delta
		if not hazard.has_struck and hazard.age >= hazard.windup:
			hazard.has_struck = true
			hazard.tick_left = LINGER_TICK
			_strike(hazard)
		elif hazard.has_struck and hazard.linger_damage > 0.0:
			hazard.tick_left -= delta
			if hazard.tick_left <= 0.0:
				hazard.tick_left += LINGER_TICK
				_hurt_player(hazard, hazard.linger_damage)
		if hazard.age >= hazard.get_end():
			hazards.erase(hazard)


func _strike(hazard: Hazard) -> void:
	if hazard.is_marker:
		return
	if hazard.attack != null:
		for enemy: Enemy in _enemies.get_in_radius(hazard.shape.origin, hazard.shape.radius):
			_enemies.damage(enemy, hazard.attack, hazard.shape.origin.direction_to(enemy.get_center()))
	else:
		_hurt_player(hazard, hazard.damage)
	struck.emit(hazard)


func _hurt_player(hazard: Hazard, amount: float) -> void:
	if _grace_left > 0.0 or not hazard.shape.contains(_player.position):
		return
	_grace_left = GRACE
	_player.hurt(amount)


func _process(_delta: float) -> void:
	var is_active: bool = not hazards.is_empty()
	if is_active or visible:
		queue_redraw()
		_front.queue_redraw()
	visible = is_active


func _draw() -> void:
	for hazard: Hazard in hazards:
		if not hazard.has_struck:
			_draw_telegraph(hazard)
		elif hazard.linger > 0.0:
			_draw_pool(hazard)


func _draw_telegraph(hazard: Hazard) -> void:
	var shape: HazardShape = hazard.shape
	var progress: float = clampf(hazard.age / hazard.windup, 0.0, 1.0)
	var is_friendly: bool = hazard.attack != null
	var color: Color = FRIENDLY_COLOR if is_friendly else DANGER_COLOR
	var strength: float = 0.4 if is_friendly else 1.0
	# Clarão no último instante: agora vai doer.
	if hazard.windup - hazard.age < 0.12:
		color = color.lerp(Color.WHITE, 0.55)
	if shape.kind == HazardShape.Kind.RING:
		var middle: float = (shape.inner + shape.radius) / 2.0
		var thickness: float = shape.radius - shape.inner
		draw_arc(shape.origin, middle, 0.0, TAU, 72, Color(color, 0.16), thickness)
		draw_arc(shape.origin, shape.inner + thickness * progress / 2.0, 0.0, TAU, 72, Color(color, 0.26), thickness * progress)
		draw_arc(shape.origin, shape.inner, 0.0, TAU, 72, Color(color, 0.9), 3.0, true)
		draw_arc(shape.origin, shape.radius, 0.0, TAU, 72, Color(color, 0.9), 3.0, true)
		return
	draw_colored_polygon(shape.get_outline(), Color(color, 0.17 * strength))
	if progress > 0.02:
		draw_colored_polygon(shape.get_outline(progress), Color(color, 0.28 * strength))
	var outline: PackedVector2Array = shape.get_outline()
	outline.append(outline[0])
	draw_polyline(outline, Color(color, 0.95 * strength), 3.0, true)


func _draw_pool(hazard: Hazard) -> void:
	var left: float = hazard.get_end() - hazard.age
	var alpha: float = clampf(minf((hazard.age - hazard.windup) / 0.2, left / 0.5), 0.0, 1.0)
	var texture: Texture2D = POOLS[hazard.style]
	if hazard.shape.kind == HazardShape.Kind.CIRCLE:
		var size: Vector2 = Vector2.ONE * hazard.shape.radius * 2.1
		draw_texture_rect(texture, Rect2(hazard.shape.origin - size / 2.0, size), false, Color(1, 1, 1, alpha * 0.9))
		return
	for point: Vector2 in hazard.points:
		draw_texture_rect(texture, Rect2(point - Vector2(52, 44), Vector2(104, 88)), false, Color(1, 1, 1, alpha * 0.85))


func _draw_front() -> void:
	for hazard: Hazard in hazards:
		if hazard.is_marker:
			continue
		if not hazard.has_struck:
			if hazard.falls:
				_draw_falling(hazard)
			continue
		var progress: float = (hazard.age - hazard.windup) / IMPACT_TIME
		if progress >= 1.0:
			continue
		var texture: Texture2D = IMPACTS[hazard.style]
		var frame: Vector2 = Vector2(texture.get_width() / float(IMPACT_FRAMES), texture.get_height())
		var region: Rect2 = Rect2(Vector2(floorf(progress * IMPACT_FRAMES) * frame.x, 0.0), frame)
		var size: Vector2 = frame * (0.62 if hazard.attack == null else 0.62 * hazard.shape.radius / 60.0)
		for point: Vector2 in hazard.points:
			_front.draw_texture_rect_region(texture, Rect2(point - Vector2(size.x / 2.0, size.y * 0.85), size), region)


func _draw_falling(hazard: Hazard) -> void:
	var left: float = hazard.windup - hazard.age
	if left > FALL_TIME:
		return
	var texture: Texture2D = FALLING[hazard.style]
	var scale_factor: float = clampf(hazard.shape.radius / 62.0, 0.6, 1.4) * 0.62
	var size: Vector2 = texture.get_size() * scale_factor
	var point: Vector2 = hazard.shape.origin - Vector2(0.0, FALL_HEIGHT * left / FALL_TIME)
	_front.draw_texture_rect(texture, Rect2(point - Vector2(size.x / 2.0, size.y * 0.85), size), false)
