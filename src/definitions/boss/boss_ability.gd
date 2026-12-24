@abstract
class_name BossAbility
extends Resource
## Um golpe de boss. Só dados: quem executa são as BossAction.

@export var id: StringName = &""
@export_range(0.0, 100.0) var weight: float = 1.0
## Segundos até poder repetir este golpe.
@export_range(0.0, 60.0, 0.1, "suffix:s") var cooldown: float = 4.0
## Só é escolhido com o jogador nesta faixa de distância.
@export_range(0.0, 3000.0, 1.0, "suffix:px") var min_range: float = 0.0
@export_range(0.0, 3000.0, 1.0, "suffix:px") var max_range: float = 3000.0
## Tempo de aviso antes do dano. Nunca muito curto: é o que torna o golpe justo.
@export_range(0.3, 5.0, 0.05, "suffix:s") var windup: float = 0.9
## Parado depois do golpe: a chance de contra-atacar.
@export_range(0.0, 5.0, 0.05, "suffix:s") var recovery: float = 0.5
@export_range(0.0, 1000.0) var damage: float = 15.0
