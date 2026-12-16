extends GdUnitTestSuite
## M14 E9 (R8), agent U: the soft tick while dialogue types (TypingTicks, the dialogue box's hook, the content).
## - Rate limited: the first letter of a line ticks, then one tick per TypingTicks.CHARACTERS_PER_TICK letters,
##   never two within MIN_GAP_MS, at most one a frame; spaces and punctuation never count or tick.
## - It stops when the line completes or is skipped, and starts again with the next line.
## - The "Text sounds" setting: the Audio autoload plays nothing for the tick while it is off.
## - The content: three quiet, non-positional variations taken in turn (no randomness).
## Stand-ins record the ids (tests/m12/ui_fakes.gd's FakeAudio); a fresh Audio node (not the autoload) checks the
## setting and the round robin. Nothing reads or writes a settings file.

const BOX_SCENE := "res://ui/dialogue/dialogue_box.tscn"
const Fakes := preload("res://tests/m12/ui_fakes.gd")
const Core := preload("res://tests/m12/core_fixtures.gd")
const FRAME := 1.0 / 60.0
const LINE := "Mind the stairs, Adrian... the third one creaks, and Ida hears everything."


## Scripted dialogue steps, returned at once (as tests/m12/ui_sounds_test.gd's FakeSession).
class FakeSession extends DialogueSession:
	var steps: Array[DialogueStep] = []

	func start(_dialogue: Resource, _start_title: String, _character_id: StringName) -> DialogueStep:
		return _next()

	func advance() -> DialogueStep:
		return _next()

	func choose(_index: int) -> DialogueStep:
		return _next()

	func _next() -> DialogueStep:
		if steps.is_empty():
			var end := DialogueStep.new()
			end.is_end = true
			return end
		return steps.pop_front() as DialogueStep


var _keys: Fakes = Fakes.new()
var _fake: Fakes.FakeAudio


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_fake = auto_free(Fakes.FakeAudio.new()) as Fakes.FakeAudio


func _ticks() -> TypingTicks:
	var ticks := TypingTicks.new()
	ticks.audio = _fake
	ticks.start()
	return ticks


static func _voiced(text: String) -> int:
	var count := 0
	for index: int in text.length():
		if TypingTicks.is_voiced(text[index]):
			count += 1
	return count


# --- The rule ------------------------------------------------------------------------------------------------

func test_letters_and_digits_are_voiced_spaces_and_punctuation_are_not() -> void:
	for character: String in ["a", "Z", "7", "é"]:
		assert_bool(TypingTicks.is_voiced(character)).override_failure_message(character).is_true()
	for character: String in [" ", ".", ",", "!", "?", "'", "\"", "-", "…", "\n", ""]:
		assert_bool(TypingTicks.is_voiced(character)).override_failure_message("'%s'" % character).is_false()


func test_one_tick_per_three_letters_starting_with_the_first() -> void:
	var ticks := _ticks()
	var text := "abcdefghij"
	var ticked: Array[int] = []
	for index: int in text.length():  # one letter each 100 ms: the gap never limits
		if ticks.reveal(text, index, index + 1, index * 100.0):
			ticked.append(index)
	assert_array(ticked).is_equal([0, 3, 6, 9])
	assert_array(_fake.sfx).is_equal([AudioIds.TEXT_TICK, AudioIds.TEXT_TICK, AudioIds.TEXT_TICK, AudioIds.TEXT_TICK])


func test_spaces_and_punctuation_never_tick_or_count() -> void:
	var ticks := _ticks()
	var text := " ... ,!? ab"
	var ticked: Array[int] = []
	for index: int in text.length():
		if ticks.reveal(text, index, index + 1, index * 100.0):
			ticked.append(index)
	assert_array(ticked).is_equal([9])  # the first letter, never the leading space or dots
	ticks.start()
	assert_bool(ticks.reveal("a b c d", 1, 2, 0.0)).is_false()  # only a space revealed
	assert_bool(ticks.reveal("a b c d", 2, 3, 100.0)).is_true()


func test_ticks_are_never_closer_than_the_gap_and_at_most_one_a_frame() -> void:
	var ticks := _ticks()
	assert_bool(ticks.reveal("abcdefghijkl", 0, 12, 0.0)).is_true()  # twelve letters in one frame: one tick
	assert_int(_fake.sfx.size()).is_equal(1)
	assert_bool(ticks.reveal("abcdefghijklmnop", 12, 16, TypingTicks.MIN_GAP_MS - 1.0)).is_false()  # too soon
	assert_bool(ticks.reveal("abcdefghijklmnopq", 16, 17, TypingTicks.MIN_GAP_MS)).is_true()
	assert_int(_fake.sfx.size()).is_equal(2)


func test_nothing_after_stop_until_the_next_line_starts() -> void:
	var ticks := _ticks()
	assert_bool(ticks.reveal("abc", 0, 1, 0.0)).is_true()
	ticks.stop()
	assert_bool(ticks.reveal("abcdefgh", 1, 8, 500.0)).is_false()
	ticks.start()
	assert_bool(ticks.reveal("xyz", 0, 1, 0.0)).is_true()  # a new line: its first letter ticks at once
	assert_int(ticks.tick_count()).is_equal(2)


# --- The dialogue box's hook ----------------------------------------------------------------------------------

