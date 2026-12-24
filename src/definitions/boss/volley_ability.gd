class_name VolleyAbility
extends BossAbility
## Projéteis em ondas. Obstáculos protegem.

@export_range(1, 40) var count: int = 12
@export_range(1, 40) var waves: int = 1
@export_range(0.0, 3.0, 0.01, "suffix:s") var wave_interval: float = 0.4
## 360 = para todos os lados; menos = em leque, na direção do jogador.
@export_range(0.0, 360.0, 1.0, "suffix:°") var arc_degrees: float = 360.0
## Quanto cada onda gira em relação à anterior.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var spin_degrees: float = 0.0
@export_range(20.0, 1000.0, 1.0, "suffix:px/s") var speed: float = 180.0
@export_range(3.0, 40.0) var projectile_radius: float = 10.0
