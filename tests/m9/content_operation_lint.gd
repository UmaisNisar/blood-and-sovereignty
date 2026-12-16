extends RefCounted
## The content lint for operations and facilities (M9 plan D6, D10, D15; GDD §12.2). Every check returns
## problems naming what is wrong and where; empty means the content passes.
##
## The rules:
## - Ids carry their prefix (`op_`, `facility_`) and appear once in their registry; no empty slot.
## - Every operation has a title, a briefing and an objective. A playable one (T1–T4) names a registered
##   location, has success conditions, and leaves `difficulty` at its default (assignments only). An
##   assignment (T5) names no location, has no playable conditions or start consequence, and a difficulty
##   above 0.
## - Outcomes: each result is valid (OperationResult) and appears once; every result the operation can reach
##   has an outcome with report text, and none is unreachable. A playable operation reaches success and
##   failure, and partial only with progress conditions; an assignment reaches all three (its result depends
##   on the assignee, M10). An assignment's report text names whoever went only as `{who}` (DawnReport.WHO),
##   never "your contacts" outright; a playable operation's never uses `{who}` (M10 closure fix).
## - Every consequence (start and outcome) is in the consequence registry. Every condition (requirements,
##   success, failure, progress) is valid against the registries, as the M7 lint checks them.
## - Every facility has a display name, a description, a cost above 0 and an intel bonus of at least 0.

const QuestLint := preload("res://tests/m7/content_quest_lint.gd")
## OperationData.difficulty's default: a playable operation must not set it.
const DEFAULT_DIFFICULTY := 1

var operations: OperationRegistry
var facilities: FacilityRegistry
var consequences: ConsequenceRegistry
var locations: LocationRegistry
## Checks each condition against the flag, choice tag, character, item and quest registries.
var conditions: QuestLint


func _init(operation_registry: OperationRegistry, facility_registry: FacilityRegistry,
		condition_lint: QuestLint, location_registry: LocationRegistry) -> void:
	operations = operation_registry
	facilities = facility_registry
	conditions = condition_lint
	consequences = condition_lint.consequences
	locations = location_registry


func check_all() -> PackedStringArray:
	var problems := PackedStringArray()
	problems.append_array(check_ids())
	for operation: OperationData in operations.operations:
		if operation != null:
			problems.append_array(check_operation(operation))
	problems.append_array(check_facilities())
	return problems


func check_ids() -> PackedStringArray:
	var problems := PackedStringArray()
	var op_ids: Array[StringName] = []
	for operation: OperationData in operations.operations:
		op_ids.append(operation.id if operation != null else &"")
	QuestLint._unique("operation registry", op_ids, "op_", problems)
	var facility_ids: Array[StringName] = []
	for facility: FacilityData in facilities.facilities:
		facility_ids.append(facility.id if facility != null else &"")
	QuestLint._unique("facility registry", facility_ids, "facility_", problems)
	return problems


func check_operation(operation: OperationData) -> PackedStringArray:
	var problems := PackedStringArray()
	var where := "operation '%s'" % operation.id
	if operation.title.strip_edges().is_empty() or operation.briefing.strip_edges().is_empty():
		problems.append("%s: needs a title and a briefing (the board shows them)" % where)
	if operation.objective.is_empty():
		problems.append("%s: has no objective" % where)
	if operation.is_playable():
		if not locations.has_location(operation.location_id):
			problems.append("%s: location '%s' is not registered" % [where, operation.location_id])
		if operation.success_conditions.is_empty():
			problems.append("%s: a playable operation needs success conditions" % where)
		if operation.difficulty != DEFAULT_DIFFICULTY:
			problems.append("%s: a playable operation uses no difficulty (it is %d)" % [where, operation.difficulty])
	else:
		if not operation.location_id.is_empty():
			problems.append("%s: an assignment has no location (it names '%s')" % [where, operation.location_id])
		if operation.difficulty <= 0:
			problems.append("%s: an assignment needs a difficulty above 0" % where)
		if not (operation.success_conditions.is_empty() and operation.failure_conditions.is_empty()
				and operation.progress_conditions.is_empty() and operation.start_consequence.is_empty()):
			problems.append("%s: an assignment has no playable conditions or start consequence" % where)
	if operation.start_consequence != &"" and not consequences.has(operation.start_consequence):
		problems.append("%s: unknown start consequence '%s'" % [where, operation.start_consequence])
	problems.append_array(_check_outcomes(operation, where))
	for part: String in ["requirements", "success_conditions", "failure_conditions", "progress_conditions"]:
		var list: Array = operation.get(part)
		for condition: ConditionData in list:
			if condition == null:
				problems.append("%s %s: an empty condition slot" % [where, part])
			else:
				problems.append_array(conditions.check_condition(condition, "%s %s" % [where, part]))
	return problems


func check_facilities() -> PackedStringArray:
	var problems := PackedStringArray()
	for facility: FacilityData in facilities.facilities:
		if facility == null:
			continue
		var where := "facility '%s'" % facility.id
		if facility.display_name.strip_edges().is_empty() or facility.description.strip_edges().is_empty():
			problems.append("%s: needs a display name and a description (the build prompt shows them)" % where)
		if facility.cost <= 0:
			problems.append("%s: its cost must be above 0" % where)
		if facility.intel_bonus < 0:
			problems.append("%s: its intel bonus must not be negative" % where)
	return problems


## The results `operation` can reach (see the rules above).
static func reachable_results(operation: OperationData) -> Array[StringName]:
	if not operation.is_playable() or not operation.progress_conditions.is_empty():
		return OperationResult.ALL.duplicate()
	var results: Array[StringName] = [OperationResult.SUCCESS, OperationResult.FAILURE]
	return results


func _check_outcomes(operation: OperationData, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	var seen: Array[StringName] = []
	var reachable := reachable_results(operation)
	for outcome: OutcomeData in operation.outcomes:
		if outcome == null:
			problems.append("%s: an empty outcome slot" % where)
			continue
		if not OperationResult.is_valid(outcome.result):
			problems.append("%s: outcome '%s' is not a result" % [where, outcome.result])
			continue
		if outcome.result in seen:
			problems.append("%s: outcome '%s' is listed more than once" % [where, outcome.result])
		seen.append(outcome.result)
		if not outcome.result in reachable:
			problems.append("%s: outcome '%s' can never be reached" % [where, outcome.result])
		if outcome.report_text.strip_edges().is_empty():
			problems.append("%s: outcome '%s' has no report text" % [where, outcome.result])
		if operation.is_playable() and DawnReport.WHO in outcome.report_text:
			problems.append("%s: outcome '%s' names %s, but no one is assigned to a playable operation"
					% [where, outcome.result, DawnReport.WHO])
		if not operation.is_playable() and DawnReport.CONTACTS_NAME.to_lower() in outcome.report_text.to_lower():
			problems.append("%s: outcome '%s' names your contacts; use %s for whoever went (M10)"
					% [where, outcome.result, DawnReport.WHO])
		if outcome.consequence != &"" and not consequences.has(outcome.consequence):
			problems.append("%s: outcome '%s' has unknown consequence '%s'" % [where, outcome.result, outcome.consequence])
	for result: StringName in reachable:
		if not result in seen:
			problems.append("%s: no outcome for '%s', which it can reach" % [where, result])
	return problems
