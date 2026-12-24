class_name ClassDefinition
extends ContentDefinition
## Classe escolhida na criação do personagem.

@export var sort_order: int = 0
@export var color: Color = Color.WHITE
## Quatro quadros lado a lado, para a tela de escolha.
@export var portrait: Texture2D
## Folha e arma usadas na partida; só as da classe escolhida são carregadas.
@export_file("*.png") var run_sheet: String = ""
@export_file("*.png") var run_weapon: String = ""
@export var starting_weapon: WeaponDefinition
@export var starting_cards: Array[CardDefinition] = []
