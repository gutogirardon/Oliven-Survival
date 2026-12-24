extends GutTest
## Vila: andar, abrir cada lugar, comprar, montar deck e partir.

const VILLAGE_SCENE: PackedScene = preload("res://src/village/village.tscn")
const RUN_SCENE: PackedScene = preload("res://src/run/run.tscn")
const ROOT: String = "user://test_village"
const Place = InteractionPoint.Place

var _village: Village
var _real_repository: CharacterRepository


func before_all() -> void:
	_real_repository = App.character_repository


func before_each() -> void:
	_erase(ROOT)
	App.character_repository = LocalCharacterRepository.new(ROOT)
	await App.start_session()
	await App.create_character(0, "Mira", &"knight")
	App.character = App.characters[0]
	_village = VILLAGE_SCENE.instantiate() as Village
	add_child_autofree(_village)
	await wait_physics_frames(3)


func after_each() -> void:
	Input.action_release(&"move_up")


func after_all() -> void:
	_erase(ROOT)
	App.end_session()
	App.character_repository = _real_repository
	get_tree().paused = false


func test_hero_walks_and_buildings_block() -> void:
	var start: Vector2 = _village.hero.global_position
	Input.action_press(&"move_up")
	await wait_physics_frames(120)
	Input.action_release(&"move_up")
	assert_lt(_village.hero.global_position.y, start.y - 40.0)
	assert_gt(_village.hero.global_position.y, 886.0, "a árvore da praça barra a passagem")


func test_every_place_can_be_reached_and_opens_its_panel() -> void:
	var paths: Dictionary[Place, NodePath] = {
		Place.LIBRARY: ^"%LibraryPanel", Place.MERCHANT: ^"%MerchantPanel",
		Place.MONUMENT: ^"%MonumentPanel", Place.PORTAL: ^"%PortalPanel", Place.FORGE: ^"%ForgePanel", Place.HUNT: ^"%HuntPanel",
	}
	for place: Place in paths:
		await _go_to(place)
		assert_true((_village.get_node("%Prompt") as Control).visible, str(place))
		_village.interact()
		var panel: VillagePanel = _village.get_node(paths[place]) as VillagePanel
		assert_eq(_village.get_open_panel(), panel)
		assert_true(panel.visible)
		assert_false(_village.hero.is_physics_processing(), "não anda com a tela aberta")
		panel.go_back()
		assert_null(_village.get_open_panel())
		assert_true(_village.hero.is_physics_processing())


func test_places_are_free_of_obstacles_and_connected_to_the_plaza() -> void:
	# Uma varredura a partir da praça precisa alcançar todos os lugares.
	var space: PhysicsDirectSpaceState2D = _village.get_world_2d().direct_space_state
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 15.0
	query.shape = circle
	query.collision_mask = 1
	var step: int = 25
	var origin: Vector2i = Vector2i(1200 / step, 1010 / step)
	var seen: Dictionary[Vector2i, bool] = {origin: true}
	var queue: Array[Vector2i] = [origin]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + offset
			if seen.has(next):
				continue
			query.transform = Transform2D(0.0, Vector2(next * step) + Vector2(0, -6))
			if space.intersect_shape(query, 1).is_empty():
				seen[next] = true
				queue.append(next)
	assert_lt(seen.size(), 7000, "a vila é fechada")
	for point: Node in get_tree().get_nodes_in_group(&"interaction"):
		var place: Vector2i = Vector2i(((point as Node2D).global_position / step).round())
		assert_true(seen.has(place), "%s em %s" % [point.name, place])


func test_merchant_buys_and_sells_only_gear() -> void:
	App.character.coins = 100
	await _go_to(Place.MERCHANT)
	_village.interact()
	await wait_physics_frames(2)
	var panel: MerchantPanel = _village.get_node("%MerchantPanel") as MerchantPanel
	assert_null(panel.get_node_or_null("%Browser"), "nada de cartas aqui")
	assert_eq(panel.get_node("%ShopGrid").get_child_count(), 8)
	var item: ItemData = panel.chosen
	(panel.get_node("%TradeAction") as Button).pressed.emit()
	await wait_physics_frames(2)
	assert_has(App.character.inventory, item)
	assert_eq(panel.get_node("%ShopGrid").get_child_count(), 7)
	assert_eq((_village.get_node("%HudCoins") as Label).text, str(App.character.coins))
	var coins: int = App.character.coins
	panel.set_selling(true)
	panel.choose(item)
	(panel.get_node("%TradeAction") as Button).pressed.emit()
	await wait_physics_frames(2)
	assert_eq(App.character.coins, coins + ContentDB.items.shop.get_sell_value(item))
	assert_true(App.character.inventory.is_empty())


func test_library_breaks_cards_and_asks_first() -> void:
	App.character.collection[&"fireball"] = 1
	await _go_to(Place.LIBRARY)
	_village.interact()
	var panel: LibraryPanel = _village.get_node("%LibraryPanel") as LibraryPanel
	(panel.get_node("%Browser") as CardBrowser).choose(ContentDB.get_card(&"sword"))
	(panel.get_node("%BreakCard") as Button).pressed.emit()
	var dialog: AskDialog = panel.get_node("%AskDialog") as AskDialog
	assert_true(dialog.visible)
	assert_string_contains((dialog.get_node("%Question") as Label).text, App.character.decks[0].name)
	panel.go_back()
	assert_true(App.character.collection.has(&"sword"), "voltar só cancela")
	assert_true(panel.visible)
	(panel.get_node("%BreakCard") as Button).pressed.emit()
	(dialog.get_node("%Confirm") as Button).pressed.emit()
	await wait_physics_frames(2)
	assert_false(App.character.collection.has(&"sword"))


