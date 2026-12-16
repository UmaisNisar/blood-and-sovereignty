class_name OperationData
extends Resource
## One operation on the HQ board (GDD §12.2, TDD §5.1, §8.3; M9 plan D6). Authored content, read-only at run
## time (TDD §5.4). Templates T1–T4 are played by Adrian; T5 is an assignment resolved at dawn by
## OperationResolver. Every operation reuses one of the five templates: no operation has its own mechanics.

## The five mission templates (GDD §12.2). Stored as numbers in .tres files: append only.
enum Template {
	INVESTIGATION,  ## T1: investigate + talk. Playable.
	INFILTRATION,  ## T2: sneak (+ fight if discovered), with one objective. Playable.
	MEETING,  ## T3: talk. Playable.
	ASSAULT,  ## T4: fight. Playable.
	ASSIGNMENT,  ## T5: off-screen; assigned at dusk, resolved at dawn.
}

## `op_…`, unique in the operation registry.
@export var id: StringName
@export var title: String = ""
## The board's few lines: what the operation is and what it asks for.
@export_multiline var briefing: String = ""
@export var template: Template = Template.INVESTIGATION
## The template's objective (GDD §12.2: T2 steal, plant, eavesdrop, sabotage, eliminate, abduct; T3
## negotiate, blackmail, recruit, interrogate, deceive; T4 raid, ambush, confrontation). Metadata for the
## board, writers and the lint; it changes no rule.
@export var objective: StringName
## Where a playable operation is played (a location id); empty for an assignment.
@export var location_id: StringName
## All must hold for the operation to be on the board (ConditionEvaluator.all_met on GameState.world_view()).
@export var requirements: Array[ConditionData] = []
## True: it can be planned again after any result. False: it leaves the board once it succeeds, and while
## one of its failure conditions holds; a partial result or a plain failure keeps it (fail forward, Q-21;
## NightCycle.available_operations, M9 review W2).
@export var repeatable: bool = false
## Playable only: a `csq_…` applied when the night begins with this operation planned, or empty (for
## example, starting the operation's quest).
@export var start_consequence: StringName

@export_group("Playable result")
## All met at dawn: success (ConditionEvaluator.all_met). Must not be empty for a playable operation.
@export var success_conditions: Array[ConditionData] = []
## Any met at dawn, without success: failure, whatever the progress (for example, the quest failed).
@export var failure_conditions: Array[ConditionData] = []
## Any met at dawn, without success or failure: partial success. Otherwise: failure.
@export var progress_conditions: Array[ConditionData] = []

@export_group("Assignment")
## T5 only: the score an assignee needs for success (OperationResolver.resolve_assignment).
@export var difficulty: int = 1

## One per result the operation can reach (OutcomeData.result). A result with no outcome changes nothing
## and reports only the title.
@export var outcomes: Array[OutcomeData] = []


func is_playable() -> bool:
	return template != Template.ASSIGNMENT


## The outcome for `result`, or null.
func find_outcome(result: StringName) -> OutcomeData:
	for outcome: OutcomeData in outcomes:
		if outcome != null and outcome.result == result:
			return outcome
	return null


## The template's name for the board ("Investigation", …).
static func template_name(value: Template) -> String:
	return ["Investigation", "Infiltration", "Meeting", "Assault", "Assignment"][value]
