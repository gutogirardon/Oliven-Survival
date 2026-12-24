class_name QuestService
extends RefCounted
## Aceitar e entregar quests. O avanço vem das partidas, por ProgressService.

enum Status { LOCKED, AVAILABLE, ACTIVE, READY, DONE }

var _progress: ProgressService
var _quests: Array[QuestDefinition] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(progress: ProgressService, quests: Array[QuestDefinition]) -> void:
	_progress = progress
	_quests = quests
	_rng.randomize()


static func get_status(character: CharacterData, quest: QuestDefinition) -> Status:
	if character.quests_done.has(quest.id):
		return Status.DONE
	if character.quests.has(quest.id):
		return Status.READY if character.quests[quest.id] >= quest.count else Status.ACTIVE
	if not quest.required_quest.is_empty() and not character.quests_done.has(quest.required_quest):
		return Status.LOCKED
	return Status.AVAILABLE if character.level >= quest.min_level else Status.LOCKED


## Quests que este morador mostra: as abertas primeiro. Trancadas ficam de fora.
func get_offered(character: CharacterData, giver: StringName) -> Array[QuestDefinition]:
	return _quests.filter(func(quest: QuestDefinition) -> bool:
		var status: Status = get_status(character, quest)
		return quest.giver == giver and status != Status.LOCKED and status != Status.DONE
	)


func get_active(character: CharacterData) -> Array[QuestDefinition]:
	return _quests.filter(func(quest: QuestDefinition) -> bool: return character.quests.has(quest.id))


## Há algo novo ou pronto para entregar com este morador?
func has_news(character: CharacterData, giver: StringName) -> bool:
	return get_offered(character, giver).any(func(quest: QuestDefinition) -> bool:
		return get_status(character, quest) != Status.ACTIVE
	)


## Um lugar que o personagem já alcançou conta na hora.
func accept(character: CharacterData, quest: QuestDefinition) -> Error:
	if get_status(character, quest) != Status.AVAILABLE:
		return ERR_UNAVAILABLE
	return await _progress.commit(character, func() -> void:
		var start: int = 0
		if quest.kind == QuestDefinition.Kind.EXPLORE:
			start = int(character.get_metric(StringName("depth_%s" % quest.area_id)) >= quest.floor_number)
		character.quests[quest.id] = start
	)


func abandon(character: CharacterData, quest: QuestDefinition) -> Error:
	if not character.quests.has(quest.id):
		return ERR_UNAVAILABLE
	return await _progress.commit(character, func() -> void: character.quests.erase(quest.id))


func claim(character: CharacterData, quest: QuestDefinition) -> Error:
	if get_status(character, quest) != Status.READY:
		return ERR_UNAVAILABLE
	if quest.reward_item != null and character.inventory.size() >= character.inventory_size:
		return ERR_CANT_CREATE
	return await _progress.commit(character, func() -> void:
		character.quests.erase(quest.id)
		character.quests_done[quest.id] = 1
		character.add_stat(&"quests_done", 1)
		_progress.grant(character, quest.reward_materials)
		character.add_stat(&"coins_earned", quest.reward_materials.get(&"coins", 0))
		_progress.grant_experience(character, quest.reward_experience)
		if quest.reward_card != null:
			_progress.grant_card(character, quest.reward_card.id)
		if quest.reward_item != null:
			character.inventory.append(ItemRoller.create(
				ContentDB.items, quest.reward_item, ItemRarityTable.Rarity.EPIC, maxi(quest.min_level, character.level), _rng
			))
	)
