class_name RunEndPanel
extends Control
## Resultado da partida: experiência, itens, cartas, materiais e conquistas.

signal retry_requested
signal menu_requested
signal loot_shown(tier: int)

const SLOT_SCENE: PackedScene = preload("res://src/ui/items/item_slot.tscn")
const APPEAR_DELAY: float = 0.6
const LOOT_DELAY: float = 0.09

var _achievement_names: PackedStringArray = PackedStringArray()
var _achievement_coins: int = 0

@onready var _title: Label = %Title
@onready var _summary: Label = %Summary
@onready var _experience: Label = %ExperienceText
@onready var _bar: ProgressBar = %ExperienceBar
@onready var _loot: HFlowContainer = %LootRow
@onready var _note: Label = %LootNote
@onready var _earned: CostRow = %Earned
@onready var _unlocked: Label = %Unlocked
@onready var _retry: Button = %Retry
@onready var _menu: Button = %Menu


func _ready() -> void:
	_retry.pressed.connect(retry_requested.emit)
	_menu.pressed.connect(menu_requested.emit)


## Chamado antes de abrir, uma vez por conquista obtida nesta partida.
func add_achievement(achievement: AchievementDefinition) -> void:
	_achievement_names.append(tr(achievement.name_key))
	_achievement_coins += achievement.reward_coins
	_unlocked.text = tr(&"RUN_ACHIEVEMENTS").format({
		"names": ", ".join(_achievement_names), "coins": _achievement_coins,
	})
	_unlocked.show()


func open(result: RunResult, experience: ExperienceTrack) -> void:
	_title.text = tr(&"RUN_VICTORY") if result.is_victory else tr(&"RUN_DEFEAT")
	_retry.text = &"HUNT_RETRY" if result.is_hunt else &"RUN_RETRY"
	_summary.text = tr(&"HUNT_SUMMARY" if result.is_hunt else &"RUN_SUMMARY").format({
		"area": tr(ContentDB.get_hunt(result.arena_id).name_key) if result.is_hunt else "",
		"floor": result.floor_number,
		"dungeon": result.dungeon_level,
		"wave": result.wave,
		"time": "%d:%02d" % [floori(result.seconds / 60.0), result.seconds % 60],
		"kills": result.kills,
		"damage": MonumentPanel.format_number(result.damage),
	})
	_experience.text = tr(&"RUN_EXPERIENCE").format({"amount": result.experience, "level": experience.level})
	_bar.max_value = experience.get_required()
	_bar.value = experience.current
	var earned: Dictionary[StringName, int] = {}
	if result.coins > 0:
		earned[&"coins"] = result.coins
	earned.merge(result.materials)
	_earned.show_amounts(earned)
	_note.text = _describe_loot(result)
	# O atraso evita acionar um botão com o toque que estava movendo o personagem.
	await get_tree().create_timer(APPEAR_DELAY).timeout
	show()
	_retry.grab_focus()
	await _reveal(result)


func _describe_loot(result: RunResult) -> String:
	if result.items.is_empty() and result.cards.is_empty():
		return tr(&"LOOT_NONE")
	var parts: PackedStringArray = PackedStringArray()
	parts.append(tr(&"LOOT_COUNT").format({"items": result.items.size(), "cards": result.cards.size()}))
	if not result.new_cards.is_empty():
		var names: PackedStringArray = PackedStringArray()
		for card_id: StringName in result.new_cards:
			names.append(tr(ContentDB.get_card(card_id).name_key))
		parts.append(tr(&"LOOT_NEW_CARDS").format({"names": ", ".join(names)}))
	if result.recycled > 0:
		parts.append(tr(&"LOOT_RECYCLED").format({"count": result.recycled}))
	return " ".join(parts)


## Cartas primeiro, depois itens do mais raro ao mais comum.
func _reveal(result: RunResult) -> void:
	for card_id: StringName in result.cards:
		var card: CardDefinition = ContentDB.get_card(card_id)
		var view: ItemSlot = _add_slot()
		view.show_card(card, tr(&"LOOT_NEW") if card_id in result.new_cards else tr(&"LOOT_COPY"))
		_pop(view, card.rarity + 2)
		await get_tree().create_timer(LOOT_DELAY).timeout
	var items: Array[ItemData] = result.items.duplicate()
	items.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		return ContentDB.items.get_score(a) + a.rarity * 1000.0 > ContentDB.items.get_score(b) + b.rarity * 1000.0
	)
	for item: ItemData in items:
		var view: ItemSlot = _add_slot()
		view.show_item(item)
		view.tooltip_text = ItemText.get_title(item)
		_pop(view, item.rarity)
		await get_tree().create_timer(LOOT_DELAY).timeout


func _add_slot() -> ItemSlot:
	var view: ItemSlot = SLOT_SCENE.instantiate() as ItemSlot
	view.focus_mode = Control.FOCUS_NONE
	_loot.add_child(view)
	return view


func _pop(view: ItemSlot, tier: int) -> void:
	view.pivot_offset = view.custom_minimum_size / 2.0
	view.scale = Vector2.ZERO
	view.create_tween().tween_property(view, ^"scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if tier >= ItemRarityTable.Rarity.EPIC:
		loot_shown.emit(tier)
