extends RefCounted
## In-memory operations and consequences for tests/m9/operation_*, night_* and dawn_*: never the real
## content (agent C3 writes it in parallel). Nothing here is saved; `install()` puts the consequence registry
## into GameState and resets the story state; `restore()` puts back what was there.
##
## PLAY (T1): success when FLAG_WON is set; failure when FLAG_LOST is; partial when FLAG_CLUE is. Its start
## consequence sets FLAG_STARTED; each result has an outcome with its own resource changes, and success
## applies CSQ_PAID (sets FLAG_PAID). LOCKED (T2) is on the board only once FLAG_UNLOCK is set.
## EASY, MID and HARD (T5) have difficulty 2, 3 and 4, so the demo assignee (rating 2, steady) gets success,
## partial and failure with no intel. REPEAT (T5, difficulty 1) is repeatable; it has no outcomes.

const PLAY := &"op_test_play"
const LOCKED := &"op_test_locked"
const EASY := &"op_test_easy"
const MID := &"op_test_mid"
const HARD := &"op_test_hard"
const REPEAT := &"op_test_repeat"

const FLAG_WON := &"flag_test_op_won"
const FLAG_LOST := &"flag_test_op_lost"
const FLAG_CLUE := &"flag_test_op_clue"
const FLAG_STARTED := &"flag_test_op_started"
const FLAG_PAID := &"flag_test_op_paid"
const FLAG_EASY_DONE := &"flag_test_easy_done"
const FLAG_UNLOCK := &"flag_test_op_unlock"
const CSQ_START := &"csq_test_op_start"
const CSQ_PAID := &"csq_test_op_paid"
const CSQ_EASY := &"csq_test_easy_done"

var _saved_consequences: ConsequenceRegistry = null


static func operations() -> OperationRegistry:
	var registry := OperationRegistry.new()
	var play := _operation(PLAY, OperationData.Template.INVESTIGATION)
	play.start_consequence = CSQ_START
	play.success_conditions = [_flag(FLAG_WON)]
	play.failure_conditions = [_flag(FLAG_LOST)]
	play.progress_conditions = [_flag(FLAG_CLUE)]
	play.outcomes = [
		_outcome(OperationResult.SUCCESS, "Play won.", 25, 10, 5, CSQ_PAID),
		_outcome(OperationResult.PARTIAL, "Play half.", 5, 0, 2, &""),
		_outcome(OperationResult.FAILURE, "Play lost.", -10, -5, 8, &""),
	]
	var locked := _operation(LOCKED, OperationData.Template.INFILTRATION)
	locked.requirements = [_flag(FLAG_UNLOCK)]
	locked.success_conditions = [_flag(FLAG_WON)]
	var easy := _assignment(EASY, 2)
	easy.outcomes = [_outcome(OperationResult.SUCCESS, "Easy done.", 12, 3, 1, CSQ_EASY)]
	var mid := _assignment(MID, 3)
	mid.outcomes = [_outcome(OperationResult.PARTIAL, "Mid half.", 4, 0, 0, &"")]
	var hard := _assignment(HARD, 4)
	hard.outcomes = [_outcome(OperationResult.FAILURE, "Hard failed.", 0, -2, 3, &"")]
	var repeat := _assignment(REPEAT, 1)
	repeat.repeatable = true
	registry.operations = [play, locked, easy, mid, hard, repeat]
	return registry


static func consequences() -> ConsequenceRegistry:
	var registry := ConsequenceRegistry.new()
	registry.consequences = [_sets(CSQ_START, FLAG_STARTED), _sets(CSQ_PAID, FLAG_PAID),
			_sets(CSQ_EASY, FLAG_EASY_DONE)]
	return registry


func install() -> void:
	_saved_consequences = GameState.consequence_registry
	GameState.consequence_registry = consequences()
	GameState.reset()


func restore() -> void:
	GameState.reset()
	GameState.consequence_registry = _saved_consequences


static func _operation(id: StringName, template: OperationData.Template) -> OperationData:
	var operation := OperationData.new()
	operation.id = id
	operation.title = "Title of %s" % id
	operation.template = template
	operation.location_id = &"loc_router_a"
	return operation


static func _assignment(id: StringName, difficulty: int) -> OperationData:
	var operation := _operation(id, OperationData.Template.ASSIGNMENT)
	operation.location_id = &""
	operation.difficulty = difficulty
	return operation


static func _outcome(result: StringName, text: String, money: int, blood: int, notoriety: int,
		consequence: StringName) -> OutcomeData:
	var outcome := OutcomeData.new()
	outcome.result = result
	outcome.report_text = text
	outcome.money = money
	outcome.blood_reserve = blood
	outcome.notoriety = notoriety
	outcome.consequence = consequence
	return outcome


static func _flag(id: StringName) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = id
	return condition


static func _sets(id: StringName, flag: StringName) -> ConsequenceData:
	var effect := StoryEffectData.new()
	effect.type = StoryEffectData.Type.SET_FLAG
	effect.subject = flag
	var consequence := ConsequenceData.new()
	consequence.id = id
	consequence.story_effects = [effect]
	return consequence
