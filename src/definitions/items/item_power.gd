class_name ItemPower
extends Resource
## Efeito especial de um encantamento ou bônus de conjunto.

enum Special {
	NONE,
	## Um guardião espiritual acompanha e protege o personagem.
	GUARDIAN,
	## Absorve um golpe a cada tempo.
	BARRIER,
	## Volta à vida uma vez por partida.
	PHOENIX,
}

@export var effects: Array[StatEffect] = []
@export var attack: WeaponDefinition
@export var special: Special = Special.NONE
