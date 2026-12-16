class_name QuestRegistry
extends Resource
## Every QuestData, looked up by id (TDD §5.3). The order here is the journal's order.

const PATH := "res://content/quests/quest_registry.tres"

@export var quests: Array[QuestData] = []


func has(id: StringName) -> bool:
	return find(id) != null


## The quest with `id`, or null. The first match wins; the content lint rejects duplicates.
func find(id: StringName) -> QuestData:
	for quest: QuestData in quests:
		if quest != null and quest.id == id:
			return quest
	return null
