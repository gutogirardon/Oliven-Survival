class_name LootFeed
extends VBoxContainer
## Lista curta do que acabou de ser recolhido.

const MAX_LINES: int = 5
const TIME: float = 3.0


func setup(loot: LootManager) -> void:
	loot.collected.connect(_add)


func _add(drop: LootManager.Drop) -> void:
	while get_child_count() >= MAX_LINES:
		var oldest: Node = get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.text = _describe(drop)
	label.add_theme_color_override(&"font_color", drop.color)
	label.add_theme_color_override(&"font_outline_color", Color(0.06, 0.09, 0.1))
	label.add_theme_constant_override(&"outline_size", 7)
	label.add_theme_font_size_override(&"font_size", 21)
	row.add_child(label)
	var icon: TextureRect = TextureRect.new()
	icon.texture = drop.icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(34, 34)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(icon)
	add_child(row)
	var tween: Tween = row.create_tween()
	tween.tween_interval(TIME)
	tween.tween_property(row, ^"modulate:a", 0.0, 0.5)
	tween.tween_callback(row.queue_free)


func _describe(drop: LootManager.Drop) -> String:
	match drop.kind:
		LootManager.Kind.ITEM:
			return ItemText.get_title(drop.item)
		LootManager.Kind.CARD:
			return tr(&"LOOT_CARD").format({"name": tr(drop.card.name_key)})
		LootManager.Kind.QUEST:
			return tr(drop.quest.collect_name_key)
	var text: String = tr(ItemText.MATERIAL_KEYS[drop.material])
	return text if drop.amount == 1 else "%s +%d" % [text, drop.amount]
