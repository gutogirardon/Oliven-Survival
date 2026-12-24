class_name WeaponDefinition
extends ContentDefinition
## Ataque automático: arma ou habilidade.

enum AttackKind {
	## Golpe em arco à frente.
	MELEE_ARC,
	## Projéteis que voam até o alvo.
	PROJECTILE,
	## Onda em volta do personagem.
	NOVA,
	## Área no chão que causa dano enquanto dura.
	ZONE,
	## Quedas do céu sobre monstros próximos.
	METEOR,
	## Explosão no lugar de cada monstro derrotado.
	ON_KILL,
}

@export var attack_kind: AttackKind = AttackKind.MELEE_ARC
## Habilidades usam redução de recarga em vez de velocidade de ataque.
@export var is_skill: bool = false
## O que as cartas modificadoras procuram: projectile, area, skill...
@export var tags: Array[StringName] = []
@export var damage_type: DamageResolver.DamageType = DamageResolver.DamageType.PHYSICAL
@export_range(0.0, 1000.0) var base_damage: float = 10.0
## Segundos entre ataques, antes dos bônus.
@export_range(0.05, 30.0) var interval: float = 1.0
## Distância máxima do alvo.
@export_range(1.0, 2000.0, 1.0, "suffix:px") var attack_range: float = 100.0
@export_range(0.0, 1000.0) var knockback: float = 60.0
@export var color: Color = Color.WHITE
@export var attack_sound: StringName = &""

@export_group("Controle")
@export_range(0.0, 10.0, 0.1, "suffix:s") var stun_time: float = 0.0
## 0,5 = metade da velocidade.
@export_range(0.0, 0.95) var slow: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var slow_time: float = 0.0

@export_group("Golpe em arco")
@export_range(10.0, 360.0, 1.0, "suffix:°") var arc_degrees: float = 120.0

@export_group("Projétil")
@export_range(50.0, 2000.0, 1.0, "suffix:px/s") var projectile_speed: float = 450.0
@export_range(1.0, 60.0) var projectile_radius: float = 8.0
@export_range(1, 20) var projectile_count: int = 1
## Quantos monstros atravessa além do primeiro.
@export_range(0, 50) var pierce: int = 0
## 0 = não explode.
@export_range(0.0, 500.0) var explosion_radius: float = 0.0

## Desenho próprio, no lugar do projétil colorido.
@export var projectile_texture: Texture2D

@export_group("Onda e área")
@export_range(0.0, 1000.0, 1.0, "suffix:px") var radius: float = 0.0
@export_range(0.0, 60.0, 0.1, "suffix:s") var duration: float = 0.0
@export_range(0.05, 10.0, 0.05, "suffix:s") var tick_interval: float = 0.5
