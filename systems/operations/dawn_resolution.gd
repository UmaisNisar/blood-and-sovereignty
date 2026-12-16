class_name DawnResolution
extends RefCounted
## Pure: what tonight's plan resolves to at dawn (TDD §8.3 steps 1 and 2; M9 plan D7, D12). Reads only its
## arguments and changes nothing: NightCycle applies the outcomes afterwards. Both results are read from the
## same WorldView, taken before anything is applied, so the assignment's outcome can't change the playable
## operation's result.

## One resolved operation. `outcome` is null when the operation has none for its result (it then changes
## nothing and the report shows only its title).
class Entry extends RefCounted:
	var operation: OperationData = null
	var result: StringName = OperationResult.FAILURE
	var outcome: OutcomeData = null


## Who takes tonight's assignment (M10 plan E8): a recruit, or "your contacts" (`id` empty, M9's demo
## stand-in). `fell_back` is true when the planned recruit could not go (transitioning, lost, or unknown) and
## the contacts went instead.
class Assignee extends RefCounted:
	var id: StringName = &""
	var rating: int = 0
	var band: StringName = OperationResolver.BAND_STEADY
	var fell_back: bool = false


## The assignee for `planned` (&"" is the contacts): the recruit's rating and loyalty band when `recruit` is
## in an assignable state, otherwise the contacts (rated `contacts_rating`, steady), marked fell_back when a
## recruit had been planned.
static func assignee(planned: StringName, recruit: RecruitData, state: StringName, band: StringName,
		contacts_rating: int) -> Assignee:
	var chosen := Assignee.new()
	if not planned.is_empty() and recruit != null and recruit.id == planned and RecruitState.ASSIGNABLE.has(state):
		chosen.id = planned
		chosen.rating = recruit.rating
		chosen.band = band
		return chosen
	chosen.rating = contacts_rating
	chosen.fell_back = not planned.is_empty()
	return chosen


## The dawn report's line when `name` (the planned recruit) couldn't go and the contacts went instead.
static func fallback_line(name: String) -> String:
	return "%s could not go; your contacts took the assignment instead." % name


## The entries in TDD §8.3 order: the assignment (`assignment_id`), then the playable operation
## (`operation_id`). An empty id is skipped silently (nothing planned); an id the registry doesn't know, or
## one of the wrong kind, is reported and skipped. `intel` is the HQ's bonus (Headquarters.intel_bonus());
## `rating` and `band` are the assignee's (the demo stand-in's until M10).
static func resolve(operation_id: StringName, assignment_id: StringName, registry: OperationRegistry,
		view: WorldView, intel: int, rating: int, band: StringName) -> Array[Entry]:
	var entries: Array[Entry] = []
	var assignment := _find(assignment_id, false, registry)
	if assignment != null:
		_add(entries, assignment,
				OperationResolver.resolve_assignment(assignment.difficulty, rating, band, intel))
	var operation := _find(operation_id, true, registry)
	if operation != null:
		_add(entries, operation, resolve_playable(operation, view))
	return entries


## A playable operation's result in `view` from its success, failure and progress conditions. No success
## conditions never succeeds (an authoring error the content lint catches; all_met of nothing would be met).
static func resolve_playable(operation: OperationData, view: WorldView) -> StringName:
	var succeeded := not operation.success_conditions.is_empty() \
			and ConditionEvaluator.all_met(operation.success_conditions, view)
	var failed := ConditionEvaluator.any_met(operation.failure_conditions, view)
	var progressed := ConditionEvaluator.any_met(operation.progress_conditions, view)
	return OperationResolver.resolve_playable(succeeded, failed, progressed)


static func _find(id: StringName, playable: bool, registry: OperationRegistry) -> OperationData:
	if id.is_empty():
		return null
	var operation: OperationData = registry.find(id) if registry != null else null
	if operation == null:
		push_error("DawnResolution: '%s' is not in the operation registry; skipped." % id)
		return null
	if operation.is_playable() != playable:
		push_error("DawnResolution: '%s' is %s, not %s; skipped." % [id,
				"a playable operation" if operation.is_playable() else "an assignment",
				"a playable operation" if playable else "an assignment"])
		return null
	return operation


static func _add(entries: Array[Entry], operation: OperationData, result: StringName) -> void:
	var entry := Entry.new()
	entry.operation = operation
	entry.result = result
	entry.outcome = operation.find_outcome(result)
	entries.append(entry)
