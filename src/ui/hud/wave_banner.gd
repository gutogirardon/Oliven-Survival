class_name WaveBanner
extends Label
## Anuncia a wave e seu molde no início dela.


var _fade: Tween

@onready var _detail: Label = %BannerDetail


func announce(plan: WavePlan) -> void:
	show_text(tr(&"HUD_WAVE_TITLE").format({"number": plan.number, "name": tr(plan.objective.name_key)}), 2.2)
	_detail.text = plan.objective.description_key


func announce_boss(boss: BossDefinition) -> void:
	show_text(tr(boss.name_key), 2.6)
	_detail.text = boss.epithet_key


func set_detail(message: String) -> void:
	_detail.text = message


func show_text(message: String, duration: float = 1.4) -> void:
	text = message
	_detail.text = ""
	modulate.a = 0.0
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, ^"modulate:a", 1.0, 0.2)
	_fade.tween_property(self, ^"modulate:a", 0.0, 0.5).set_delay(duration)
