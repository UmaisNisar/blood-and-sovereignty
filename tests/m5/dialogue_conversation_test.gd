extends GdUnitTestSuite
## The demo yard conversation (M5 plan §3), driven headless through DialogueSession by response index,
## against the real GameState, registries and dialogue file (TDD §8.4.4 criterion 4).

const DIALOGUE := "res://content/dialogue/demo_yard.dialogue"
const LAMPLIGHTER := &"char_demo_lamplighter"
const FERRYMAN := &"char_demo_ferryman"
## The first conversation's responses, in file order, when the letter has been read.
const EMPATHETIC := 0
const DIPLOMATIC := 1
const INTIMIDATING := 2
const INVESTIGATIVE := 3
const MAX_LINE := 140

var _session: DialogueSession


func before_test() -> void:
	GameState.reset()
	_session = DialogueSession.new()


func after_test() -> void:
	GameState.reset()


func test_first_conversation_offers_three_approaches_without_the_letter() -> void:
	var step := await _to_choice(await _open(&"lamplighter", LAMPLIGHTER))
	assert_array(_approaches(step)).contains_exactly([&"empathetic", &"diplomatic", &"intimidating"])


func test_the_letter_unlocks_an_investigative_response() -> void:
	GameState.apply_consequence(&"csq_demo_read_letter", &"test")
	var step := await _to_choice(await _open(&"lamplighter", LAMPLIGHTER))
	assert_array(_approaches(step)).contains_exactly([&"empathetic", &"diplomatic", &"intimidating", &"investigative"])


func test_empathetic_and_diplomatic_leave_the_same_state() -> void:
	await _play_first(EMPATHETIC)
	var after_empathetic := GameState.to_save_data()
	GameState.reset()
	await _play_first(DIPLOMATIC)
	assert_dict(GameState.to_save_data()).is_equal(after_empathetic)
	assert_str(String(GameState.get_attitude(LAMPLIGHTER))).is_equal("cooperative")
	assert_bool(GameState.has_choice(&"threatened_innocent")).is_false()


func test_intimidating_leaves_fear_and_records_the_threat() -> void:
	await _play_first(INTIMIDATING)
	assert_str(String(GameState.get_attitude(LAMPLIGHTER))).is_equal("fearful")
	var choices := GameState.get_choices()
	assert_int(choices.size()).is_equal(1)
	assert_str(String(choices[0]["tag"])).is_equal("threatened_innocent")
	assert_str(String(choices[0]["source"])).is_equal(String(LAMPLIGHTER))


func test_every_first_conversation_ends_by_calling_the_ferryman() -> void:
	for index: int in [EMPATHETIC, DIPLOMATIC, INTIMIDATING, INVESTIGATIVE]:
		GameState.reset()
		GameState.apply_consequence(&"csq_demo_read_letter", &"test")
		assert_bool(GameState.has_flag(&"flag_demo_ferryman_called")).is_false()
		await _play_first(index)
		assert_bool(GameState.has_flag(&"flag_demo_ferryman_called")) \
				.override_failure_message("response %d did not call the ferryman" % index).is_true()
		assert_bool(_session.is_finished()).is_true()


func test_the_attitude_changes_the_lamplighter_s_next_line() -> void:
	var opening := (await _open(&"lamplighter", LAMPLIGHTER)).text
	var later := {}
	for index: int in [EMPATHETIC, INTIMIDATING, INVESTIGATIVE]:
		GameState.reset()
		GameState.apply_consequence(&"csq_demo_read_letter", &"test")
		await _play_first(index)
		var step := await _open(&"lamplighter", LAMPLIGHTER)
		assert_array(step.responses).is_empty()
		assert_str(step.text).is_not_equal(opening)
		later[index] = step.text
		assert_bool((await _session.advance()).is_end).is_true()
	assert_int(later.values().size()).is_equal(3)
	assert_str(later[EMPATHETIC]).is_not_equal(later[INTIMIDATING])
	assert_str(later[INVESTIGATIVE]).is_not_equal(later[EMPATHETIC])
	assert_str(later[INVESTIGATIVE]).is_not_equal(later[INTIMIDATING])


