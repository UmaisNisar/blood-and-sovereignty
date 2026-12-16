class_name QuestStatus
extends RefCounted
## A quest's status (TDD §8.2): inactive → active → completed | failed. Completed and failed are final; a
## recovery is authored as content (a follow-up quest, or an approach that becomes available), never a
## reset. Saved as strings.

const INACTIVE := &"inactive"
const ACTIVE := &"active"
const COMPLETED := &"completed"
const FAILED := &"failed"

const ALL: Array[StringName] = [INACTIVE, ACTIVE, COMPLETED, FAILED]


static func is_valid(value: StringName) -> bool:
	return value in ALL
