class_name ObjectiveDefinition
extends ContentDefinition
## Objetivo de uma wave. Quem executa são as WaveObjective.

enum Kind {
	EXTERMINATE, SURVIVE, HUNT, PROTECT, PURIFY, TREASURE, AMBUSH, CURSE, MINIBOSS, BOSS,
}

@export var kind: Kind = Kind.EXTERMINATE
@export_range(1, 10) var min_wave: int = 1
## 0 = nunca sorteado: miniboss e boss têm wave própria.
@export_range(0.0, 100.0) var weight: float = 1.0
@export_range(0.0, 300.0, 1.0, "suffix:s") var duration: float = 0.0
## Alvos: abates, baús, áreas.
@export_range(0, 200) var count: int = 0
## Tamanho da horda em relação ao orçamento da wave.
@export_range(0.0, 3.0, 0.05) var horde: float = 1.0
## Itens e cartas garantidos ao cumprir.
@export_range(0, 10) var reward_rolls: int = 1
@export var color: Color = Color(0.95, 0.82, 0.42)
@export var icon: Texture2D
