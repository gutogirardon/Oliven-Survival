class_name LootProfile
extends Resource
## O que um lugar tem de especial: multiplica as chances de LootRules.

@export_range(0.0, 20.0) var items: float = 1.0
@export_range(0.0, 20.0) var cards: float = 1.0
@export_range(0.0, 20.0) var materials: float = 1.0
## Chance de cada monstro deixar olivas, e quantas no nível 1.
@export_range(0.0, 1.0) var coin_chance: float = 0.0
@export_range(0, 100) var coin_amount: int = 2
## Multiplica as chances de raro em diante.
@export_range(0.1, 20.0) var luck: float = 1.0
@export_range(0.1, 10.0) var experience: float = 1.0
## Metade das cartas comuns daqui sai desta lista.
@export var favored_cards: Array[CardDefinition] = []
## Conjunto da masmorra que também cai aqui. Vazio: nenhum.
@export var set_arena_id: StringName = &""
