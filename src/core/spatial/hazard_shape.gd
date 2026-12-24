class_name HazardShape
extends RefCounted
## Área de um golpe no chão. O desenho do aviso e o dano usam a mesma forma.

enum Kind { CIRCLE, RING, LINE, CONE }

const SEGMENTS: int = 40

var kind: Kind
var origin: Vector2
## Direção de linhas e cones, em radianos.
var angle: float = 0.0
## Raio do círculo, do anel e do cone.
var radius: float = 0.0
## Miolo seguro do anel.
var inner: float = 0.0
var length: float = 0.0
var width: float = 0.0
## Abertura total do cone, em radianos.
var arc: float = 0.0


static func circle(p_origin: Vector2, p_radius: float) -> HazardShape:
	var shape: HazardShape = HazardShape.new()
	shape.kind = Kind.CIRCLE
	shape.origin = p_origin
	shape.radius = p_radius
	return shape


static func ring(p_origin: Vector2, p_inner: float, p_radius: float) -> HazardShape:
	var shape: HazardShape = circle(p_origin, p_radius)
	shape.kind = Kind.RING
	shape.inner = p_inner
	return shape


static func line(p_origin: Vector2, p_angle: float, p_length: float, p_width: float) -> HazardShape:
	var shape: HazardShape = HazardShape.new()
	shape.kind = Kind.LINE
	shape.origin = p_origin
	shape.angle = p_angle
	shape.length = p_length
	shape.width = p_width
	return shape


static func cone(p_origin: Vector2, p_angle: float, p_radius: float, p_arc: float) -> HazardShape:
	var shape: HazardShape = circle(p_origin, p_radius)
	shape.kind = Kind.CONE
	shape.angle = p_angle
	shape.arc = p_arc
	return shape


func contains(point: Vector2) -> bool:
	var offset: Vector2 = point - origin
	match kind:
		Kind.CIRCLE:
			return offset.length_squared() <= radius * radius
		Kind.RING:
			var distance: float = offset.length()
			return distance >= inner and distance <= radius
		Kind.CONE:
			if offset.length_squared() > radius * radius:
				return false
			return absf(angle_difference(angle, offset.angle())) <= arc / 2.0
		_:
			var local: Vector2 = offset.rotated(-angle)
			return local.x >= 0.0 and local.x <= length and absf(local.y) <= width / 2.0


## Contorno fechado; no anel, só a borda externa. fill de 0 a 1 encolhe a forma
## a partir da origem, para mostrar o tempo que falta.
func get_outline(fill: float = 1.0) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if kind == Kind.LINE:
		for corner: Vector2 in [
			Vector2(0.0, -0.5), Vector2(fill, -0.5), Vector2(fill, 0.5), Vector2(0.0, 0.5),
		]:
			points.append(origin + (corner * Vector2(length, width)).rotated(angle))
		return points
	if kind == Kind.CONE:
		points.append(origin)
		for index: int in SEGMENTS + 1:
			var ratio: float = float(index) / SEGMENTS - 0.5
			points.append(origin + Vector2.from_angle(angle + arc * ratio) * radius * fill)
		return points
	for index: int in SEGMENTS:
		points.append(origin + Vector2.from_angle(TAU * index / SEGMENTS) * radius * fill)
	return points


## Pontos espalhados dentro da forma, cerca de spacing um do outro.
func sample(spacing: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if kind == Kind.LINE:
		var count: int = maxi(1, roundi(length / spacing))
		for index: int in count:
			var local: Vector2 = Vector2((index + 0.5) * length / count, rng.randf_range(-0.18, 0.18) * width)
			points.append(origin + local.rotated(angle))
		return points
	var distance: float = 0.0 if kind == Kind.CIRCLE else maxf(inner + spacing * 0.5, spacing * 0.6)
	while distance <= radius - spacing * 0.3 or points.is_empty():
		var sweep: float = arc if kind == Kind.CONE else TAU
		var count: int = maxi(1, floori(sweep * distance / spacing))
		var shift: float = rng.randf()
		for index: int in count:
			var turn: float = (index + 0.5) / count - 0.5 if kind == Kind.CONE else (index + shift) / count
			var start: float = angle if kind == Kind.CONE else 0.0
			points.append(origin + Vector2.from_angle(start + sweep * turn) * distance)
		distance += spacing
	return points
