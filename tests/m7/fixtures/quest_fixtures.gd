extends RefCounted
## Fixture quests for the M7 quest suites (tests/m7/quest_*), built in code and never saved as content.
## Preload this script; it has no class_name so it adds nothing to the game's global names.
##
## - MAIN: two approaches that converge. Common objective COMMON, convergence CONVERGE, optional OPTIONAL;
##   TALK needs OBJ_TALK (always available), SNEAK needs OBJ_SNEAK (only while FLAG_SNEAK_OK is set). Each
##   approach has its own consequence; on_complete and on_fail are set; it fails while FLAG_DOOMED is set.
## - GATED: starts only while FLAG_GATE is set; one objective; no approaches, outcomes or consequences.
## - FOLLOWUP: the recovery quest MAIN's on_fail would start (content applies it; these tests start it).

const MAIN := &"quest_test_main"
const GATED := &"quest_test_gated"
const FOLLOWUP := &"quest_test_followup"

const COMMON := &"obj_test_common"
const OBJ_TALK := &"obj_test_talk"
const OBJ_SNEAK := &"obj_test_sneak"
const CONVERGE := &"obj_test_converge"
const OPTIONAL := &"obj_test_optional"
const OBJ_GATED := &"obj_test_gated"
const OBJ_FOLLOWUP := &"obj_test_followup"

const TALK := &"talk"
const SNEAK := &"sneak"
const SPARED := &"spared"
const EXPOSED := &"exposed"

const CSQ_TALK := &"csq_test_main_talk"
const CSQ_SNEAK := &"csq_test_main_sneak"
const CSQ_DONE := &"csq_test_main_done"
const CSQ_FAILED := &"csq_test_main_failed"
const CSQ_FOLLOWUP_DONE := &"csq_test_followup_done"

const FLAG_GATE := &"flag_test_gate"
const FLAG_SNEAK_OK := &"flag_test_sneak_ok"
const FLAG_DOOMED := &"flag_test_doomed"


static func registry() -> QuestRegistry:
	var main := _quest(MAIN, [COMMON, OBJ_TALK, OBJ_SNEAK, CONVERGE], [OPTIONAL])
	main.convergence_objective = CONVERGE
	main.approaches = [
		_approach(TALK, &"talk", [OBJ_TALK], CSQ_TALK, []),
		_approach(SNEAK, &"sneak", [OBJ_SNEAK], CSQ_SNEAK, [flag(FLAG_SNEAK_OK)]),
	]
	main.outcomes = [SPARED, EXPOSED]
	main.on_complete = CSQ_DONE
	main.on_fail = CSQ_FAILED
	main.fail_conditions = [flag(FLAG_DOOMED)]

	var gated := _quest(GATED, [OBJ_GATED], [])
	gated.start_conditions = [flag(FLAG_GATE)]

	var followup := _quest(FOLLOWUP, [OBJ_FOLLOWUP], [])
	followup.on_complete = CSQ_FOLLOWUP_DONE

	var quest_registry := QuestRegistry.new()
	quest_registry.quests = [main, gated, followup]
	return quest_registry


## A FLAG_SET condition on `id`.
static func flag(id: StringName, negate: bool = false) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = id
	condition.negate = negate
	return condition


## A view holding only these flags. The quest suites read nothing else through a view.
static func view(flags: Array[StringName] = []) -> WorldView:
	return WorldView.of(flags, {}, [])


static func book() -> QuestBook:
	return QuestBook.new(registry())


static func _quest(id: StringName, required: Array[StringName], optional: Array[StringName]) -> QuestData:
	var quest := QuestData.new()
	quest.id = id
	quest.title = String(id)
	for objective_id: StringName in required:
		quest.objectives.append(_objective(objective_id, false))
	for objective_id: StringName in optional:
		quest.objectives.append(_objective(objective_id, true))
	return quest


static func _objective(id: StringName, optional: bool) -> ObjectiveData:
	var objective := ObjectiveData.new()
	objective.id = id
	objective.description = String(id)
	objective.optional = optional
	return objective


static func _approach(id: StringName, verb: StringName, objectives: Array[StringName],
		consequence: StringName, available_if: Array[ConditionData]) -> ApproachData:
	var approach := ApproachData.new()
	approach.id = id
	approach.verb = verb
	approach.objectives = objectives
	approach.consequence = consequence
	approach.available_if = available_if
	return approach
