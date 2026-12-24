class_name TutorialStep
extends Resource
## Um passo do tutorial. A ordem e os textos estão em data/tutorial/steps.tres.

enum Where { VILLAGE, HUNT }
## Como o passo termina.
enum Goal { NEXT, MOVE, OPEN_PLACE, ACCEPT_QUEST, DEPART, KILL, PICK_UP }

@export var where: Where = Where.VILLAGE
@export var goal: Goal = Goal.NEXT
@export var title_key: StringName = &""
@export var text_key: StringName = &""
## Versão do texto para telas de toque. Vazio: a mesma.
@export var touch_text_key: StringName = &""
## Lugar da vila mostrado; -1 = nenhum.
@export var place: int = -1
## Controles destacados quando visíveis; vale o primeiro. A partir da raiz da cena.
@export var controls: Array[NodePath] = []
@export_range(1, 100) var count: int = 1
