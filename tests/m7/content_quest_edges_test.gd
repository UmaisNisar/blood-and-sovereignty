extends GdUnitTestSuite
## Edge cases of the greybox quest quest_demo_broken_seal (docs/quests/quest_demo_broken_seal.md, field 17)
## with the real content: clues found in any order, the conditions on each quest response, both approaches
## prepared at once, repeated inspections after completion, and the witness's Level 1 variants.

const Driver := preload("res://tests/m7/content_quest_driver.gd")

var _d: Driver


func before_test() -> void:
	_d = Driver.new(self)
	_d.install()


func after_test() -> void:
	_d.restore()


## Finding the notebook and the page before reading the letter loses nothing: the inspections only give
## items, the evidence response waits for the quest, and the quest still completes through it.
func test_clues_found_before_the_letter_still_complete_the_quest() -> void:
	await _d.find_notebook()
	assert_bool(await _d.find_page()).is_true()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("inactive")
	assert_bool(GameState.has_item(Driver.NOTEBOOK) and GameState.has_item(Driver.PAGE)).is_true()
	await _d.first_talk_with_lamplighter()
	assert_array(Driver.texts(await _d.open("ferryman", Driver.FERRYMAN))).is_equal(Driver.M5_FERRYMAN)
	await _d.read_letter()
	var step := await _d.open("ferryman", Driver.FERRYMAN)
	assert_array(Driver.texts(step)).is_equal(Driver.M5_FERRYMAN + [Driver.ASK, Driver.EVIDENCE])
	step = await _d.choose(await _d.choose(step, Driver.EVIDENCE), Driver.WORD)
	assert_bool(step.is_end).is_true()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("completed")
	assert_str(String(Quests.approach(Driver.QUEST))).is_equal("investigate")


## The evidence response needs the quest active and both the page and the notebook.
func test_the_evidence_response_needs_both_clues() -> void:
	await _d.read_letter()
	await _d.first_talk_with_lamplighter()
	await _d.find_notebook()
	assert_array(Driver.texts(await _d.open("ferryman", Driver.FERRYMAN))).not_contains([Driver.EVIDENCE])
	GameState.reset()
	Quests.reset()
	await _d.read_letter()
	await _d.first_talk_with_lamplighter()
	await _d.find_page()
	assert_array(Driver.texts(await _d.open("ferryman", Driver.FERRYMAN))).not_contains([Driver.EVIDENCE])
	await _d.find_notebook()
	assert_array(Driver.texts(await _d.open("ferryman", Driver.FERRYMAN))).contains([Driver.EVIDENCE])


## The Talk gateway asks about a letter Adrian holds: with the quest started some other way (the debug
## menu) and no letter, the Ferryman offers only his M5 responses.
func test_the_talk_gateway_needs_the_letter() -> void:
	var start: Array[StoryEffectData] = [_effect(StoryEffectData.Type.START_QUEST, Driver.QUEST)]
	GameState.apply_effects(start, &"content_test")
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")
	await _d.first_talk_with_lamplighter()
	assert_array(Driver.texts(await _d.open("ferryman", Driver.FERRYMAN))).is_equal(Driver.M5_FERRYMAN)


## With the testimony and the evidence both in hand, both responses are offered (four rows, the box's
## maximum) and the one used is the approach recorded.
func test_with_both_approaches_prepared_the_response_used_is_recorded() -> void:
	await _d.read_letter()
	await _d.find_notebook()
	await _d.find_page()
	await _d.first_talk_with_lamplighter()
	await _d.choose(await _d.open("ferryman", Driver.FERRYMAN), Driver.ASK)
	await _d.listen("lamplighter", Driver.LAMPLIGHTER)
	var step := await _d.open("ferryman", Driver.FERRYMAN)
	assert_array(Driver.texts(step)).is_equal(Driver.M5_FERRYMAN + [Driver.TESTIMONY, Driver.EVIDENCE])
	assert_int(step.responses.size()).is_equal(DialogueBox.MAX_RESPONSES)
	await _d.choose(await _d.choose(step, Driver.TESTIMONY), Driver.WORD)
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("completed")
	assert_str(String(Quests.approach(Driver.QUEST))).is_equal("talk")
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_EVIDENCE)).is_false()


## Inspectables apply their consequence on every use (M5 plan D14). After completion, using every clue again
## changes no story or quest state (starting a started quest is a silent no-op).
func test_using_the_clues_again_after_completion_changes_nothing() -> void:
	await _d.read_letter()
	await _d.find_notebook()
	await _d.find_page()
	await _d.first_talk_with_lamplighter()
	await _d.choose(await _d.choose(await _d.open("ferryman", Driver.FERRYMAN), Driver.EVIDENCE), Driver.WARN)
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("completed")
	var story_before := GameState.to_save_data()
	var quests_before := Quests.to_save_data()
	await _d.read_letter()
	await _d.find_notebook()
	await _d.find_page()
	assert_dict(GameState.to_save_data()).is_equal(story_before)
	assert_dict(Quests.to_save_data()).is_equal(quests_before)


## The witness says the same thing in each attitude M5 can leave (Level 1), and each completes the Talk
## objective.
func test_the_witness_testifies_in_every_attitude() -> void:
	var testimonies: Dictionary[String, String] = {}
	for first: String in [Driver.EMPATHETIC, "Come down off the ladder. I'd rather not ask twice.", Driver.INVESTIGATIVE]:
		GameState.reset()
		Quests.reset()
		await _d.read_letter()
		await _d.first_talk_with_lamplighter(first)
		await _d.choose(await _d.open("ferryman", Driver.FERRYMAN), Driver.ASK)
		var heard := await _d.listen("lamplighter", Driver.LAMPLIGHTER)
		assert_int(heard.size()).is_equal(3)
		assert_str(heard[1]).contains("letter")
		assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_WITNESS)).is_true()
		testimonies[String(GameState.get_attitude(Driver.LAMPLIGHTER))] = heard[1]
	assert_array(testimonies.keys()).contains_exactly_in_any_order(["cooperative", "fearful", "neutral"])
	assert_int(testimonies.values().size()).is_equal(3)
	assert_str(testimonies["cooperative"]).is_not_equal(testimonies["fearful"])
	assert_str(testimonies["cooperative"]).is_not_equal(testimonies["neutral"])
	assert_str(testimonies["fearful"]).is_not_equal(testimonies["neutral"])


func _effect(type: StoryEffectData.Type, subject: StringName) -> StoryEffectData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	return effect
