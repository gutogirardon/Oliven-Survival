class_name BossPhase
extends Resource
## Comportamento do boss a partir de uma fração da vida.

## 1 = desde o início; 0,66 = ao cair para 66% da vida.
@export_range(0.01, 1.0) var from_health: float = 1.0
@export_range(0.1, 5.0) var speed_multiplier: float = 1.0
## Descanso entre um golpe e outro, andando atrás do jogador.
@export_range(0.0, 10.0, 0.05, "suffix:s") var pause: float = 1.4
## Usa o visual enfurecido.
@export var is_enraged: bool = false
@export var abilities: Array[BossAbility] = []
