extends RefCounted
## In-memory content for tests/m7/integration_*: items, quests and consequences that exercise every M7
## condition and effect, the follow-ups and the depth cap. Not game content: nothing here is saved, and
## the real registries are never touched. `install()` puts the registries into GameState and Quests and
## resets both; `restore()` puts back what was there.
##
## The case quest (CASE): two approaches, `talk` (objective WITNESS) and `investigate` (objective CLUE),
## converging on CONFRONT; an optional NOTE; outcomes `spared` and `exposed`; it fails when FLAG_BLOWN is
## set. Each approach's consequence records a choice tag and an outcome; `on_complete` records CLOSED and
## takes the letter back; `on_fail` records LOST and starts the recovery quest. The chain quests complete
## each other in turn, one round of follow-ups per link, to test the round limit; the cascade quests fail
## each other in turn, one fail pass per link.

const SOURCE := &"dlg_test_source"
const FLAG := &"flag_test_a"
const FLAG_BLOWN := &"flag_test_case_blown"
const ITEM := &"item_test_letter"
const OTHER_ITEM := &"item_test_key"

const CASE := &"quest_test_case"
const GATED := &"quest_test_gated"
const RECOVERY := &"quest_test_recovery"
const TALK := &"talk"
const INVESTIGATE := &"investigate"
const SPARED := &"spared"
const EXPOSED := &"exposed"
const CLUE := &"obj_test_clue"
const WITNESS := &"obj_test_witness"
const CONFRONT := &"obj_test_confront"
const NOTE := &"obj_test_note"
const GATED_DONE := &"obj_test_gated_done"
const RECOVERED := &"obj_test_recovered"
const CHAIN_OBJECTIVE := &"obj_test_chain"
## Quests chain 1 to CHAIN_LENGTH: completing one completes the next in the next round of follow-ups.
## Longer than 8 rounds on purpose: the old fixed cap cut such chains (M7 review).
const CHAIN_LENGTH := 12
## Three quests that fail in a cascade, registered C, B, A, so one fail pass can't fail them all: A fails
## when FLAG_ALARM is set, B when A has failed, C when B has failed. Only C has an `on_fail`.
const CASCADE_A := &"quest_test_cascade_a"
const CASCADE_B := &"quest_test_cascade_b"
const CASCADE_C := &"quest_test_cascade_c"
const FLAG_ALARM := &"flag_test_alarm"
const TAG_CASCADE := &"tag_test_cascade"

const TAG_FINISHED := &"tag_test_finished"
const TAG_TALK := &"tag_test_talk"
const TAG_INVESTIGATE := &"tag_test_investigate"
const TAG_CLOSED := &"tag_test_closed"
const TAG_LOST := &"tag_test_lost"

## The sources QuestBook gives its follow-ups ("<quest>/<why>").
const FROM_APPROACH := &"quest_test_case/approach"
const FROM_COMPLETED := &"quest_test_case/completed"
const FROM_FAILED := &"quest_test_case/failed"

var _saved_consequences: ConsequenceRegistry = null
var _saved_quests: QuestRegistry = null


## Collects every error and printed message Godot reports while it is attached.
class Log extends Logger:
	var errors: PackedStringArray = []
	var messages: PackedStringArray = []
	var _mutex := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		errors.append("%s %s" % [code, rationale])
		_mutex.unlock()

	func _log_message(message: String, _error: bool) -> void:
		_mutex.lock()
		messages.append(message)
		_mutex.unlock()

	func errors_containing(text: String) -> int:
		return _count(errors, text)

	func messages_containing(text: String) -> int:
		return _count(messages, text)

	func _count(lines: PackedStringArray, text: String) -> int:
		_mutex.lock()
		var count := 0
		for line: String in lines:
			if text in line:
				count += 1
		_mutex.unlock()
		return count


## Puts the fixture registries into GameState and Quests and starts both from a new game.
func install() -> void:
	_saved_consequences = GameState.consequence_registry
	_saved_quests = Quests.registry
	GameState.consequence_registry = consequences()
	Quests.registry = quests()
	GameState.reset()
	Quests.reset()


## Back to a new game, with the registries that were there before install().
func restore() -> void:
	GameState.reset()
	Quests.reset()
	GameState.consequence_registry = _saved_consequences
	Quests.registry = _saved_quests


