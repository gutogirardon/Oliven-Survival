class_name RoundedBox
extends RefCounted
## Obstáculo convexo: retângulo com cantos arredondados. Cobre retângulo, cápsula e círculo.

var center: Vector2
var half_size: Vector2
var radius: float


func _init(p_center: Vector2, p_half_size: Vector2, p_radius: float) -> void:
	center = p_center
	half_size = p_half_size
	radius = p_radius


## Vetor que tira um círculo de dentro do obstáculo. Zero se não houver contato.
func get_push(point: Vector2, circle_radius: float) -> Vector2:
	var local: Vector2 = point - center
	var closest: Vector2 = local.clamp(-half_size, half_size)
	var offset: Vector2 = local - closest
	var reach: float = radius + circle_radius
	if offset.is_zero_approx():
		# Dentro do retângulo: sai pelo lado mais próximo.
		var depth: Vector2 = half_size - local.abs()
		if depth.x < depth.y:
			return Vector2((depth.x + reach) * (1.0 if local.x >= 0.0 else -1.0), 0.0)
		return Vector2(0.0, (depth.y + reach) * (1.0 if local.y >= 0.0 else -1.0))
	var distance: float = offset.length()
	if distance >= reach:
		return Vector2.ZERO
	return offset / distance * (reach - distance)