func test_library_filters_search_and_edits_the_deck() -> void:
	await _go_to(Place.LIBRARY)
	_village.interact()
	var panel: LibraryPanel = _village.get_node("%LibraryPanel") as LibraryPanel
	var browser: CardBrowser = panel.get_node("%Browser") as CardBrowser
	assert_eq(browser.get_visible_cards().size(), ContentDB.get_all_cards().size())
	TranslationServer.set_locale("pt_BR")
	(browser.get_node("%Search") as LineEdit).text = "regeneracao"
	browser.refresh()
	assert_eq(browser.get_visible_cards().size(), 1, "busca sem acento")
	TranslationServer.set_locale(OS.get_locale())
	browser.reset_search()
	(panel.get_node("%OnlyDeck") as Button).button_pressed = true
	assert_eq(browser.get_visible_cards().size(), 12)
	browser.choose(ContentDB.get_card(&"sword"))
	(panel.get_node("%ToggleCard") as Button).pressed.emit()
	await wait_physics_frames(2)
	assert_eq(App.character.decks[0].card_ids.size(), 11)
	assert_true(App.is_active_deck_ready(), "não há mais mínimo de 12")
	App.character.decks[0].card_ids.clear()
	panel.close()
	await _go_to(Place.PORTAL)
	_village.interact()
	assert_true((_village.get_node("%PortalPanel").get_node("%StartRun") as Button).disabled)


func test_every_card_explains_its_levels() -> void:
	await _go_to(Place.LIBRARY)
	_village.interact()
	var panel: LibraryPanel = _village.get_node("%LibraryPanel") as LibraryPanel
	for card: CardDefinition in ContentDB.get_all_cards():
		(panel.get_node("%Browser") as CardBrowser).choose(card)
		var rows: int = panel.get_node("%Detail").get_node("%Levels").get_child_count()
		assert_gt(rows, 0, card.id)
		assert_eq(rows, card.max_level if card.max_level > 0 else 6, card.id)


func test_progress_survives_a_new_login() -> void:
	App.character.coins = 200
	App.character.collection[&"fireball"] = 1
	await App.progress.create_deck(App.character, "Fogo")
	App.end_session()
	await App.start_session()
	assert_true(App.characters[0].collection.has(&"fireball"))
	assert_eq(App.characters[0].get_active_deck().name, "Fogo")
	App.character = App.characters[0]


func test_run_uses_the_active_deck_and_pays_at_the_end() -> void:
	for item: ItemData in App.character.get_worn_items():
		item.affixes.clear()
	App.prepare_run(&"grove", 4)
	assert_eq(App.run_config.build.cards.size(), 12)
	assert_eq(App.run_config.build.items.size(), 2)
	assert_eq(App.run_config.arena_id, &"grove")
	assert_eq(App.run_config.class_id, &"knight")
	_village.free()
	var run: RunController = RUN_SCENE.instantiate() as RunController
	add_child_autofree(run)
	await wait_physics_frames(3)
	run.state.wave = 4
	run.state.kills = 57
	var coins: int = App.character.coins
	run.player.health.died.emit()
	await wait_seconds(1.0)
	# (3 waves x 7 + 5) x 1,25 x 1,24 (nível 4) = 41, mais 10 da primeira partida.
	assert_eq(App.character.coins, coins + 51)
	assert_eq(App.character.get_metric(&"runs"), 1)
	assert_true((run.get_node("%RunEndPanel") as Control).visible)
	assert_true((run.get_node("%RunEndPanel").get_node("%Unlocked") as Control).visible)


func test_boss_shortcut_follows_the_flag() -> void:
	var original: bool = ContentDB.dev_options.boss_shortcut
	for enabled: bool in [true, false]:
		ContentDB.dev_options.boss_shortcut = enabled
		var panel: PortalPanel = (load("res://src/ui/village/portal_panel.tscn") as PackedScene).instantiate() as PortalPanel
		add_child_autofree(panel)
		assert_eq((panel.get_node("%StartBoss") as Control).visible, enabled)
	ContentDB.dev_options.boss_shortcut = original


func test_boss_shortcut_starts_at_the_boss() -> void:
	_village.free()
	for arena: ArenaDefinition in ContentDB.get_all_arenas():
		App.prepare_run(arena.id, arena.base_level, true)
		var run: RunController = RUN_SCENE.instantiate() as RunController
		add_child(run)
		for _index: int in 420:
			if run.enemies.boss != null:
				break
			await wait_physics_frames(1)
		assert_not_null(run.enemies.boss, arena.id)
		assert_eq(run.enemies.boss.boss, arena.wave_rules.boss)
		run.free()


func _go_to(place: Place) -> void:
	for point: Node in get_tree().get_nodes_in_group(&"interaction"):
		if (point as InteractionPoint).place == place:
			_village.hero.global_position = (point as Node2D).global_position
	await wait_physics_frames(4)


func _erase(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for folder: String in DirAccess.get_directories_at(path):
		_erase(path.path_join(folder))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
