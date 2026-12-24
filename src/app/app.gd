extends Node
## Autoload. Cria os serviços e guarda a sessão atual.

signal session_started(account: AccountData)

var auth: AuthService
var character_repository: CharacterRepository
var account: AccountData
## Personagens da conta atual, em ordem de vaga.
var characters: Array[CharacterData] = []
## Personagem em jogo, na vila ou em uma partida.
var character: CharacterData
var progress: ProgressService
var items: ItemService
var quests: QuestService
## Configuração da próxima partida ou da partida em curso.
var run_config: RunConfig = RunConfig.new(&"knight")


func _ready() -> void:
	GameLanguage.load_saved()
	auth = DevAuthService.new()
	character_repository = LocalCharacterRepository.new()
	progress = ProgressService.new(_save_character, ContentDB.rules, ContentDB.get_all_achievements())
	items = ItemService.new(progress, ContentDB.items)
	quests = QuestService.new(progress, ContentDB.get_all_quests())


func start_session() -> void:
	account = await auth.sign_in()
	characters = await character_repository.load_all(account.id)
	for loaded: CharacterData in characters:
		# Personagens criados antes da vila recebem a coleção inicial.
		if _prepare(loaded):
			await _save_character(loaded)
	session_started.emit(account)


func end_session() -> void:
	account = null
	character = null
	characters = []


func get_character_in_slot(slot: int) -> CharacterData:
	for candidate: CharacterData in characters:
		if candidate.slot == slot:
			return candidate
	return null


## Só entra na lista depois de gravado.
func create_character(slot: int, character_name: String, class_id: StringName) -> Error:
	if slot < 0 or slot >= ContentDB.rules.character_slots or get_character_in_slot(slot) != null:
		return ERR_INVALID_PARAMETER
	var taken: Array[String] = get_character_names()
	if CharacterNameRules.check(character_name, taken) != CharacterNameRules.Problem.NONE:
		return ERR_INVALID_DATA
	var created: CharacterData = CharacterData.create(
		slot, CharacterNameRules.normalize(character_name), class_id
	)
	_prepare(created)
	var error: Error = await _save_character(created)
	if error == OK:
		characters.append(created)
	return error


func delete_character(target: CharacterData) -> Error:
	var error: Error = await character_repository.delete(account.id, target.id)
	if error == OK:
		characters.erase(target)
	return error


func get_character_names() -> Array[String]:
	var names: Array[String] = []
	for existing: CharacterData in characters:
		names.append(existing.name)
	return names


## Nível, equipamentos e cartas do personagem em jogo.
func create_build(target: CharacterData = character) -> CharacterBuild:
	var build: CharacterBuild = CharacterBuild.new()
	build.level = target.level
	build.experience = target.experience
	build.items = target.get_worn_items()
	var deck: DeckData = target.get_active_deck()
	if deck != null:
		for card_id: StringName in deck.card_ids:
			if ContentDB.get_card(card_id) != null and target.collection.has(card_id):
				build.cards[ContentDB.get_card(card_id)] = target.collection[card_id]
	return build


func is_active_deck_ready() -> bool:
	var deck: DeckData = character.get_active_deck() if character != null else null
	return deck != null and progress.check_deck(character, deck) == DeckRules.Problem.NONE


## Prepara a próxima partida do personagem em jogo.
func prepare_run(arena_id: StringName, dungeon_level: int = 1, starts_at_boss: bool = false) -> void:
	run_config = RunConfig.new(character.class_id)
	run_config.character_id = character.id
	run_config.arena_id = arena_id
	run_config.starts_at_boss = starts_at_boss
	run_config.dungeon_level = dungeon_level
	_prepare_character()


## Prepara um andar de uma área de caça.
func prepare_hunt(hunt: HuntState) -> void:
	var area: HuntAreaDefinition = ContentDB.get_hunt(hunt.area_id)
	run_config = RunConfig.new(character.class_id)
	run_config.character_id = character.id
	run_config.arena_id = area.id
	run_config.dungeon_level = area.get_level(hunt.floor_number)
	run_config.hunt = hunt
	_prepare_character()


func is_hunt_open(area: HuntAreaDefinition) -> bool:
	return area.required_quest.is_empty() or character.quests_done.has(area.required_quest)


func _prepare_character() -> void:
	run_config.build = create_build()
	run_config.slayer = progress.get_slayer(character)
	run_config.active_quests = quests.get_active(character)


## Paga e registra a partida terminada.
func complete_run(result: RunResult) -> Error:
	if character == null:
		return ERR_UNCONFIGURED
	return await progress.apply_result(character, result)


func _prepare(target: CharacterData) -> bool:
	var definition: ClassDefinition = ContentDB.get_class_definition(target.class_id)
	if definition == null:
		return false
	return progress.prepare(target, definition, tr(&"DECK_DEFAULT_NAME"))


func _save_character(target: CharacterData) -> Error:
	return await character_repository.save(account.id, target)
