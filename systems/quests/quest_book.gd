class_name QuestBook
extends RefCounted
## Every quest's plain state (status, completed objectives, recorded approach and outcome) and the rules
## that change it (TDD §8.4.2, §8.4.3; M7 plan). No nodes: the Quests autoload owns one, ConsequenceApplier
## changes it, WorldView reads it, and tests build their own. Deterministic.
##
## A mutation that breaks a rule (an unknown quest or objective, a quest that isn't active) is reported
## with push_error and changes nothing. Completing a quest or failing it queues its consequences
## (`take_pending_consequences()`); applying them is the caller's job, so this class never needs GameState.
##
## The rules (M7 plan D2):
## - start: only an inactive quest whose start conditions hold; unmet conditions are a warning and no
##   change. Starting a quest that has already started (active, completed or failed) is a silent no-op,
##   idempotent by nature (lead decision, M7: inspectables re-apply their consequence on every use);
##   debug builds print a line.
## - Completion (QuestRules.is_complete): every required objective is done and, for a quest that declares
##   approaches, an approach is recorded (lead decision, M7). A quest with approaches whose objectives are
##   all done but with no approach recorded stays active. On completion it queues the recorded approach's
##   consequence, then `on_complete`.
## - complete_objective: only an objective the quest declares, only while it is active; idempotent. Each
##   new objective checks for completion.
## - record_approach: only a declared approach, only while active; it may replace an earlier one, so only
##   the final approach's consequence is queued. A real change checks for completion too, so recording the
##   approach last completes a quest whose objectives are already done.
## - record_outcome: only a declared outcome, on a quest that has started (active, completed or failed).
## - fail and check_fail_conditions: only active quests; queue `on_fail`.
## - Completed and failed are final.

## A quest was started, completed or failed by a rule. Not sent by clear() or load_dict(). The Quests
## autoload logs it in debug builds.
signal status_changed(quest_id: StringName, status: StringName)

## Looked up for every rule; injected by the owner.
var registry: QuestRegistry = null

## Quest id -> its progress. A quest with no entry is inactive.
var _progress: Dictionary[StringName, QuestProgress] = {}
## {"id": StringName, "source": StringName}, oldest first. Not saved: the caller empties it at once.
var _pending: Array[Dictionary] = []
var _revision: int = 0


func _init(quest_registry: QuestRegistry = null) -> void:
	registry = quest_registry


## Bumped by every change that really happens.
func get_revision() -> int:
	return _revision


## QuestStatus.INACTIVE for a quest never started (or unknown).
func status(quest_id: StringName) -> StringName:
	var progress := _find(quest_id)
	return progress.status if progress != null else QuestStatus.INACTIVE


## The recorded approach id, or &"".
func approach(quest_id: StringName) -> StringName:
	var progress := _find(quest_id)
	return progress.approach if progress != null else &""


## The recorded outcome id, or &"".
func outcome(quest_id: StringName) -> StringName:
	var progress := _find(quest_id)
	return progress.outcome if progress != null else &""


func is_objective_done(quest_id: StringName, objective_id: StringName) -> bool:
	var progress := _find(quest_id)
	return progress != null and progress.objectives.has(objective_id)


## The ids of every quest that isn't inactive, in registry order (the journal's order).
func quest_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	if registry == null:
		return ids
	for quest: QuestData in registry.quests:
		if quest != null and status(quest.id) != QuestStatus.INACTIVE and not quest.id in ids:
			ids.append(quest.id)
	return ids


## Starts an inactive quest whose start conditions hold in `view`. A quest already started is left as it
## is, silently; anything else is reported and changes nothing.
func start(quest_id: StringName, view: WorldView) -> void:
	var quest := _quest(quest_id, "start")
	if quest == null:
		return
	if view == null:
		push_error("QuestBook.start(%s): no world view; nothing changed." % quest_id)
		return
	var current := status(quest_id)
	if current != QuestStatus.INACTIVE:
		if OS.is_debug_build():
			print("[quest] start(%s): already %s; nothing to do" % [quest_id, current])
		return
	if not ConditionEvaluator.all_met(quest.start_conditions, view):
		push_warning("QuestBook.start(%s): its start conditions don't hold; nothing changed." % quest_id)
		return
	var progress := QuestProgress.new()
	progress.status = QuestStatus.ACTIVE
	_progress[quest_id] = progress
	_revision += 1
	status_changed.emit(quest_id, QuestStatus.ACTIVE)


## Completes an objective of an active quest; completes the quest if nothing else is missing (QuestRules).
func complete_objective(quest_id: StringName, objective_id: StringName) -> void:
	var quest := _quest(quest_id, "complete_objective")
	if quest == null:
		return
	if quest.find_objective(objective_id) == null:
		push_error("QuestBook.complete_objective(%s): unknown objective '%s'; nothing changed."
				% [quest_id, objective_id])
		return
	if not _is_active(quest_id, "complete_objective"):
		return
	var progress := _find(quest_id)
	if progress.objectives.has(objective_id):
		return
	progress.objectives[objective_id] = true
	_revision += 1
	if QuestRules.is_complete(quest, progress):
		_complete(quest, progress)


