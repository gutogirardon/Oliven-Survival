class_name QuestDefinition
extends ContentDefinition
## Uma tarefa: acontecimentos de um tipo até um total. O tipo é um texto gerado
## por QuestEvent, e quem o produz não conhece as quests.

enum Kind { KILL, COLLECT, EXPLORE, FIND, RARE, BOSS, RIFT }

@export var sort_order: int = 0
@export var kind: Kind = Kind.KILL
## Faz parte da história principal.
@export var is_story: bool = false
## Quem oferece: vila ou o id da área em que fica o acampamento.
@export var giver: StringName = &"village"
## Onde acontece. Vazio: em qualquer lugar.
@export var area_id: StringName = &""
@export_range(1, 50) var floor_number: int = 1
## Monstro ou boss, conforme o tipo.
@export var target_id: StringName = &""
@export_range(1, 10000) var count: int = 1
@export var required_quest: StringName = &""
@export_range(1, 100) var min_level: int = 1

@export_group("Coleta")
@export var collect_icon: Texture2D
@export var collect_name_key: StringName = &""
@export_range(0.0, 1.0) var collect_chance: float = 0.25

@export_group("Recompensa")
@export_range(0, 1000000) var reward_experience: int = 0
@export var reward_materials: Dictionary[StringName, int] = {}
@export var reward_card: CardDefinition
## Item épico desta base, no nível da quest.
@export var reward_item: ItemDefinition


func get_event() -> StringName:
	match kind:
		Kind.KILL:
			return QuestEvent.kill(target_id)
		Kind.COLLECT:
			return QuestEvent.collect(id)
		Kind.EXPLORE:
			return QuestEvent.reach(area_id, floor_number)
		Kind.FIND:
			return QuestEvent.find(id)
		Kind.RARE:
			return QuestEvent.RARE
		Kind.BOSS:
			return QuestEvent.kill(target_id)
	return QuestEvent.RIFT