func test_the_ferryman_has_heard_about_a_threat() -> void:
	var calm := await _open(&"ferryman", FERRYMAN)
	assert_str(calm.speaker_name).is_equal("Ferryman")
	await _play_first(INTIMIDATING)
	var wary := await _open(&"ferryman", FERRYMAN)
	assert_str(wary.text).is_not_equal(calm.text)
	assert_array(_approaches(wary)).contains_exactly([&"diplomatic", &"sarcastic"])
	var state_before := GameState.to_save_data()
	var reply := await _session.choose(1)
	assert_str(String(reply.speaker_id)).is_equal(String(FERRYMAN))
	assert_bool((await _session.advance()).is_end).is_true()
	assert_dict(GameState.to_save_data()).is_equal(state_before)


func test_speakers_resolve_to_names_and_portraits() -> void:
	var step := await _open(&"lamplighter", LAMPLIGHTER)
	assert_str(String(step.speaker_id)).is_equal(String(LAMPLIGHTER))
	assert_str(step.speaker_name).is_equal("Lamplighter")
	assert_object(step.portrait).is_null()
	step = await _session.advance()
	assert_str(String(step.speaker_id)).is_equal("char_adrian")
	assert_str(step.speaker_name).is_equal("Adrian")
	assert_object(step.portrait).is_same(load("res://assets/portraits/portrait_adrian.png"))


## Determinism (TDD §8.4.3): the same choices give the same conversation even when the runner's random
## generator is seeded differently, so no line, response or consequence depends on a roll. Any random
## construct the lint missed would make the two transcripts differ.
func test_the_same_choices_give_the_same_conversation_under_any_seed() -> void:
	DialogueManager.reseed_randomizer(1)
	var first := await _transcript(INTIMIDATING)
	var state_after_first := GameState.to_save_data()
	GameState.reset()
	DialogueManager.reseed_randomizer(982451653)
	var second := await _transcript(INTIMIDATING)
	# Back to the runner's own start-up seed (dialogue_manager.gd _ready()).
	DialogueManager.reseed_randomizer(hash(ProjectSettings.get_setting("application/config/name")))
	assert_array(second).is_equal(first)
	assert_dict(GameState.to_save_data()).is_equal(state_after_first)


func test_every_line_is_under_140_characters() -> void:
	var source := DMCompiler.compile_string(FileAccess.get_file_as_string(DIALOGUE), DIALOGUE)
	for key: Variant in source.lines:
		var line: Dictionary = source.lines[key]
		var text: String = line.get("text", "")
		assert_int(text.length()).override_failure_message("line %d is %d characters: %s"
				% [int(str(key)) + 1, text.length(), text]).is_less(MAX_LINE)


## Opens a fresh session at `start`.
func _open(start: String, character: StringName) -> DialogueStep:
	_session = DialogueSession.new()
	return await _session.start(load(DIALOGUE), start, character)


## Advances until the step offers responses.
func _to_choice(step: DialogueStep) -> DialogueStep:
	while not step.is_end and step.responses.is_empty():
		step = await _session.advance()
	return step


func _approaches(step: DialogueStep) -> Array[StringName]:
	var approaches: Array[StringName] = []
	for response: DialogueResponseView in step.responses:
		approaches.append(response.approach)
	return approaches


## Plays the Lamplighter's first conversation, choosing `index`, to the end.
func _play_first(index: int) -> void:
	await _transcript(index)


func _transcript(index: int) -> Array[String]:
	var lines: Array[String] = []
	var step := await _open(&"lamplighter", LAMPLIGHTER)
	while not step.is_end:
		lines.append("%s: %s" % [step.speaker_id, step.text])
		if step.responses.is_empty():
			step = await _session.advance()
		else:
			lines.append("> %s" % step.responses[index].text)
			step = await _session.choose(index)
	return lines
