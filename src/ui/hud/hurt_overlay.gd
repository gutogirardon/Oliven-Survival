class_name HurtOverlay
extends TextureRect
## Borda vermelha ao receber dano; com pouca vida, pulsa de leve.

const HIT_ALPHA: float = 0.6
const LOW_ALPHA: float = 0.24

var _hit: float = 0.0
var _time: float = 0.0
var _health: HealthComponent


func setup(health: HealthComponent) -> void:
	_health = health
	health.damaged.connect(func(_amount: float) -> void: _hit = HIT_ALPHA)


func _process(delta: float) -> void:
	_time += delta
	_hit = move_toward(_hit, 0.0, delta * 2.2)
	var low: float = 0.0
	if _health.current <= _health.maximum * RunAudio.LOW_HEALTH_RATIO:
		low = LOW_ALPHA * (0.7 + 0.3 * sin(_time * TAU / RunAudio.HEARTBEAT_INTERVAL))
	modulate.a = maxf(_hit, low)
	# Invisível não custa preenchimento de tela no celular.
	visible = modulate.a > 0.005
