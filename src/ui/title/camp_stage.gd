class_name CampStage
extends Node2D
## Cenário do acampamento. A câmera vai do enquadramento do login (view = 0)
## ao da escolha de classe (view = 1), cobrindo a tela em qualquer proporção.

const ART_SIZE: Vector2 = Vector2(1920, 1080)
## Parte da ilustração que fica visível quando sobra largura ou altura no login.
const LOGIN_ALIGNMENT: Vector2 = Vector2(0.6, 0.75)
## Ponto da ilustração e onde ele aparece na tela durante a escolha.
const SELECTION_POINT: Vector2 = Vector2(1250, 835)
const SELECTION_ANCHOR: Vector2 = Vector2(0.5, 0.63)
const FIRE_FPS: float = 9.0

@export_range(0.0, 1.0) var view: float = 0.0:
	set(value):
		view = value
		_update_view()

var _time: float = 0.0

@onready var _fire: Sprite2D = %Fire
@onready var _glow: Sprite2D = %Glow
@onready var _embers: CPUParticles2D = %Embers


func _ready() -> void:
	get_viewport().size_changed.connect(_update_view)
	# is_node_ready() só vale depois do _ready.
	_update_view.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_fire.frame = int(_time * FIRE_FPS) % _fire.hframes
	# Soma de ondas sem período comum: tremula sem parecer repetida.
	var flicker: float = sin(_time * 7.3) * 0.5 + sin(_time * 11.9) * 0.3 + sin(_time * 3.1) * 0.2
	_glow.modulate.a = 0.62 + flicker * 0.07
	_glow.scale = Vector2(3.0, 2.1) * (1.0 + flicker * 0.02)


func _update_view() -> void:
	if not is_node_ready():
		return
	var screen: Vector2 = get_viewport_rect().size
	var cover: float = maxf(screen.x / ART_SIZE.x, screen.y / ART_SIZE.y)
	var login_position: Vector2 = (screen - ART_SIZE * cover) * LOGIN_ALIGNMENT
	var near: float = maxf(cover, 1.0)
	var near_position: Vector2 = (screen * SELECTION_ANCHOR - SELECTION_POINT * near).clamp(
		screen - ART_SIZE * near, Vector2.ZERO
	)
	scale = Vector2.ONE * lerpf(cover, near, view)
	position = login_position.lerp(near_position, view)
	# Na escolha fica só a luz: a chama apareceria atrás da cabeça de quem está no centro.
	_fire.modulate.a = 1.0 - smoothstep(0.35, 0.8, view)
	_embers.emitting = view < 0.5