static func effect(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	var story_effect := StoryEffectData.new()
	story_effect.type = type
	story_effect.subject = subject
	story_effect.value = value
	return story_effect


static func consequence(id: StringName, effects: Array[StoryEffectData]) -> ConsequenceData:
	var bundle := ConsequenceData.new()
	bundle.id = id
	bundle.story_effects = effects
	return bundle


static func condition(type: ConditionData.Type, subject: StringName, values: Array[StringName] = [],
		negate: bool = false) -> ConditionData:
	var data := ConditionData.new()
	data.type = type
	data.subject = subject
	data.values = values
	data.negate = negate
	return data


static func items() -> ItemRegistry:
	var registry := ItemRegistry.new()
	for id: StringName in [ITEM, OTHER_ITEM]:
		var item := ItemData.new()
		item.id = id
		item.display_name = String(id)
		registry.items.append(item)
	return registry


static func quests() -> QuestRegistry:
	var registry := QuestRegistry.new()
	var case_quest := _quest(CASE, [_objective(CLUE), _objective(WITNESS), _objective(CONFRONT), _objective(NOTE, true)])
	case_quest.approaches = [_approach(TALK, [WITNESS], &"csq_test_talk_done"),
			_approach(INVESTIGATE, [CLUE], &"csq_test_investigate_done")]
	case_quest.outcomes = [SPARED, EXPOSED]
	case_quest.on_complete = &"csq_test_case_closed"
	case_quest.on_fail = &"csq_test_case_lost"
	case_quest.fail_conditions = [condition(ConditionData.Type.FLAG_SET, FLAG_BLOWN)]
	registry.quests.append(case_quest)
	var gated := _quest(GATED, [_objective(GATED_DONE)])
	gated.start_conditions = [condition(ConditionData.Type.ITEM_HELD, ITEM)]
	registry.quests.append(gated)
	registry.quests.append(_quest(RECOVERY, [_objective(RECOVERED)]))
	var failed: Array[StringName] = [QuestStatus.FAILED]
	var cascade_c := _quest(CASCADE_C, [_objective(&"obj_test_cascade")])
	cascade_c.fail_conditions = [condition(ConditionData.Type.QUEST_STATUS_IN, CASCADE_B, failed)]
	cascade_c.on_fail = &"csq_test_cascade_done"
	var cascade_b := _quest(CASCADE_B, [_objective(&"obj_test_cascade")])
	cascade_b.fail_conditions = [condition(ConditionData.Type.QUEST_STATUS_IN, CASCADE_A, failed)]
	var cascade_a := _quest(CASCADE_A, [_objective(&"obj_test_cascade")])
	cascade_a.fail_conditions = [condition(ConditionData.Type.FLAG_SET, FLAG_ALARM)]
	registry.quests.append_array([cascade_c, cascade_b, cascade_a])
	for link: int in range(1, CHAIN_LENGTH + 1):
		var chain := _quest(chain_quest(link), [_objective(CHAIN_OBJECTIVE)])
		if link < CHAIN_LENGTH:
			chain.on_complete = chain_consequence(link + 1)
		registry.quests.append(chain)
	return registry


static func consequences() -> ConsequenceRegistry:
	var registry := ConsequenceRegistry.new()
	registry.consequences = [
		consequence(&"csq_test_bundle", [_set_flag(FLAG), _give(ITEM), _start(CASE), _approach_effect(CASE, TALK)]),
		consequence(&"csq_test_finish_talk", [_complete(CASE, WITNESS), _complete(CASE, CONFRONT),
				_choice(TAG_FINISHED)]),
		consequence(&"csq_test_talk_done", [_choice(TAG_TALK), _outcome(CASE, SPARED)]),
		consequence(&"csq_test_investigate_done", [_choice(TAG_INVESTIGATE), _outcome(CASE, EXPOSED)]),
		consequence(&"csq_test_case_closed", [_choice(TAG_CLOSED),
				effect(StoryEffectData.Type.TAKE_ITEM, ITEM)]),
		consequence(&"csq_test_case_lost", [_choice(TAG_LOST), _start(RECOVERY)]),
		consequence(&"csq_test_blow_cover", [_set_flag(FLAG_BLOWN)]),
		consequence(&"csq_test_sound_alarm", [_set_flag(FLAG_ALARM)]),
		consequence(&"csq_test_cascade_done", [_choice(TAG_CASCADE)]),
		consequence(&"csq_test_show_letter", [_approach_effect(CASE, INVESTIGATE), _complete(CASE, CLUE)]),
	]
	for link: int in range(1, CHAIN_LENGTH + 1):
		registry.consequences.append(consequence(chain_consequence(link),
				[_start(chain_quest(link)), _complete(chain_quest(link), CHAIN_OBJECTIVE)]))
	return registry


static func chain_quest(link: int) -> StringName:
	return StringName("quest_test_chain_%d" % link)


## Starts chain quest `link` and completes it at once.
static func chain_consequence(link: int) -> StringName:
	return StringName("csq_test_chain_%d" % link)


## The choice record's tags and sources, oldest first: [[tag, source], …].
static func choice_trail() -> Array:
	var trail: Array = []
	for entry: Dictionary in GameState.get_choices():
		trail.append([entry["tag"], entry["source"]])
	return trail


static func _quest(id: StringName, objectives: Array[ObjectiveData]) -> QuestData:
	var quest := QuestData.new()
	quest.id = id
	quest.title = String(id)
	quest.objectives = objectives
	# The convergence objective is the one in no approach; for these fixtures, the third or the only one.
	quest.convergence_objective = objectives[2].id if objectives.size() > 2 else objectives[0].id
	return quest


static func _objective(id: StringName, optional: bool = false) -> ObjectiveData:
	var objective := ObjectiveData.new()
	objective.id = id
	objective.optional = optional
	return objective


static func _approach(id: StringName, objectives: Array[StringName], consequence_id: StringName) -> ApproachData:
	var approach := ApproachData.new()
	approach.id = id
	approach.verb = id
	approach.objectives = objectives
	approach.consequence = consequence_id
	return approach


static func _set_flag(id: StringName) -> StoryEffectData:
	return effect(StoryEffectData.Type.SET_FLAG, id)


static func _give(id: StringName) -> StoryEffectData:
	return effect(StoryEffectData.Type.GIVE_ITEM, id)


static func _choice(tag: StringName) -> StoryEffectData:
	return effect(StoryEffectData.Type.RECORD_CHOICE, tag)


static func _start(quest_id: StringName) -> StoryEffectData:
	return effect(StoryEffectData.Type.START_QUEST, quest_id)


static func _complete(quest_id: StringName, objective_id: StringName) -> StoryEffectData:
	return effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, quest_id, objective_id)


static func _approach_effect(quest_id: StringName, approach_id: StringName) -> StoryEffectData:
	return effect(StoryEffectData.Type.RECORD_APPROACH, quest_id, approach_id)


static func _outcome(quest_id: StringName, outcome_id: StringName) -> StoryEffectData:
	return effect(StoryEffectData.Type.RECORD_OUTCOME, quest_id, outcome_id)
