class_name DungeonScaling
## Como o nível do lugar altera monstros e recompensas. A curva acompanha a força
## de um personagem do mesmo nível com equipamentos raros.


static func get_health(level: int, rules: GameRules) -> float:
	var step: float = level - 1.0
	return 1.0 + rules.monster_health_linear * step + rules.monster_health_cubic * step * step * step


static func get_damage(level: int, rules: GameRules) -> float:
	return 1.0 + rules.monster_damage_linear * (level - 1)


## Masmorras de waves são mais duras que uma área de caça do mesmo nível.
## x na vida, y no dano.
static func get_dungeon_challenge(level: int, rules: GameRules) -> Vector2:
	var weight: float = clampf((level - 1.0) / (rules.dungeon_full_level - 1.0), 0.0, 1.0)
	return Vector2(
		lerpf(rules.dungeon_health.x, rules.dungeon_health.y, weight) * (1.0 + rules.dungeon_challenge * (level - 1)),
		lerpf(rules.dungeon_damage.x, rules.dungeon_damage.y, weight)
	)


## Força extra dos monstros das áreas de caça: x na vida, y no dano.
static func get_hunt_challenge(level: int, rules: GameRules) -> Vector2:
	var weight: float = clampf((level - 1.0) / (rules.hunt_full_level - 1.0), 0.0, 1.0)
	return Vector2(
		lerpf(rules.hunt_health.x, rules.hunt_health.y, weight), lerpf(rules.hunt_damage.x, rules.hunt_damage.y, weight)
	)


static func get_reward(level: int, rules: GameRules) -> float:
	return 1.0 + rules.dungeon_reward_growth * (level - 1)


## Quanto da defesa vira redução. A mesma defesa vale menos em níveis altos.
static func get_armor_reduction(armor: float, level: int) -> float:
	return armor / (armor + 70.0 + 12.0 * level) if armor > 0.0 else 0.0
