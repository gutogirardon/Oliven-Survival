class_name LootRules
extends Resource
## Chances de queda. A raridade é sorteada depois, por ItemRarityTable.

enum Source { NORMAL, ELITE, MINIBOSS, BOSS, OBJECTIVE }

## Por origem, na ordem de Source. Acima de 1 garante: 2,5 = dois itens e 50% de um terceiro.
@export var item_chance: PackedFloat32Array = PackedFloat32Array([0.022, 0.35, 2.0, 3.0, 0.6])
@export var card_chance: PackedFloat32Array = PackedFloat32Array([0.0025, 0.08, 0.35, 0.6, 0.12])
@export var material_chance: PackedFloat32Array = PackedFloat32Array([0.03, 0.5, 2.0, 3.0, 1.0])
## Multiplica as chances de raro em diante.
@export var luck: PackedFloat32Array = PackedFloat32Array([1.0, 2.2, 3.0, 5.0, 1.6])
## Itens caem até este tanto acima do nível da masmorra.
@export_range(0, 10) var level_spread: int = 2
