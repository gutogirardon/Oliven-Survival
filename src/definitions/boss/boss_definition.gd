class_name BossDefinition
extends EnemyDefinition
## Boss da última wave. Folhas e música são caminhos: só o da masmorra
## escolhida é carregado.

## Define o desenho dos golpes no chão e o som deles.
enum Style { STONE, ROOT, FIRE }

@export var epithet_key: StringName = &""
@export var style: Style = Style.STONE
## Cor de projéteis, ondas e da barra de vida.
@export var accent: Color = Color.WHITE
@export var portrait: Texture2D
## Cinco colunas por quatro linhas; ver Boss.
@export_file("*.webp") var sheet: String = ""
@export_file("*.webp") var rage_sheet: String = ""
@export_range(0.1, 2.0) var sprite_scale: float = 0.62
@export_file("*.ogg") var music: String = ""
@export var roar_sound: StringName = &""
## Em ordem, da vida cheia para a vazia.
@export var phases: Array[BossPhase] = []
@export var drops: Array[CardDrop] = []


func get_drop_chance(card_id: StringName) -> float:
	for drop: CardDrop in drops:
		if drop.card.id == card_id:
			return drop.chance
	return 0.0
