extends GdUnitTestSuite
## The M7 bridge methods (has_item, quest_status_is, quest_approach_is, quest_outcome_is) read GameState and
## Quests, pass the dialogue lint, and work in a real conversation through DialogueSession and Dialogue
## Manager, its run-time filter included: a line chosen by a quest's status, a response offered only with
## an item, and a line chosen by the approach a response just recorded. GameState and Quests use the
## fixture registries and are reset around every test.

const Fixtures := preload("res://tests/m7/integration_fixtures.gd")
const DialogueLint := preload("res://tests/m5/dialogue_lint.gd")
const FIXTURE := "res://tests/m7/fixtures/integration_evidence.dialogue"
const SPEAKER := &"char_demo_lamplighter"
const CASE := Fixtures.CASE

var _fixtures := Fixtures.new()


func before_test() -> void:
	_fixtures.install()


func after_test() -> void:
	_fixtures.restore()


func _start_case() -> void:
	var effects: Array[StoryEffectData] = [Fixtures.effect(StoryEffectData.Type.START_QUEST, CASE)]
	GameState.apply_effects(effects, Fixtures.SOURCE)


func _texts(step: DialogueStep) -> Array[String]:
	var texts: Array[String] = []
	for response: DialogueResponseView in step.responses:
		texts.append(response.text)
	return texts


func test_has_item_reads_game_state() -> void:
	var bridge := StoryBridge.new(&"test")
	assert_bool(bridge.has_item("item_test_letter")).is_false()
	GameState.add_item(Fixtures.ITEM)
	assert_bool(bridge.has_item("item_test_letter")).is_true()
	assert_bool(bridge.has_item("item_test_key")).is_false()


func test_quest_status_is_reads_quests() -> void:
	var bridge := StoryBridge.new(&"test")
	assert_bool(bridge.quest_status_is("quest_test_case", "inactive")).is_true()
	assert_bool(bridge.quest_status_is("quest_test_case", "active")).is_false()
	_start_case()
	assert_bool(bridge.quest_status_is("quest_test_case", "active")).is_true()
	assert_bool(bridge.quest_status_is("quest_test_case", "inactive")).is_false()


func test_quest_approach_and_outcome_read_quests() -> void:
	var bridge := StoryBridge.new(&"test")
	_start_case()
	assert_bool(bridge.quest_approach_is("quest_test_case", "talk")).is_false()
	assert_bool(bridge.quest_outcome_is("quest_test_case", "spared")).is_false()
	assert_bool(bridge.quest_approach_is("quest_test_case", "")).override_failure_message("none recorded") \
			.is_false()
	var effects: Array[StoryEffectData] = [
		Fixtures.effect(StoryEffectData.Type.RECORD_APPROACH, CASE, Fixtures.TALK),
		Fixtures.effect(StoryEffectData.Type.RECORD_OUTCOME, CASE, Fixtures.SPARED),
	]
	GameState.apply_effects(effects, Fixtures.SOURCE)
	assert_bool(bridge.quest_approach_is("quest_test_case", "talk")).is_true()
	assert_bool(bridge.quest_approach_is("quest_test_case", "investigate")).is_false()
	assert_bool(bridge.quest_outcome_is("quest_test_case", "spared")).is_true()
	assert_bool(bridge.quest_outcome_is("quest_test_case", "exposed")).is_false()


## The fixture is valid dialogue: the lint, given the fixture registries, accepts every M7 query in it.
func test_the_fixture_passes_the_lint() -> void:
	var lint := DialogueLint.new(load(IdRegistry.FLAGS_PATH) as IdRegistry,
			load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry, Fixtures.consequences(),
			load(CharacterRegistry.PATH) as CharacterRegistry, Fixtures.items(), Fixtures.quests())
	assert_array(Array(lint.check_file(FIXTURE))).is_empty()


func test_without_the_letter_only_the_unconditional_response_is_offered() -> void:
	var session := DialogueSession.new()
	var step := await session.start(load(FIXTURE), "start", SPEAKER)
	assert_str(step.text).is_equal("No case is open.")
	step = await session.advance()
	assert_array(_texts(step)).is_equal(["Nothing yet."])
	step = await session.choose(0)
	assert_str(step.text).is_equal("Come back with something.")
	step = await session.advance()
	assert_bool(step.is_end).is_true()


## The quest's status picks the first line; the letter unlocks a response, whose consequence records an
## approach that the next line reads in the same conversation.
func test_the_letter_unlocks_a_response_whose_approach_the_next_line_reads() -> void:
	_start_case()
	GameState.add_item(Fixtures.ITEM)
	var session := DialogueSession.new()

	var step := await session.start(load(FIXTURE), "start", SPEAKER)
	assert_str(step.text).is_equal("The case is open.")
	step = await session.advance()
	assert_array(_texts(step)).is_equal(["Show the letter.", "Nothing yet."])
	assert_str(String(step.responses[0].approach)).is_equal("investigative")
	step = await session.choose(0)

	assert_str(step.text).is_equal("So you went looking.")
	assert_str(String(Quests.approach(CASE))).is_equal("investigate")
	assert_bool(Quests.is_objective_done(CASE, Fixtures.CLUE)).is_true()
	step = await session.advance()
	assert_bool(step.is_end).is_true()


func test_a_recorded_outcome_picks_its_line() -> void:
	_start_case()
	var effects: Array[StoryEffectData] = [Fixtures.effect(StoryEffectData.Type.RECORD_OUTCOME, CASE,
			Fixtures.SPARED)]
	GameState.apply_effects(effects, Fixtures.SOURCE)
	var session := DialogueSession.new()
	await session.start(load(FIXTURE), "start", SPEAKER)
	await session.advance()
	var step := await session.choose(0)
	assert_str(step.text).is_equal("You let them go.")
	await session.advance()
	assert_bool(session.is_finished()).is_true()