func _box(session: FakeSession) -> DialogueBox:
	var layer := auto_free(CanvasLayer.new()) as CanvasLayer
	get_tree().root.add_child(layer)
	var box := (load(BOX_SCENE) as PackedScene).instantiate() as DialogueBox
	box.session_factory = func() -> DialogueSession: return session
	box.ui_sounds.audio = _fake
	box.typing_ticks.audio = _fake
	layer.add_child(box)
	return box


static func _step(text: String) -> DialogueStep:
	var step := DialogueStep.new()
	step.speaker_name = "Hanne"
	step.text = text
	return step


## Types `box`'s line frame by frame (its own processing off, so only these frames count) until it completes or
## `frames` pass.
func _type(box: DialogueBox, frames: int) -> void:
	box.set_process(false)
	for _i: int in frames:
		if box.is_line_complete():
			return
		box.call(&"_process", FRAME)


func test_the_box_ticks_while_typing_rate_limited_and_stops_when_the_line_completes() -> void:
	var session := FakeSession.new()
	session.steps = [_step(LINE), _step("Go on.")]
	var box := _box(session)
	EventBus.npc_talk_requested.emit(&"char_demo_lamplighter", null, "start")
	await get_tree().process_frame
	_type(box, 600)
	assert_bool(box.is_line_complete()).is_true()
	var count := _fake.sfx.count(AudioIds.TEXT_TICK)
	var letters := _voiced(LINE)
	# One per three letters at most (the first included), and far fewer ticks than characters.
	assert_int(count).is_between(floori(letters / 3.0) - 1, floori(letters / 3.0) + 1)
	assert_int(count).is_less(floori(LINE.length() / 3.0))
	await _keys.next_frame()
	await _keys.next_frame()
	assert_int(_fake.sfx.count(AudioIds.TEXT_TICK)).is_equal(count)  # complete: no more
	box.free()


func test_skipping_the_line_stops_the_ticks_and_the_next_line_ticks_again() -> void:
	var session := FakeSession.new()
	session.steps = [_step(LINE), _step(LINE)]
	var box := _box(session)
	EventBus.npc_talk_requested.emit(&"char_demo_lamplighter", null, "start")
	await get_tree().process_frame
	_type(box, 12)  # a few letters in
	var before := _fake.sfx.count(AudioIds.TEXT_TICK)
	assert_int(before).is_greater(0)
	await _keys.press_later(&"interact")  # skip: the whole line shows
	assert_bool(box.is_line_complete()).is_true()
	assert_int(_fake.sfx.count(AudioIds.TEXT_TICK)).is_equal(before)
	for _i: int in 5:
		await _keys.next_frame()
	assert_int(_fake.sfx.count(AudioIds.TEXT_TICK)).is_equal(before)
	await _keys.press_later(&"interact")  # the next line starts typing and ticks again
	assert_bool(box.is_line_complete()).is_false()
	_type(box, 30)
	assert_int(_fake.sfx.count(AudioIds.TEXT_TICK)).is_greater(before)
	box.free()


# --- The setting and the content ------------------------------------------------------------------------------

func test_text_sounds_off_plays_no_tick_and_leaves_other_sounds_alone() -> void:
	var content := Core.content()
	content.sounds.append(Core.sound(AudioIds.TEXT_TICK, 3, [], false, 2, 0, 0.5))
	var audio := Core.manager(self, content)
	var played: Array[StringName] = []
	audio.sfx_played.connect(func(id: StringName) -> void: played.append(id))
	assert_bool(audio.text_sounds_enabled()).is_true()  # on by default
	audio.play_sfx(AudioIds.TEXT_TICK)
	audio.set_text_sounds(false)
	Core.run(audio, 0.1)
	audio.play_sfx(AudioIds.TEXT_TICK)
	audio.play_sfx(AudioIds.UI_CONFIRM)
	assert_array(played).is_equal([AudioIds.TEXT_TICK, AudioIds.UI_CONFIRM])
	audio.set_text_sounds(true)
	audio.play_sfx(AudioIds.TEXT_TICK)
	assert_array(played).is_equal([AudioIds.TEXT_TICK, AudioIds.UI_CONFIRM, AudioIds.TEXT_TICK])
	audio.free()


func test_the_tick_content_is_quiet_flat_and_takes_its_variations_in_turn() -> void:
	var real := load(AudioContent.PATH) as AudioContent
	var tick := real.find_sound(AudioIds.TEXT_TICK)
	assert_object(tick).is_not_null()
	assert_int(tick.streams.size()).is_equal(3)
	assert_bool(tick.positional).is_false()
	assert_str(String(tick.bus)).is_equal(String(AudioIds.SFX))
	assert_float(tick.volume_db).is_less(real.find_sound(AudioIds.UI_MOVE).volume_db)
	assert_float(tick.volume_db).is_less_equal(-18.0)
	assert_int(tick.min_interval_ms).is_between(1, int(TypingTicks.MIN_GAP_MS))
	for stream: AudioStream in tick.streams:
		assert_float(stream.get_length()).is_less(0.1)  # a short click: nothing lingers after a line ends
	var content := AudioContent.new()
	content.sounds.append(tick)
	var audio := Core.manager(self, content)
	var heard: Array[AudioStream] = []
	for _i: int in 4:
		audio.play_sfx(AudioIds.TEXT_TICK)
		var players := audio.sfx_voice_players(AudioIds.TEXT_TICK)
		heard.append((players.back() as Node).get(&"stream") as AudioStream)
		Core.run(audio, 0.2)
	assert_array(heard).is_equal([tick.streams[0], tick.streams[1], tick.streams[2], tick.streams[0]])
	audio.free()
