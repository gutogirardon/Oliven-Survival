class_name LootManager
extends Node2D
## Tudo o que cai no chão: itens, cartas, materiais. O personagem só precisa
## passar perto; no fim da wave, o que sobrou vem até ele.

signal dropped(drop: Drop)
signal collected(drop: Drop)

enum Kind { ITEM, CARD, MATERIAL, QUEST }

const MAGNET_RADIUS: float = 105.0
const COLLECT_RADIUS: float = 24.0
const PULL_SPEED: float = 620.0
## Parte das cartas que sai da lista do lugar.
const FAVORED_SHARE: float = 0.5
const HOP_TIME: float = 0.45
const ICON_SIZE: float = 40.0
const MATERIAL_ICONS: Dictionary[StringName, Texture2D] = {
	&"scrap": preload("res://assets/items/mat_scrap.png"),
	&"essence": preload("res://assets/items/mat_essence.png"),
	&"core": preload("res://assets/items/mat_core.png"),
	&"coins": preload("res://assets/village/olive.png"),
}
const MATERIAL_COLORS: Dictionary[StringName, Color] = {
	&"scrap": Color(0.74, 0.8, 0.82), &"essence": Color(0.5, 0.78, 1.0), &"core": Color(1.0, 0.72, 0.3),
	&"coins": Color(1.0, 0.84, 0.35),
}

class Drop:
	var kind: Kind
	var item: ItemData
	var card: CardDefinition
	var material: StringName
	var amount: int = 1
	var quest: QuestDefinition
	var icon: Texture2D
	var color: Color
	## 0 a 5; define o brilho e o som.
	var tier: int = 0
	var from: Vector2
	var position: Vector2
	var age: float = 0.0
	var is_pulled: bool = false

var drops: Array[Drop] = []

var _run: RunController
var _rng: RandomNumberGenerator
var _rules: LootRules


func setup(run: RunController, rules: LootRules) -> void:
	_run = run
	_rules = rules
	_rng = run.state.loot_rng


## Sorteia tudo o que uma origem deixa cair neste ponto.
func roll(source: LootRules.Source, point: Vector2) -> void:
	var multiplier: float = ContentDB.dev_options.loot_multiplier
	var items: float = _rules.item_chance[source] * multiplier
	var cards: float = _rules.card_chance[source] * multiplier
	var materials: float = _rules.material_chance[source] * multiplier
	for profile: LootProfile in _run.get_loot_profiles():
		items *= profile.items
		cards *= profile.cards
		materials *= profile.materials
	for _index: int in _count(items):
		_drop_item(source, point)
	for _index: int in _count(cards):
		drop_card(_pick_card(), point)
	for _index: int in _count(materials):
		_drop_material(source, point)
	_roll_coins(source, point)


## Só as áreas de caça deixam olivas no chão; as masmorras pagam no fim.
func _roll_coins(source: LootRules.Source, point: Vector2) -> void:
	var chance: float = 0.0
	var amount: float = 0.0
	for profile: LootProfile in _run.get_loot_profiles():
		chance += profile.coin_chance
		amount += profile.coin_amount
	if chance <= 0.0 or (source == LootRules.Source.NORMAL and _rng.randf() >= chance):
		return
	var drop: Drop = _add(Kind.MATERIAL, point)
	drop.material = &"coins"
	drop.amount = maxi(1, roundi(
		amount * _rng.randf_range(0.6, 1.4) * (1.0 if source == LootRules.Source.NORMAL else 6.0)
		* DungeonScaling.get_reward(_run.config.dungeon_level, ContentDB.rules) * _run.player.stats.get_value(StatBlock.Stat.COIN_GAIN)
	))
	drop.icon = MATERIAL_ICONS[&"coins"]
	drop.color = MATERIAL_COLORS[&"coins"]
	dropped.emit(drop)


func drop_quest(quest: QuestDefinition, point: Vector2) -> void:
	var drop: Drop = _add(Kind.QUEST, point)
	drop.quest = quest
	drop.icon = quest.collect_icon
	drop.color = Color(1.0, 0.92, 0.6)
	dropped.emit(drop)


func drop_card(card: CardDefinition, point: Vector2) -> void:
	if card == null:
		return
	var drop: Drop = _add(Kind.CARD, point)
	drop.card = card
	drop.icon = card.icon
	drop.color = ContentDB.rarities.get_color(card.rarity)
	drop.tier = card.rarity + 2
	dropped.emit(drop)


## Puxa tudo para o personagem.
func pull_all() -> void:
	for drop: Drop in drops:
		drop.is_pulled = true


## Recolhe na hora: a partida acabou.
func collect_all() -> void:
	for drop: Drop in drops.duplicate():
		_collect(drop)


func _count(chance: float) -> int:
	var whole: int = floori(chance)
	return whole + int(_rng.randf() < chance - whole)


