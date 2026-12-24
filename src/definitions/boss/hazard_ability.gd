class_name HazardAbility
extends BossAbility
## Golpe em áreas do chão: pancadas, ondas, fendas, sopros e quedas.

enum Pattern {
	## Em volta do boss. Com radius_step, cada uma é maior que a anterior.
	SELF,
	## Onde o jogador está no momento de cada aviso.
	PLAYER,
	## Do boss para o jogador, abrindo em leque.
	AIMED,
	## Do boss, girando spin graus a cada uma.
	ROTATING,
}

@export var shape: HazardShape.Kind = HazardShape.Kind.CIRCLE
@export var pattern: Pattern = Pattern.SELF
@export_range(1, 40) var count: int = 1
## Intervalo entre uma área e a seguinte. 0 = todas juntas.
@export_range(0.0, 3.0, 0.01, "suffix:s") var stagger: float = 0.0

@export_group("Tamanho")
@export_range(0.0, 1000.0, 1.0, "suffix:px") var radius: float = 100.0
@export_range(0.0, 1000.0, 1.0, "suffix:px") var inner_radius: float = 0.0
@export_range(0.0, 500.0, 1.0, "suffix:px") var radius_step: float = 0.0
@export_range(0.0, 2000.0, 1.0, "suffix:px") var length: float = 400.0
@export_range(0.0, 500.0, 1.0, "suffix:px") var width: float = 60.0
@export_range(0.0, 360.0, 1.0, "suffix:°") var arc_degrees: float = 70.0

@export_group("Distribuição")
## Desvio aleatório em volta do jogador.
@export_range(0.0, 600.0, 1.0, "suffix:px") var scatter: float = 0.0
@export_range(0.0, 180.0, 0.5, "suffix:°") var fan_degrees: float = 25.0
@export_range(-180.0, 180.0, 0.5, "suffix:°") var spin_degrees: float = 30.0

@export_group("Efeito")
## Algo cai do alto no ponto avisado.
@export var falls: bool = false
## A área continua perigosa por este tempo.
@export_range(0.0, 20.0, 0.1, "suffix:s") var linger: float = 0.0
@export_range(0.0, 1000.0) var linger_damage: float = 0.0
