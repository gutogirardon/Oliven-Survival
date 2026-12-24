class_name QuestEvent
## Nomes dos acontecimentos que fazem uma quest andar.

const RARE: StringName = &"rare"
const RIFT: StringName = &"rift"


static func kill(enemy_id: StringName) -> StringName:
	return StringName("kill:%s" % enemy_id)


static func collect(quest_id: StringName) -> StringName:
	return StringName("collect:%s" % quest_id)


static func reach(area_id: StringName, floor_number: int) -> StringName:
	return StringName("reach:%s:%d" % [area_id, floor_number])


static func find(quest_id: StringName) -> StringName:
	return StringName("find:%s" % quest_id)
