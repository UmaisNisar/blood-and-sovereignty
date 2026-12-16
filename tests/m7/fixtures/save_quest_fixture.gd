extends RefCounted
## A fixture quest registry for the save tests (M7 plan D5), built in code so the tests don't depend on the
## game's quest content. Inject it with `Quests.registry = QuestFixture.registry()` (the M6 save
## harness puts the old registry back in close()). No consequences, so nothing else changes when a quest
## completes or fails.
##
##   quest_save_watch  objectives obj_save_clue_a, obj_save_clue_b (investigate), obj_save_ask (talk),
##                     obj_save_extra (optional), obj_save_meet (convergence); outcomes spared, exposed
##   quest_save_done   objectives obj_save_done_a, obj_save_done_meet (convergence); approach sneak;
##                     outcome quiet
##   quest_save_lost   objective obj_save_lost_meet (convergence); approach fight
##   quest_save_never  never started in any test

const WATCH := &"quest_save_watch"
const DONE := &"quest_save_done"
const LOST := &"quest_save_lost"
const NEVER := &"quest_save_never"
const ALL: Array[StringName] = [WATCH, DONE, LOST, NEVER]


static func registry() -> QuestRegistry:
	var registry := QuestRegistry.new()
	registry.quests = [
		_quest(WATCH,
				[&"obj_save_clue_a", &"obj_save_clue_b", &"obj_save_ask", &"obj_save_extra", &"obj_save_meet"],
				{&"investigate": [&"obj_save_clue_b"], &"talk": [&"obj_save_ask"]},
				&"obj_save_meet", [&"outcome_save_spared", &"outcome_save_exposed"]),
		_quest(DONE, [&"obj_save_done_a", &"obj_save_done_meet"], {&"sneak": []}, &"obj_save_done_meet",
				[&"outcome_save_quiet"]),
		_quest(LOST, [&"obj_save_lost_meet"], {&"fight": []}, &"obj_save_lost_meet", []),
		_quest(NEVER, [&"obj_save_never_meet"], {&"talk": []}, &"obj_save_never_meet", []),
	]
	return registry


## One of each status, through the quest rules (QuestBook): WATCH active with two objectives (one optional)
## and the investigate approach; DONE completed with its approach and outcome; LOST failed; NEVER inactive.
static func fill(book: QuestBook, view: WorldView) -> void:
	book.start(WATCH, view)
	book.complete_objective(WATCH, &"obj_save_clue_a")
	book.complete_objective(WATCH, &"obj_save_extra")
	book.record_approach(WATCH, &"investigate")
	book.start(DONE, view)
	book.record_approach(DONE, &"sneak")
	book.record_outcome(DONE, &"outcome_save_quiet")
	book.complete_objective(DONE, &"obj_save_done_a")
	book.complete_objective(DONE, &"obj_save_done_meet")
	book.start(LOST, view)
	book.fail(LOST)
	book.take_pending_consequences()


static func _quest(id: StringName, objective_ids: Array[StringName], approaches: Dictionary,
		convergence: StringName, outcomes: Array[StringName]) -> QuestData:
	var quest := QuestData.new()
	quest.id = id
	quest.title = String(id)
	quest.convergence_objective = convergence
	quest.outcomes = outcomes
	for objective_id: StringName in objective_ids:
		var objective := ObjectiveData.new()
		objective.id = objective_id
		objective.optional = objective_id == &"obj_save_extra"
		quest.objectives.append(objective)
	for approach_id: StringName in approaches:
		var approach := ApproachData.new()
		approach.id = approach_id
		approach.verb = approach_id
		approach.objectives.assign(approaches[approach_id])
		quest.approaches.append(approach)
	return quest
