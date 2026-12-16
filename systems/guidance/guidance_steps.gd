class_name GuidanceSteps
extends RefCounted
## What Adrian should do next, in words (M14 plan E2, E5; R1): pure reads of quest and night state, shared by the
## objective tracker (through the GuidanceDirector) and the journal's Objectives tab. Never numbers.
##
## - **The active quest:** the first active main-story quest in registry order, else the first active quest.
## - **Its next step:** the first objective the journal lists (JournalView.shows_objective) that isn't done and
##   isn't optional, else the first such optional one.
## - **Tonight:** the planned playable operation (NightCycle.planned_operation): title, place and briefing.
## - **The tracker line** (R1, R2: always the next actionable step):
##   - at dusk, the night comes first: with nothing planned and an operation to plan, "Plan tonight's operation at
##     the board"; once one is planned, "Tonight: <title>, <place>. Leave the HQ when you're ready.";
##   - otherwise the active quest's next step (its first sentence); else tonight's planned operation ("Tonight:
##     <title>, <place>") unless its success conditions already hold in `view` (the work is done: M14 QA B1); at
##     night with the clock running, "Return to the HQ and rest before first light"; else nothing.

## The tracker's own words (content text, the objectives and operations, comes from content).
const PLAN_AT_BOARD := "Plan tonight's operation at the board in the HQ."
const GO_HOME := "Return to the HQ and rest before first light."
const TONIGHT := "Tonight:"
const SET_OUT := "Leave the HQ when you're ready."


static func active_quest(registry: QuestRegistry, quests: Node) -> QuestData:
	if registry == null or quests == null:
		return null
	var fallback: QuestData = null
	for quest: QuestData in registry.quests:
		if quest == null or StringName(quests.call(&"status", quest.id)) != QuestStatus.ACTIVE:
			continue
		if quest.main_story:
			return quest
		if fallback == null:
			fallback = quest
	return fallback


## The next objective of an active `quest`, or null when nothing is left.
static func next_objective(quest: QuestData, quests: Node) -> ObjectiveData:
	if quest == null or quests == null:
		return null
	var status := StringName(quests.call(&"status", quest.id))
	var recorded: ApproachData = quest.find_approach(StringName(quests.call(&"approach", quest.id)))
	var optional: ObjectiveData = null
	for objective: ObjectiveData in quest.objectives:
		if objective == null or bool(quests.call(&"is_objective_done", quest.id, objective.id)):
			continue
		if not JournalView.shows_objective(quest, objective.id, recorded, false, status == QuestStatus.ACTIVE):
			continue
		if not objective.optional:
			return objective
		if optional == null:
			optional = objective
	return optional


## Tonight's planned playable operation, or null: at dusk and at night only.
static func tonight(cycle: Node, operations: OperationRegistry) -> OperationData:
	if cycle == null or operations == null:
		return null
	var phase := StringName(cycle.call(&"get_phase"))
	if phase != NightPhase.DUSK and phase != NightPhase.NIGHT:
		return null
	var id := StringName(cycle.call(&"planned_operation"))
	var operation: OperationData = operations.find(id) if not id.is_empty() else null
	return operation if operation != null and operation.is_playable() else null


## "Tonight: The Sable warehouse, Lowtown quay" (no place: just the title).
static func tonight_line(operation: OperationData, place: String) -> String:
	if operation == null:
		return ""
	var title := _t(operation.title)
	return "%s %s" % [_t(TONIGHT), title if place.is_empty() else "%s, %s" % [title, place]]


## The tracker's one line (see the class notes). `place_of` maps a location id to its name.
static func tracker_line(registry: QuestRegistry, quests: Node, cycle: Node, operations: OperationRegistry,
		place_of: Callable, view: WorldView = null) -> String:
	var phase := StringName(cycle.call(&"get_phase")) if cycle != null else &""
	var operation := tonight(cycle, operations)
	var place: String = String(place_of.call(operation.location_id)) if operation != null and place_of.is_valid() \
			else ""
	if phase == NightPhase.DUSK:
		if operation != null:
			return "%s %s" % [tonight_line(operation, place) + ".", _t(SET_OUT)]
		if _has_playable(cycle):
			return _t(PLAN_AT_BOARD)
	var objective := next_objective(active_quest(registry, quests), quests)
	if objective != null:
		return first_sentence(_t(objective.description))
	if operation != null and not is_done(operation, view):
		return tonight_line(operation, place)
	if phase == NightPhase.NIGHT and bool(cycle.call(&"is_clock_running")):
		return _t(GO_HOME)
	return ""


## True when `operation`'s success conditions all hold in `view` (null view: never done).
static func is_done(operation: OperationData, view: WorldView) -> bool:
	return view != null and operation != null and not operation.success_conditions.is_empty() \
			and ConditionEvaluator.all_met(operation.success_conditions, view)


## The text up to the end of its first sentence ("Find the ledger. Look closer." → "Find the ledger.").
static func first_sentence(text: String) -> String:
	var line := text.strip_edges().replace("\n", " ")
	var best: int = -1
	for stop: String in [". ", "! ", "? "]:
		var at := line.find(stop)
		if at >= 0 and (best < 0 or at < best):
			best = at
	return line if best < 0 else line.substr(0, best + 1)


## [tonight's line, its briefing] for the journal, or empty with no operation planned.
static func tonight_lines(cycle: Node, places: LocationRegistry = null) -> PackedStringArray:
	var operation := tonight(cycle, operations_of(cycle))
	if operation == null:
		return PackedStringArray()
	var lines := PackedStringArray([tonight_line(operation, place_name(operation.location_id, places))])
	if not operation.briefing.strip_edges().is_empty():
		lines.append(_t(operation.briefing))
	return lines


## `cycle`'s operation registry, else the one at OperationRegistry.PATH, else null.
static func operations_of(cycle: Node) -> OperationRegistry:
	var registry: OperationRegistry = cycle.get(&"operation_registry") as OperationRegistry if cycle != null else null
	if registry == null and ResourceLoader.exists(OperationRegistry.PATH):
		registry = load(OperationRegistry.PATH) as OperationRegistry
	return registry


## A location's name for the player ("" for none): `places`, else SceneRouter's registry, else the one at its path.
static func place_name(location_id: StringName, places: LocationRegistry = null) -> String:
	if location_id.is_empty():
		return ""
	var registry: LocationRegistry = places if places != null else SceneRouter.registry
	if registry == null and ResourceLoader.exists(SceneRouter.REGISTRY_PATH):
		registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	return _t(String(registry.names.get(location_id, ""))) if registry != null else ""  # never a raw id


static func _has_playable(cycle: Node) -> bool:
	if not cycle.has_method(&"available_operations"):
		return false
	for operation: OperationData in cycle.call(&"available_operations"):
		if operation != null and operation.is_playable():
			return true
	return false


static func _t(text: String) -> String:
	return String(TranslationServer.translate(text)) if not text.is_empty() else ""
