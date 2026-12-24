class_name MapPropDefinition
extends Resource
## Objeto de cenário dos mapas de caça: imagem e base sólida.

@export var texture: Texture2D
@export_range(0.05, 2.0) var scale: float = 0.5
## Base sólida: meia largura do miolo e raio das pontas.
@export_range(0.0, 200.0) var half_width: float = 0.0
@export_range(4.0, 80.0) var radius: float = 17.0
## Pixels da imagem abaixo do ponto de apoio.
@export_range(0.0, 80.0) var foot_margin: float = 12.0
## Alto o bastante para esconder o personagem: fica translúcido.
@export var is_tall: bool = false
@export_range(0.0, 10.0) var weight: float = 1.0
