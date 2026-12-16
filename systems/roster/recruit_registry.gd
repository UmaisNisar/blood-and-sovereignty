class_name RecruitRegistry
extends Resource
## Every RecruitData, looked up by id (TDD §5.3). The order here is the roster panel's order.

const PATH := "res://content/roster/recruit_registry.tres"

@export var recruits: Array[RecruitData] = []


func has(id: StringName) -> bool:
	return find(id) != null


## The recruit with `id`, or null. The first match wins; the content lint rejects duplicates.
func find(id: StringName) -> RecruitData:
	for recruit: RecruitData in recruits:
		if recruit != null and recruit.id == id:
			return recruit
	return null
