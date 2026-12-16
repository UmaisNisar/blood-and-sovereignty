class_name QuestData
extends Resource
## A quest (TDD §5.1, §8.2, §8.4.1): template fields 3, 5, 8, 14 and 15 as data; the narrative fields stay in
## its design note (docs/quests/). Authored, read-only at runtime (TDD §5.4).

## The mission verbs (GDD §8.4) an approach may carry.
const VERBS: Array[StringName] = [&"talk", &"sneak", &"investigate", &"fight"]

## `quest_…`, stable once saves exist (TDD §5.2).
@export var id: StringName
## What the journal shows.
@export var title: String = ""
@export_multiline var summary: String = ""
## M14 §4G: what kind of quest this is. A lead (LEAD) is an investigation that began with something Adrian heard;
## the journal and the map show leads apart from missions. Contract owned by the lead; agent 4 authors leads.
const STORY := &"story"
const LEAD := &"lead"
@export var kind: StringName = STORY
## M14 §4G (F4): a lead's journal page, in Adrian's words (empty for missions). What he heard and from whom; why it
## might matter; where to look. What would move it on is its next open objective. Words only (Q-51).
@export_multiline var lead_heard: String = ""
@export_multiline var lead_why: String = ""
@export_multiline var lead_where: String = ""
## M14 §4G (F4): how the lead ended, per recorded outcome id (one of `outcomes`), for the journal. Empty: none shown.
@export var outcome_words: Dictionary[StringName, String] = {}
## Main-story quests must have a convergence objective and an unconditional approach (the content lint).
@export var main_story: bool = true
## All must hold for START_QUEST to start it (template field 3). Empty: always.
@export var start_conditions: Array[ConditionData] = []
@export var objectives: Array[ObjectiveData] = []
@export var approaches: Array[ApproachData] = []
## The objective every approach reaches (template field 15): one of `objectives`, not optional, and in no
## approach's list.
@export var convergence_objective: StringName
## The outcome ids RECORD_OUTCOME may record (template field 9).
@export var outcomes: Array[StringName] = []
## `csq_…` applied when the quest completes or fails; empty for none.
@export var on_complete: StringName
@export var on_fail: StringName
## The active quest fails as soon as any of these holds (template field 14). Empty: it fails only through a
## FAIL_QUEST effect.
@export var fail_conditions: Array[ConditionData] = []


## M14 §4G: a lead (an investigation that began with a rumour), not a mission.
func is_lead() -> bool:
	return kind == LEAD


## The objective with `objective_id`, or null.
func find_objective(objective_id: StringName) -> ObjectiveData:
	for objective: ObjectiveData in objectives:
		if objective != null and objective.id == objective_id:
			return objective
	return null


## The approach with `approach_id`, or null.
func find_approach(approach_id: StringName) -> ApproachData:
	for approach: ApproachData in approaches:
		if approach != null and approach.id == approach_id:
			return approach
	return null
