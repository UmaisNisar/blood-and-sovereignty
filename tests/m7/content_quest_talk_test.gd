extends GdUnitTestSuite
## Quest path test, Talk approach (quest template field 17; docs/quests/quest_demo_broken_seal.md): from a
## new game, with the real content, read the letter, question the Ferryman, hear the Lamplighter, confront
## the Ferryman with her testimony and settle it. No Senses and no clue but the letter. Asserts the quest
## converged and completed, the field 10 state, the later line, and a save-data round trip.

const Driver := preload("res://tests/m7/content_quest_driver.gd")

var _d: Driver


func before_test() -> void:
	_d = Driver.new(self)
	_d.install()


func after_test() -> void:
	_d.restore()


func test_talk_reaches_the_convergence_and_completes() -> void:
	await _play_talk_path(Driver.WORD)
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("completed")
	assert_str(String(Quests.approach(Driver.QUEST))).is_equal("talk")
	assert_str(String(Quests.outcome(Driver.QUEST))).is_equal("word_given")
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_WITNESS)).is_true()
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_SETTLE)).is_true()
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_EVIDENCE)).is_false()


func test_talk_leaves_its_own_state() -> void:
	await _play_talk_path(Driver.WORD)
	assert_bool(GameState.has_flag(Driver.DEFLECTED)).is_true()
	assert_bool(GameState.has_flag(Driver.TOLD)).is_true()
	assert_bool(GameState.has_item(Driver.LETTER)).is_true()
	assert_bool(GameState.has_item(Driver.NOTEBOOK)).is_false()
	assert_bool(GameState.has_item(Driver.PAGE)).is_false()
	assert_bool(GameState.has_choice(Driver.THREAT)).is_false()


func test_each_step_of_the_talk_path_unlocks_the_next() -> void:
	await _d.read_letter()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")
	await _d.first_talk_with_lamplighter()
	# The gateway: offered with the letter in hand, before the Ferryman has sent Adrian anywhere.
	var step := await _d.open("ferryman", Driver.FERRYMAN)
	assert_array(Driver.texts(step)).is_equal(Driver.M5_FERRYMAN + [Driver.ASK])
	step = await _d.choose(step, Driver.ASK)
	assert_bool(step.is_end).is_true()
	assert_bool(GameState.has_flag(Driver.DEFLECTED)).is_true()
	# Asked once, the gateway is gone, and there is nothing to confront him with yet.
	step = await _d.open("ferryman", Driver.FERRYMAN)
	assert_array(Driver.texts(step)).is_equal(Driver.M5_FERRYMAN)
	# The witness: the Lamplighter now testifies instead of the M5 line, and the objective completes.
	var heard := await _d.listen("lamplighter", Driver.LAMPLIGHTER)
	assert_int(heard.size()).is_equal(3)
	assert_str(heard[1]).contains("went to that door")
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_WITNESS)).is_true()
	assert_bool(GameState.has_flag(Driver.TOLD)).is_true()
	# Told once: the Lamplighter is back to her M5 line.
	assert_array(await _d.listen("lamplighter", Driver.LAMPLIGHTER)) \
			.is_equal(["The ferryman's by the gate. Mind the step; I've not lit that end yet."])
	# The testimony response, and the approach it records before the convergence choice.
	step = await _d.open("ferryman", Driver.FERRYMAN)
	assert_array(Driver.texts(step)).is_equal(Driver.M5_FERRYMAN + [Driver.TESTIMONY])
	step = await _d.choose(step, Driver.TESTIMONY)
	assert_array(Driver.texts(step)).is_equal([Driver.WORD, Driver.WARN])
	assert_str(String(Quests.approach(Driver.QUEST))).is_equal("talk")
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")


func test_the_later_line_reads_the_talk_approach_and_the_outcome() -> void:
	await _play_talk_path(Driver.WORD)
	assert_array(await _d.listen("ferryman", Driver.FERRYMAN)).is_equal([Driver.AFTER_TALK, Driver.AFTER_WORD])


func test_the_warned_off_outcome_changes_the_later_line_and_records_the_threat() -> void:
	await _play_talk_path(Driver.WARN)
	assert_str(String(Quests.outcome(Driver.QUEST))).is_equal("warned_off")
	assert_array(await _d.listen("ferryman", Driver.FERRYMAN)).is_equal([Driver.AFTER_TALK, Driver.AFTER_WARNED])
	var choices := GameState.get_choices()
	assert_int(choices.size()).is_equal(1)
	assert_str(String(choices[0]["tag"])).is_equal(String(Driver.THREAT))
	assert_str(String(choices[0]["source"])).is_equal(String(Driver.FERRYMAN))


## The completed state survives the save sections' JSON round trip (TDD §6.1): the later line is the same.
func test_the_completed_quest_survives_a_save_data_round_trip() -> void:
	await _play_talk_path(Driver.WORD)
	var saved := {"game_state": GameState.to_save_data(), "quests": Quests.to_save_data()}
	var parsed: Variant = JSON.parse_string(JSON.stringify(saved))
	assert_bool(parsed is Dictionary).is_true()
	GameState.reset()
	Quests.reset()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("inactive")
	var data: Dictionary = parsed
	assert_str(Quests.validate_save_data(data["quests"])).is_empty()
	GameState.load_save_data(data["game_state"])
	Quests.load_save_data(data["quests"])
	assert_dict(GameState.to_save_data()).is_equal(saved["game_state"])
	assert_dict(Quests.to_save_data()).is_equal(saved["quests"])
	assert_array(await _d.listen("ferryman", Driver.FERRYMAN)).is_equal([Driver.AFTER_TALK, Driver.AFTER_WORD])


func _play_talk_path(settle: String) -> void:
	await _d.read_letter()
	await _d.first_talk_with_lamplighter()
	await _d.choose(await _d.open("ferryman", Driver.FERRYMAN), Driver.ASK)
	await _d.listen("lamplighter", Driver.LAMPLIGHTER)
	var step := await _d.choose(await _d.open("ferryman", Driver.FERRYMAN), Driver.TESTIMONY)
	step = await _d.choose(step, settle)
	assert_bool(step.is_end).override_failure_message("the settle choice did not end: %s" % step.text).is_true()
