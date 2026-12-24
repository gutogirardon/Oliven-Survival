class_name PlayerDefinition
extends Resource
## Valores base do personagem, iguais para todas as classes.

@export_group("Atributos")
@export_range(1.0, 10000.0) var max_health: float = 100.0
@export_range(0.0, 100.0, 0.1, "suffix:/s") var health_regen: float = 0.0
@export_range(0.0, 1000.0, 1.0, "suffix:px/s") var move_speed: float = 260.0
@export_range(0.0, 1.0) var crit_chance: float = 0.05
@export_range(1.0, 10.0) var crit_damage: float = 1.5
@export_range(1.0, 100.0) var body_radius: float = 14.0

@export_group("Animação")
@export_range(1.0, 30.0) var idle_fps: float = 4.0
@export_range(1.0, 30.0) var walk_fps: float = 10.0


func create_stats() -> StatBlock:
	var stats: StatBlock = StatBlock.new()
	stats.set_base(StatBlock.Stat.MAX_HEALTH, max_health)
	stats.set_base(StatBlock.Stat.HEALTH_REGEN, health_regen)
	stats.set_base(StatBlock.Stat.MOVE_SPEED, move_speed)
	stats.set_base(StatBlock.Stat.CRIT_CHANCE, crit_chance)
	stats.set_base(StatBlock.Stat.CRIT_DAMAGE, crit_damage)
	# Multiplicadores: 1 é o normal.
	stats.set_base(StatBlock.Stat.ATTACK_SPEED, 1.0)
	stats.set_base(StatBlock.Stat.PHYSICAL_DAMAGE, 1.0)
	stats.set_base(StatBlock.Stat.MAGIC_DAMAGE, 1.0)
	stats.set_base(StatBlock.Stat.ATTACK_RANGE, 1.0)
	stats.set_base(StatBlock.Stat.EXPERIENCE_GAIN, 1.0)
	stats.set_base(StatBlock.Stat.LOOT_LUCK, 1.0)
	stats.set_base(StatBlock.Stat.COIN_GAIN, 1.0)
	return stats