func _drop_item(source: LootRules.Source, point: Vector2) -> void:
	var request: ItemRoller.Request = ItemRoller.Request.new()
	request.level = _run.config.dungeon_level + _rng.randi_range(0, _rules.level_spread)
	request.class_id = _run.config.class_id
	request.arena_id = _run.config.arena_id
	request.luck = _rules.luck[source] * _run.player.stats.get_value(StatBlock.Stat.LOOT_LUCK) * _run.get_wave_luck()
	for profile: LootProfile in _run.get_loot_profiles():
		request.luck *= profile.luck
		if not profile.set_arena_id.is_empty():
			request.arena_id = profile.set_arena_id
	drop_item(ItemRoller.roll(ContentDB.items, request, _rng), point)


func drop_item(item: ItemData, point: Vector2) -> void:
	if item == null:
		return
	var drop: Drop = _add(Kind.ITEM, point)
	drop.item = item
	drop.icon = ContentDB.items.get_base(item).icon
	drop.color = ContentDB.items.rarities.get_color(item.rarity)
	drop.tier = item.rarity
	dropped.emit(drop)


func _drop_material(source: LootRules.Source, point: Vector2) -> void:
	var drop: Drop = _add(Kind.MATERIAL, point)
	var roll_value: float = _rng.randf() / _rules.luck[source]
	drop.material = &"core" if roll_value < 0.008 else &"essence" if roll_value < 0.16 else &"scrap"
	drop.icon = MATERIAL_ICONS[drop.material]
	drop.color = MATERIAL_COLORS[drop.material]
	drop.tier = 0
	dropped.emit(drop)


## Cartas de boss nunca vêm por aqui: só do próprio boss.
func _pick_card() -> CardDefinition:
	for profile: LootProfile in _run.get_loot_profiles():
		if not profile.favored_cards.is_empty() and _rng.randf() < FAVORED_SHARE:
			return profile.favored_cards[_rng.randi() % profile.favored_cards.size()]
	var options: Array[CardDefinition] = ContentDB.get_all_cards().filter(
		func(card: CardDefinition) -> bool: return not card.is_exclusive
	)
	return CardDraw.draw(options, 1, ContentDB.rarities, _rng)[0]


func _add(kind: Kind, point: Vector2) -> Drop:
	var drop: Drop = Drop.new()
	drop.kind = kind
	drop.from = point
	var area: Rect2 = _run.arena.get_walkable_area().grow(-24.0)
	var spread: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(24.0, 78.0)
	drop.position = (point + spread).clamp(area.position, area.end)
	drops.append(drop)
	return drop


func _physics_process(delta: float) -> void:
	if drops.is_empty():
		return
	var target: Vector2 = _run.player.position
	for index: int in range(drops.size() - 1, -1, -1):
		var drop: Drop = drops[index]
		drop.age += delta
		if drop.age < HOP_TIME or _run.player.health.is_dead:
			continue
		var distance: float = drop.position.distance_to(target)
		if distance < MAGNET_RADIUS:
			drop.is_pulled = true
		if drop.is_pulled:
			drop.position = drop.position.move_toward(target, PULL_SPEED * delta)
		if distance < COLLECT_RADIUS:
			_collect(drop)


func _collect(drop: Drop) -> void:
	drops.erase(drop)
	match drop.kind:
		Kind.ITEM:
			_run.state.found_items.append(drop.item)
		Kind.CARD:
			_run.state.found_cards.append(drop.card.id)
		Kind.MATERIAL:
			_run.state.found_materials[drop.material] = _run.state.found_materials.get(drop.material, 0) + drop.amount
	collected.emit(drop)


func _process(_delta: float) -> void:
	if not drops.is_empty() or visible:
		queue_redraw()
	visible = not drops.is_empty()


func _draw() -> void:
	for drop: Drop in drops:
		var hop: float = clampf(drop.age / HOP_TIME, 0.0, 1.0)
		var ground: Vector2 = drop.from.lerp(drop.position, hop) if hop < 1.0 else drop.position
		var lift: float = 46.0 * sin(hop * PI) + 4.0 * sin(drop.age * 3.0)
		draw_set_transform(ground, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 17.0, Color(0.0, 0.0, 0.0, 0.3))
		draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 28, Color(drop.color, 0.85), 2.5)
		draw_set_transform(Vector2.ZERO)
		# Raro em diante tem um facho de luz, visível de longe.
		if drop.tier >= ItemRarityTable.Rarity.RARE:
			var height: float = 60.0 + 34.0 * drop.tier
			var half: float = 5.0 + 2.0 * drop.tier
			var clear: Color = Color(drop.color, 0.0)
			var glow: Color = Color(drop.color, 0.5 + 0.12 * sin(drop.age * 4.0))
			draw_polygon(PackedVector2Array([
				ground + Vector2(-half, 0), ground + Vector2(half, 0),
				ground + Vector2(half * 0.5, -height), ground + Vector2(-half * 0.5, -height),
			]), PackedColorArray([glow, glow, clear, clear]))
		var size: Vector2 = Vector2.ONE * (ICON_SIZE if drop.kind != Kind.MATERIAL else ICON_SIZE * 0.66)
		draw_texture_rect(drop.icon, Rect2(ground - Vector2(size.x / 2.0, size.y * 0.8 + lift), size), false)
