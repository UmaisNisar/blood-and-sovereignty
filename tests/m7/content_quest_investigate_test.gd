extends GdUnitTestSuite
## Quest path test, Investigate approach (quest template field 17; docs/quests/quest_demo_broken_seal.md):
## from a new game, with the real content, find the three clues (the letter, the street notebook, and the
## torn page that only Enhanced Senses reveals), call the Ferryman, confront him with the evidence and
## settle it. Asserts the clue is Senses-only, the quest converged and completed, the field 10 state and the
## later line, which differs from the Talk path's.

const Driver := preload("res://tests/m7/content_quest_driver.gd")

var _d: Driver


func before_test() -> void:
	_d = Driver.new(self)
	_d.install()


func after_test() -> void:
	_d.restore()


func test_the_torn_page_exists_only_under_enhanced_senses() -> void:
	var location := (load(Driver.STUDY) as PackedScene).instantiate() as Location
	add_child(location)
	await get_tree().process_frame
	var page := location.get_node(^"FloorProps/SensesPage") as Node2D
	var inspect := location.get_node(^"FloorProps/SensesPage/InspectPage") as Inspectable
	assert_bool(page.visible).is_false()
	assert_bool(inspect.can_interact()).is_false()
	inspect.interact(null)  # what the Interactor would do if it ever targeted it: nothing
	assert_bool(GameState.has_item(Driver.PAGE)).is_false()
	EventBus.senses_changed.emit(true)
	assert_bool(page.visible).is_true()
	assert_bool(inspect.can_interact()).is_true()
	EventBus.senses_changed.emit(false)
	assert_bool(page.visible).is_false()
	assert_bool(inspect.can_interact()).is_false()
	remove_child(location)
	location.free()


func test_each_clue_gives_its_evidence_item() -> void:
	await _d.read_letter()
	assert_bool(GameState.has_item(Driver.LETTER)).is_true()
	assert_bool(GameState.has_flag(&"flag_demo_read_letter")).is_true()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")
	await _d.find_notebook()
	assert_bool(GameState.has_item(Driver.NOTEBOOK)).is_true()
	assert_bool(await _d.inspect(Driver.STUDY, ^"FloorProps/SensesPage/InspectPage")).is_false()
	assert_bool(GameState.has_item(Driver.PAGE)).override_failure_message("found without Senses").is_false()
	assert_bool(await _d.find_page()).is_true()
	assert_bool(GameState.has_item(Driver.PAGE)).is_true()


func test_the_evidence_unlocks_the_response_and_records_investigate() -> void:
	await _find_all_clues()
	await _d.first_talk_with_lamplighter(Driver.INVESTIGATIVE)
	var step := await _d.open("ferryman", Driver.FERRYMAN)
	assert_array(Driver.texts(step)).is_equal(Driver.M5_FERRYMAN + [Driver.ASK, Driver.EVIDENCE])
	assert_int(step.responses.size()).is_less_equal(DialogueBox.MAX_RESPONSES)
	step = await _d.choose(step, Driver.EVIDENCE)
	assert_array(Driver.texts(step)).is_equal([Driver.WORD, Driver.WARN])
	assert_str(String(Quests.approach(Driver.QUEST))).is_equal("investigate")
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_EVIDENCE)).is_true()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")


func test_investigate_reaches_the_convergence_and_completes() -> void:
	await _play_investigate_path(Driver.WARN)
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("completed")
	assert_str(String(Quests.approach(Driver.QUEST))).is_equal("investigate")
	assert_str(String(Quests.outcome(Driver.QUEST))).is_equal("warned_off")
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_EVIDENCE)).is_true()
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_SETTLE)).is_true()
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_WITNESS)).is_false()


func test_investigate_leaves_its_own_state() -> void:
	await _play_investigate_path(Driver.WARN)
	assert_bool(GameState.has_item(Driver.LETTER)).is_true()
	assert_bool(GameState.has_item(Driver.NOTEBOOK)).is_true()
	assert_bool(GameState.has_item(Driver.PAGE)).is_true()
	assert_bool(GameState.has_flag(Driver.DEFLECTED)).is_false()
	assert_bool(GameState.has_flag(Driver.TOLD)).is_false()
	assert_bool(GameState.has_choice(Driver.THREAT)).is_true()


func test_the_later_line_reads_the_investigate_approach_and_the_outcome() -> void:
	await _play_investigate_path(Driver.WORD)
	var later := await _d.listen("ferryman", Driver.FERRYMAN)
	assert_array(later).is_equal([Driver.AFTER_INVESTIGATE, Driver.AFTER_WORD])
	assert_str(later[0]).is_not_equal(Driver.AFTER_TALK)


func _find_all_clues() -> void:
	await _d.read_letter()
	await _d.find_notebook()
	await _d.find_page()


func _play_investigate_path(settle: String) -> void:
	await _find_all_clues()
	await _d.first_talk_with_lamplighter(Driver.INVESTIGATIVE)
	var step := await _d.choose(await _d.open("ferryman", Driver.FERRYMAN), Driver.EVIDENCE)
	step = await _d.choose(step, settle)
	assert_bool(step.is_end).override_failure_message("the settle choice did not end: %s" % step.text).is_true()
