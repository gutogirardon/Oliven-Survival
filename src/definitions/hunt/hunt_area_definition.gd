class_name HuntAreaDefinition
extends ArenaDefinition
## Área de caça: mapa permanente, sem waves nem tempo, com um ou mais andares.

## Nível dos monstros em cada andar; o tamanho define quantos andares há.
@export var floor_levels: PackedInt32Array = PackedInt32Array([1])
@export var monsters: Array[EnemyDefinition] = []
@export var monster_weights: PackedFloat32Array = PackedFloat32Array()
@export var loot: LootProfile
@export var specialty_key: StringName = &""
## Conquista de história que abre a área. Vazio: sempre aberta.
@export var required_quest: StringName = &""

@export_group("Mapa")
@export var tiles: Texture2D
@export var props: Array[MapPropDefinition] = []
@export var map_seed: int = 1
@export var map_size: Vector2i = Vector2i(66, 44)
@export_range(0, 200) var prop_count: int = 70
## Blocos de parede no meio do mapa.
@export_range(0, 60) var wall_blocks: int = 10

@export_group("World boss")
@export var world_boss: BossDefinition
## Abates nesta área até ele despertar.
@export_range(1, 10000) var boss_kills: int = 200
@export var boss_item: ItemDefinition
@export_range(0.0, 1.0) var boss_item_chance: float = 0.2


func get_level(floor_number: int) -> int:
	return floor_levels[clampi(floor_number, 1, floor_levels.size()) - 1]


func get_boss_charge_stat() -> StringName:
	return StringName("charge_%s" % id)


func get_depth_stat() -> StringName:
	return StringName("depth_%s" % id)
