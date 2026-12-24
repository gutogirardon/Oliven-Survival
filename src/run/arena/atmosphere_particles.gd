class_name AtmosphereParticles
extends CPUParticles2D
## Partículas de clima em volta da câmera.

const LEAF: Texture2D = preload("res://assets/title/leaf.png")
const GLOW: Texture2D = preload("res://assets/title/glow.png")


func setup(kind: ArenaDefinition.Atmosphere) -> void:
	emitting = kind != ArenaDefinition.Atmosphere.NONE
	visible = emitting
	if not emitting:
		return
	local_coords = false
	z_index = 20
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(760, 440)
	color_ramp = _create_ramp()
	match kind:
		ArenaDefinition.Atmosphere.LEAVES:
			texture = LEAF
			amount = 14
			lifetime = 6.0
			direction = Vector2(-1.0, 0.5)
			spread = 25.0
			gravity = Vector2(-4, 8)
			_set_speed(18.0, 46.0)
			_set_size(0.35, 0.6)
			angle_max = 360.0
			angular_velocity_min = -80.0
			angular_velocity_max = 80.0
		ArenaDefinition.Atmosphere.FIREFLIES:
			texture = GLOW
			amount = 26
			lifetime = 5.0
			color = Color(0.86, 1.0, 0.45)
			direction = Vector2.UP
			spread = 180.0
			gravity = Vector2.ZERO
			_set_speed(6.0, 26.0)
			_set_size(0.02, 0.05)
		ArenaDefinition.Atmosphere.EMBERS:
			texture = GLOW
			amount = 34
			lifetime = 4.0
			color = Color(1.0, 0.52, 0.2)
			direction = Vector2(0.3, -1.0)
			spread = 25.0
			gravity = Vector2(6, -14)
			_set_speed(14.0, 48.0)
			_set_size(0.012, 0.034)
		ArenaDefinition.Atmosphere.DUST:
			texture = GLOW
			amount = 30
			lifetime = 4.0
			color = Color(1.0, 0.88, 0.62, 0.6)
			direction = Vector2(1.0, -0.08)
			spread = 10.0
			gravity = Vector2(22, 0)
			_set_speed(70.0, 170.0)
			_set_size(0.012, 0.04)
		ArenaDefinition.Atmosphere.SNOW:
			texture = GLOW
			amount = 60
			lifetime = 6.0
			color = Color(1.0, 1.0, 1.0, 0.9)
			direction = Vector2(-0.35, 1.0)
			spread = 18.0
			gravity = Vector2(-5, 6)
			_set_speed(30.0, 80.0)
			_set_size(0.014, 0.036)
	preprocess = lifetime
	restart()


func _set_speed(minimum: float, maximum: float) -> void:
	initial_velocity_min = minimum
	initial_velocity_max = maximum


func _set_size(minimum: float, maximum: float) -> void:
	scale_amount_min = minimum
	scale_amount_max = maximum


## Surge e some devagar.
func _create_ramp() -> Gradient:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	gradient.colors = PackedColorArray([
		Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0),
	])
	return gradient
