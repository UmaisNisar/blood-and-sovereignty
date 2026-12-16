class_name NightCycleSection
extends RefCounted
## Pure: the strict check of the `night_cycle` save section (M9 plan D13; TDD §6.3), NightCycle's
## validate_save_data(). The shape, after a JSON round trip (numbers may be whole floats):
##   {"phase": "dusk" | "night", "clock": {"running": bool, "seconds_left": 0 … MAX_SECONDS_LEFT},
##    "plan": {"operation": "" | playable op id, "assignment": "" | assignment id,
##             "assignee": "" (your contacts) | recruit id (version 5, M10)},
##    "records": {op id: {"result": OperationResult, "night": 0 … GameState.MAX_NIGHT}}}
## Every key is required and no other is allowed. A save never holds dawn, and the clock never runs at dusk.
## Ids must be in the current operation registry (renaming one after saves exist needs a migration), and
## the assignee in the recruit registry. Whether that recruit can still go is dawn's question: one who
## can't is replaced by the contacts, and the report says so.
## M13 (review): seconds left above the current NIGHT_SECONDS are accepted, and NightCycle clamps them on load, so
## a later, shorter night never makes a dusk or early-night save unloadable. Negative, fractional, non-numeric or
## absurd values are still refused.

const PHASE := "phase"
const CLOCK := "clock"
const RUNNING := "running"
const SECONDS_LEFT := "seconds_left"
const PLAN := "plan"
const OPERATION := "operation"
const ASSIGNMENT := "assignment"
const ASSIGNEE := "assignee"
const RECORDS := "records"
const RESULT := "result"
const NIGHT := "night"
## Far above any night length; a larger seconds_left is damage, not a longer night.
const MAX_SECONDS_LEFT := 99999


## "" when `data` is a valid section, or why it isn't, in words. `is_recruit(id: StringName) -> bool` says
## whether an id is in the recruit registry.
static func problem(data: Dictionary, registry: OperationRegistry, max_night: int, is_recruit: Callable) -> String:
	var keys := _keys_problem(data, [PHASE, CLOCK, PLAN, RECORDS], "the section")
	if not keys.is_empty():
		return keys
	var phase: Variant = data[PHASE]
	if not phase is String or not StringName(phase) in NightPhase.SAVED:
		return "phase is not one of %s" % [NightPhase.SAVED]
	if not data[CLOCK] is Dictionary:
		return "clock is not a dictionary"
	var clock: Dictionary = data[CLOCK]
	keys = _keys_problem(clock, [RUNNING, SECONDS_LEFT], "clock")
	if not keys.is_empty():
		return keys
	if not clock[RUNNING] is bool:
		return "clock.running is not true or false"
	if not SaveEnvelope.is_whole_number(clock[SECONDS_LEFT], 0, MAX_SECONDS_LEFT):
		return "clock.seconds_left is not a whole number from 0 to %d" % MAX_SECONDS_LEFT
	if bool(clock[RUNNING]) and StringName(phase) == NightPhase.DUSK:
		return "the clock runs at dusk"
	if not data[PLAN] is Dictionary:
		return "plan is not a dictionary"
	var plan: Dictionary = data[PLAN]
	keys = _keys_problem(plan, [OPERATION, ASSIGNMENT, ASSIGNEE], "plan")
	if not keys.is_empty():
		return keys
	if not plan[ASSIGNEE] is String:
		return "plan.assignee is not a string"
	if not (plan[ASSIGNEE] as String).is_empty() and not bool(is_recruit.call(StringName(plan[ASSIGNEE]))):
		return "plan.assignee '%s' is not in the recruit registry" % plan[ASSIGNEE]
	for key: String in [OPERATION, ASSIGNMENT]:
		var planned := _planned_problem(plan[key], key == OPERATION, registry)
		if not planned.is_empty():
			return "plan.%s %s" % [key, planned]
	if not data[RECORDS] is Dictionary:
		return "records is not a dictionary"
	var records: Dictionary = data[RECORDS]
	for id: Variant in records:
		var record := _record_problem(id, records[id], registry, max_night)
		if not record.is_empty():
			return record
	return ""


## Every key in `required` present, nothing else.
static func _keys_problem(data: Dictionary, required: Array[String], what: String) -> String:
	for key: Variant in data:
		if not key is String or not required.has(key):
			return "%s has an unknown key '%s'" % [what, key]
	for key: String in required:
		if not data.has(key):
			return "%s has no '%s'" % [what, key]
	return ""


## "" for nothing planned or a known operation of the right kind.
static func _planned_problem(value: Variant, playable: bool, registry: OperationRegistry) -> String:
	if not value is String:
		return "is not a string"
	if (value as String).is_empty():
		return ""
	var operation: OperationData = registry.find(StringName(value)) if registry != null else null
	if operation == null:
		return "'%s' is not in the operation registry" % value
	if operation.is_playable() != playable:
		return "'%s' is %s" % [value, "a playable operation" if operation.is_playable() else "an assignment"]
	return ""


static func _record_problem(id: Variant, entry: Variant, registry: OperationRegistry, max_night: int) -> String:
	if not id is String or (id as String).is_empty() or registry == null or not registry.has(StringName(id)):
		return "records: '%s' is not in the operation registry" % id
	if not entry is Dictionary:
		return "records['%s'] is not a dictionary" % id
	var record: Dictionary = entry
	var keys := _keys_problem(record, [RESULT, NIGHT], "records['%s']" % id)
	if not keys.is_empty():
		return keys
	if not record[RESULT] is String or not OperationResult.is_valid(StringName(record[RESULT])):
		return "records['%s'].result is not one of %s" % [id, OperationResult.ALL]
	if not SaveEnvelope.is_whole_number(record[NIGHT], 0, max_night):
		return "records['%s'].night is not a whole number from 0 to %d" % [id, max_night]
	return ""
