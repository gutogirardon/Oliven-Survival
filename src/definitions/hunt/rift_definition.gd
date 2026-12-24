class_name RiftDefinition
extends ContentDefinition
## Fenda: mapa curto com uma regra própria.

@export var color: Color = Color.WHITE
@export_range(30.0, 600.0, 1.0, "suffix:s") var duration: float = 180.0
## Multiplica o que a área já dá.
@export var loot: LootProfile
@export_range(0.5, 4.0) var enemy_speed: float = 1.0
@export_range(0.5, 4.0) var enemy_health: float = 1.0
@export var is_dark: bool = false
## Ganha habilidades sorteadas enquanto estiver dentro.
@export_range(0, 5) var random_skills: int = 0
