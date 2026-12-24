class_name ArenaDefinition
extends ContentDefinition
## Um mapa: cenário, waves, clima e som. Cena e áudio são caminhos para
## carregar só o mapa escolhido, e não todos ao abrir o jogo.

enum Atmosphere { NONE, LEAVES, FIREFLIES, EMBERS, DUST, SNOW }

@export var sort_order: int = 0
@export_range(1, 3) var difficulty: int = 1
## Menor nível de masmorra deste mapa.
@export_range(1, 200) var base_level: int = 1
@export_file("*.tscn") var scene: String = ""
@export var wave_rules: WaveRules
@export var thumbnail: Texture2D

@export_group("Clima")
@export var tint: Color = Color.WHITE
@export var atmosphere: Atmosphere = Atmosphere.NONE
@export_file("*.ogg") var music: String = ""
@export_file("*.ogg") var ambience: String = ""
@export var step_sound: StringName = &"step_stone"
## Barulhos soltos que surgem em volta de vez em quando.
@export var ambient_sounds: Array[StringName] = []
## Para sessões longas: a música sai e volta, deixando o ambiente aparecer.
@export var music_breathes: bool = false
