extends Node
## A stand-in for the `Quests` autoload (M7 UI tests): what the journal and the debug quest section read, set
## directly by the test. `changed` is sent only when the test calls `notify()`.

signal changed

var registry: QuestRegistry = null

var _status: Dictionary[StringName, StringName] = {}
var _done: Dictionary[StringName, Array] = {}
var _approach: Dictionary[StringName, StringName] = {}
var _outcome: Dictionary[StringName, StringName] = {}


func status(quest_id: StringName) -> StringName:
	return _status.get(quest_id, QuestStatus.INACTIVE)


func approach(quest_id: StringName) -> StringName:
	return _approach.get(quest_id, &"")


func outcome(quest_id: StringName) -> StringName:
	return _outcome.get(quest_id, &"")


func is_objective_done(quest_id: StringName, objective_id: StringName) -> bool:
	return _done.has(quest_id) and objective_id in _done[quest_id]


func set_status(quest_id: StringName, value: StringName) -> void:
	_status[quest_id] = value


func set_done(quest_id: StringName, objective_ids: Array[StringName]) -> void:
	_done[quest_id] = objective_ids


func set_approach(quest_id: StringName, value: StringName) -> void:
	_approach[quest_id] = value


func set_outcome(quest_id: StringName, value: StringName) -> void:
	_outcome[quest_id] = value


func notify() -> void:
	changed.emit()
