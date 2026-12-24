class_name EnemyDefinition
extends ContentDefinition

enum Behavior { CHASE, KEEP_DISTANCE }

@export var behavior: Behavior = Behavior.CHASE
@export_range(1.0, 100000.0) var max_health: float = 20.0
@export_range(0.0, 1000.0) var move_speed: float = 95.0
@export_range(0.0, 1000.0) var contact_damage: float = 8.0
## Segundos entre danos por contato de um mesmo monstro.
@export_range(0.05, 10.0) var contact_interval: float = 0.8
@export_range(1.0, 80.0) var body_radius: float = 16.0
@export_range(0, 10000) var experience: int = 1
## Pontos do orçamento da wave que este monstro consome.
@export_range(1, 1000) var wave_cost: int = 2

## Categoria no bestiário.
@export var category_key: StringName = &""
## Carta ganha ao estudar este monstro.
@export var card: CardDefinition

@export_group("Ataque à distância")
@export_range(0.0, 2000.0) var shot_range: float = 0.0
## Recua se o jogador chegar mais perto do que isto.
@export_range(0.0, 2000.0) var retreat_range: float = 0.0
@export_range(0.0, 1000.0) var shot_damage: float = 0.0
@export_range(10.0, 2000.0) var shot_speed: float = 200.0
@export_range(0.1, 30.0) var shot_interval: float = 2.5
## Aviso visual antes de cada tiro.
@export_range(0.0, 5.0) var shot_windup: float = 0.5

@export_group("Resistências")
@export_range(0.0, 1.0) var physical_resistance: float = 0.0
@export_range(0.0, 1.0) var magic_resistance: float = 0.0
@export_range(0.0, 1.0) var knockback_resistance: float = 0.0

@export_group("Visual")
## Folha com duas linhas: animação e clarão de dano.
@export var texture: Texture2D
@export_range(1, 32) var frame_count: int = 6
@export_range(1.0, 30.0) var fps: float = 9.0


func get_resistance(type: DamageResolver.DamageType) -> float:
	return magic_resistance if type == DamageResolver.DamageType.MAGIC else physical_resistance


## Família de sons, tirada da categoria: demon, beast, slime... Bosses soam como pedra.
func get_sound_family() -> String:
	var family: String = String(category_key).trim_prefix("CATEGORY_MONSTER_").to_lower()
	return "construct" if family.is_empty() or family == "ancient" else family
