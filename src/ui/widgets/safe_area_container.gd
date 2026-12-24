class_name SafeAreaContainer
extends MarginContainer
## Afasta o conteúdo de recortes e bordas arredondadas da tela.

@export var minimum_margin: int = 24


func _ready() -> void:
	get_viewport().size_changed.connect(_update_margins)
	_update_margins()


func _update_margins() -> void:
	var margins: Vector4 = Vector4.ZERO
	if OS.has_feature("mobile"):
		var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
		var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
		var ratio: Vector2 = get_viewport_rect().size / window_size
		margins = Vector4(
			safe.position.x * ratio.x,
			safe.position.y * ratio.y,
			(window_size.x - safe.end.x) * ratio.x,
			(window_size.y - safe.end.y) * ratio.y
		)
	add_theme_constant_override(&"margin_left", maxi(minimum_margin, int(margins.x)))
	add_theme_constant_override(&"margin_top", maxi(minimum_margin, int(margins.y)))
	add_theme_constant_override(&"margin_right", maxi(minimum_margin, int(margins.z)))
	add_theme_constant_override(&"margin_bottom", maxi(minimum_margin, int(margins.w)))
