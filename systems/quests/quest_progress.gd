class_name QuestProgress
extends RefCounted
## One quest's plain state inside a QuestBook (TDD §8.4.2): its status, the objectives completed, the
## recorded approach and outcome. Plain data with no validation: QuestBook checks every id against the
## quest before it writes here, and is this class's only owner.

var status: StringName = QuestStatus.INACTIVE
## The completed objectives, as a set (id -> true).
var objectives: Dictionary[StringName, bool] = {}
## &"" until an approach is recorded.
var approach: StringName = &""
## &"" until an outcome is recorded.
var outcome: StringName = &""


## The completed objective ids as Strings, sorted, so the same state always saves the same way.
func sorted_objective_ids() -> Array[String]:
	var ids: Array[String] = []
	for id: StringName in objectives:
		ids.append(String(id))
	ids.sort()
	return ids
