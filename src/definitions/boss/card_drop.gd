class_name CardDrop
extends Resource
## Uma carta que o boss pode deixar cair.

@export var card: CardDefinition
## Probabilidade a cada vitória. 0,25 = 25%.
@export_range(0.0, 1.0, 0.01) var chance: float = 0.1
