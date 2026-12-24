class_name ChargeAbility
extends BossAbility
## Investida em linha reta. Se bater em um obstáculo, o boss fica atordoado.

@export_range(100.0, 2000.0, 1.0, "suffix:px/s") var speed: float = 640.0
@export_range(50.0, 2000.0, 1.0, "suffix:px") var distance: float = 600.0
@export_range(20.0, 300.0, 1.0, "suffix:px") var width: float = 86.0
## Investidas seguidas, cada uma com seu aviso.
@export_range(1, 6) var repeats: int = 1
@export_range(0.0, 5.0, 0.1, "suffix:s") var stun_time: float = 1.8