## Records (or replaces) the approach of an active quest; completes the quest if that was all it lacked.
func record_approach(quest_id: StringName, approach_id: StringName) -> void:
	var quest := _quest(quest_id, "record_approach")
	if quest == null:
		return
	if quest.find_approach(approach_id) == null:
		push_error("QuestBook.record_approach(%s): unknown approach '%s'; nothing changed." % [quest_id, approach_id])
		return
	if not _is_active(quest_id, "record_approach"):
		return
	var progress := _find(quest_id)
	if progress.approach == approach_id:
		return
	progress.approach = approach_id
	_revision += 1
	if QuestRules.is_complete(quest, progress):
		_complete(quest, progress)


func record_outcome(quest_id: StringName, outcome_id: StringName) -> void:
	var quest := _quest(quest_id, "record_outcome")
	if quest == null:
		return
	if outcome_id.is_empty() or not outcome_id in quest.outcomes:
		push_error("QuestBook.record_outcome(%s): unknown outcome '%s'; nothing changed." % [quest_id, outcome_id])
		return
	var progress := _find(quest_id)
	if progress == null:
		push_error("QuestBook.record_outcome(%s): the quest has not started; nothing changed." % quest_id)
		return
	if progress.outcome != outcome_id:
		progress.outcome = outcome_id
		_revision += 1


func fail(quest_id: StringName) -> void:
	var quest := _quest(quest_id, "fail")
	if quest != null and _is_active(quest_id, "fail"):
		_fail(quest, _find(quest_id))


## Fails every active quest one of whose fail conditions holds in `view`, in registry order.
func check_fail_conditions(view: WorldView) -> void:
	if view == null:
		push_error("QuestBook.check_fail_conditions(): no world view; nothing changed.")
		return
	if registry == null:
		return
	for quest: QuestData in registry.quests:
		if quest != null and status(quest.id) == QuestStatus.ACTIVE and QuestRules.should_fail(quest, view):
			_fail(quest, _find(quest.id))


## The consequences queued by completions and failures, oldest first, as
## {"id": StringName (csq_…), "source": StringName}; the queue is emptied.
func take_pending_consequences() -> Array[Dictionary]:
	var taken := _pending
	_pending = []
	return taken


## Back to a new game: every quest inactive, nothing queued.
func clear() -> void:
	_pending = []
	if _progress.is_empty():
		return
	_progress.clear()
	_revision += 1


## TDD §6.3. The `quests` save section (QuestSaveSection has the shape).
func to_dict() -> Dictionary:
	return QuestSaveSection.write(_progress, registry)


## "" when `data` is a valid `quests` section for `quest_registry`, or the first problem found.
static func validate_dict(data: Dictionary, quest_registry: QuestRegistry) -> String:
	return QuestSaveSection.validate(data, quest_registry)


## Replaces the whole state with `data` (a section validate_dict() accepts), as clear() then load would,
## and empties the queue. Queues nothing: a loaded completion already had its consequences. Refuses
## invalid data with push_error and returns false, changing nothing.
func load_dict(data: Dictionary) -> bool:
	var problem := validate_dict(data, registry)
	if not problem.is_empty():
		push_error("QuestBook.load_dict(): %s; nothing changed." % problem)
		return false
	var before := to_dict()
	_pending = []
	_progress = QuestSaveSection.read(data)
	if to_dict() != before:
		_revision += 1
	return true


func _find(quest_id: StringName) -> QuestProgress:
	return _progress.get(quest_id, null) as QuestProgress


## The quest, or null after reporting a missing registry or an unknown id.
func _quest(quest_id: StringName, method: String) -> QuestData:
	if registry == null:
		push_error("QuestBook.%s(%s): no quest registry; nothing changed." % [method, quest_id])
		return null
	var quest := registry.find(quest_id)
	if quest == null:
		push_error("QuestBook.%s(): unknown quest '%s'; nothing changed." % [method, quest_id])
	return quest


func _is_active(quest_id: StringName, method: String) -> bool:
	var current := status(quest_id)
	if current == QuestStatus.ACTIVE:
		return true
	push_error("QuestBook.%s(%s): the quest is %s, not active; nothing changed." % [method, quest_id, current])
	return false


func _complete(quest: QuestData, progress: QuestProgress) -> void:
	progress.status = QuestStatus.COMPLETED
	_revision += 1
	var recorded: ApproachData = null
	if not progress.approach.is_empty():
		recorded = quest.find_approach(progress.approach)
	if recorded != null:
		_queue(recorded.consequence, quest.id, "approach")
	_queue(quest.on_complete, quest.id, "completed")
	status_changed.emit(quest.id, QuestStatus.COMPLETED)


func _fail(quest: QuestData, progress: QuestProgress) -> void:
	progress.status = QuestStatus.FAILED
	_revision += 1
	_queue(quest.on_fail, quest.id, "failed")
	status_changed.emit(quest.id, QuestStatus.FAILED)


## Queues `consequence_id` from "<quest_id>/<what>"; an empty id queues nothing.
func _queue(consequence_id: StringName, quest_id: StringName, what: String) -> void:
	if not consequence_id.is_empty():
		_pending.append({"id": consequence_id, "source": StringName("%s/%s" % [quest_id, what])})
