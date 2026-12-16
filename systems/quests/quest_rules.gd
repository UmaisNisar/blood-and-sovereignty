class_name QuestRules
extends RefCounted
## Pure quest rules (TDD §8.4.3; M7 plan D2): which objectives a quest needs, whether it is complete, which
## approaches are open and whether it must fail. No state of its own; QuestBook and the Quests autoload use
## it, and tests can call it directly. Deterministic: authored order in, authored order out.


## The objectives that must be done before `quest` completes with `approach_id` recorded (&"" for none),
## in authored order: every non-optional objective that belongs to no approach (this always includes the
## convergence objective), plus the non-optional objectives of the recorded approach.
static func required_objectives(quest: QuestData, approach_id: StringName) -> Array[StringName]:
	var required: Array[StringName] = []
	if quest == null:
		return required
	var recorded: ApproachData = null
	if not approach_id.is_empty():
		recorded = quest.find_approach(approach_id)
	for objective: ObjectiveData in quest.objectives:
		if objective == null or objective.optional:
			continue
		if not _in_any_approach(quest, objective.id):
			required.append(objective.id)
		elif recorded != null and objective.id in recorded.objectives:
			required.append(objective.id)
	return required


## True when every objective `quest` needs with `progress`'s recorded approach is done and, for a quest
## that declares approaches, an approach is recorded (lead decision, M7: otherwise the approach's
## consequence would be skipped silently). A quest with no approaches needs only its objectives.
static func is_complete(quest: QuestData, progress: QuestProgress) -> bool:
	if quest == null or progress == null:
		return false
	if progress.approach.is_empty() and declares_approaches(quest):
		return false
	for id: StringName in required_objectives(quest, progress.approach):
		if not progress.objectives.has(id):
			return false
	return true


## The approaches of `quest` whose `available_if` holds in `view`, in authored order. Doesn't look at the
## quest's status: the caller decides whether the quest is open.
static func available_approaches(quest: QuestData, view: WorldView) -> Array[ApproachData]:
	var available: Array[ApproachData] = []
	if quest == null:
		return available
	for approach: ApproachData in quest.approaches:
		if approach != null and ConditionEvaluator.all_met(approach.available_if, view):
			available.append(approach)
	return available


## True when any of `quest`'s fail conditions holds in `view`. An empty list never fails a quest.
static func should_fail(quest: QuestData, view: WorldView) -> bool:
	if quest == null:
		return false
	for condition: ConditionData in quest.fail_conditions:
		if ConditionEvaluator.is_met(condition, view):
			return true
	return false


## True when `quest` declares at least one approach.
static func declares_approaches(quest: QuestData) -> bool:
	for approach: ApproachData in quest.approaches:
		if approach != null:
			return true
	return false


static func _in_any_approach(quest: QuestData, objective_id: StringName) -> bool:
	for approach: ApproachData in quest.approaches:
		if approach != null and objective_id in approach.objectives:
			return true
	return false
