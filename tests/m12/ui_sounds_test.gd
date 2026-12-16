extends GdUnitTestSuite
## UI sounds (M12 plan G1; UiSounds): move once per real cursor change, confirm, back, open, never on a press
## that changes nothing (the cursor at an edge, a scroll), one UI sound per frame. Checked on the helper and on
## representative menus: the pause menu (with its quit question and the audio settings), the operations
## board, and the dialogue box's choices. A FakeAudio records the ids; no real Audio is used.

const PAUSE_SCENE := "res://ui/menus/pause_menu.tscn"
const BOARD_SCENE := "res://ui/hq/operations_board.tscn"
const BOX_SCENE := "res://ui/dialogue/dialogue_box.tscn"
const Fakes := preload("res://tests/m12/ui_fakes.gd")
const FakeSaves := preload("res://tests/m6/fixtures/ui_fake_save_manager.gd")
const HqFakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const MOVE := AudioIds.UI_MOVE
const CONFIRM := AudioIds.UI_CONFIRM
const BACK := AudioIds.UI_BACK
const OPEN := AudioIds.UI_OPEN


## Scripted dialogue steps, returned at once (as tests/m5/ui_dialogue_box_test.gd's FakeSession).
class FakeSession extends DialogueSession:
	var steps: Array[DialogueStep] = []
	var calls: PackedStringArray = []

	func start(_dialogue: Resource, _start_title: String, _character_id: StringName) -> DialogueStep:
		calls.append("start")
		return _next()

	func advance() -> DialogueStep:
		calls.append("advance")
		return _next()

	func choose(index: int) -> DialogueStep:
		calls.append("choose %d" % index)
		return _next()

	func _next() -> DialogueStep:
		if steps.is_empty():
			var end := DialogueStep.new()
			end.is_end = true
			return end
		return steps.pop_front() as DialogueStep


var _keys: Fakes = Fakes.new()
var _layer: CanvasLayer
var _audio: Fakes.FakeAudio
var _saves: FakeSaves


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_audio = Fakes.FakeAudio.new()
	_layer.add_child(_audio)
	_saves = FakeSaves.new()
	await _keys.next_frame()  # no UI sound from an earlier test shares this test's first frame


func after_test() -> void:
	_layer.free()
	_saves.free()
	get_tree().paused = false


# --- The helper ----------------------------------------------------------------------------------------

func test_run_plays_move_only_when_the_cursor_changed() -> void:
	var at: Array[int] = [0]
	var sounds := UiSounds.new(func() -> Variant: return at[0])
	sounds.audio = _audio
	sounds.run(MenuInput.DOWN, func(_action: StringName) -> void: at[0] = 1)
	await _keys.next_frame()
	sounds.run(MenuInput.DOWN, func(_action: StringName) -> void: pass)  # at the edge: nothing changed
	await _keys.next_frame()
	sounds.run(MenuInput.ACCEPT, func(_action: StringName) -> void: at[0] = 0)  # confirm, never a move
	await _keys.next_frame()
	sounds.run(MenuInput.BACK, func(_action: StringName) -> void: pass)
	assert_array(_audio.sfx).is_equal([MOVE, CONFIRM, BACK])


func test_one_ui_sound_per_frame_the_first_wins() -> void:
	var sounds := UiSounds.new()
	sounds.audio = _audio
	sounds.confirmed()
	sounds.opened()  # a screen opened by that confirm: quiet
	await _keys.next_frame()
	sounds.opened()
	assert_array(_audio.sfx).is_equal([CONFIRM, OPEN])


func test_without_a_cursor_reader_nothing_is_a_move() -> void:
	var sounds := UiSounds.new()
	sounds.audio = _audio
	sounds.run(MenuInput.UP, func(_action: StringName) -> void: pass)
	assert_array(_audio.sfx).is_empty()


# --- The pause menu ------------------------------------------------------------------------------------

func _pause_menu() -> PauseMenu:
	var menu := (load(PAUSE_SCENE) as PackedScene).instantiate() as PauseMenu
	menu.save_manager = _saves
	menu.transition_check = func() -> bool: return false
	menu.quit_handler = func() -> void: pass
	menu.ui_sounds.audio = _audio
	_layer.add_child(menu)
	menu.get_audio_screen().audio = _audio
	menu.get_audio_screen().ui_sounds.audio = _audio
	menu.get_load_menu().ui_sounds.audio = _audio
	return menu


func test_pause_menu_sounds_once_per_real_move_and_never_at_an_edge() -> void:
	var menu := _pause_menu()
	await _keys.press_later(&"pause")
	assert_array(_audio.sfx).is_equal([OPEN])
	await _keys.press_later(&"move_up")  # already on Resume
	assert_array(_audio.sfx).is_equal([OPEN])
	for _i: int in 3:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")  # already on the last row
	assert_int(menu.get_selected()).is_equal(PauseMenu.Item.QUIT)
	assert_array(_audio.sfx).is_equal([OPEN, MOVE, MOVE, MOVE])
	await _keys.send_later(Fakes.key(KEY_W, true))
	await _keys.send_later(Fakes.key(KEY_W, true, true))  # a held key's echo: no move, no sound
	assert_array(_audio.sfx).is_equal([OPEN, MOVE, MOVE, MOVE, MOVE])
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_bool(menu.is_open()).is_false()
	assert_array(_audio.sfx).is_equal([OPEN, MOVE, MOVE, MOVE, MOVE, BACK])


func test_pause_menu_quit_question_sounds() -> void:
	var menu := _pause_menu()
	await _keys.press_later(&"pause")
	for _i: int in 3:
		await _keys.press_later(&"move_down")
	_audio.sfx.clear()
	await _keys.press_later(&"interact")  # Quit: the question opens on Cancel
	await _keys.press_later(&"move_down")  # already on Cancel
	await _keys.press_later(&"move_up")  # to Quit
	await _keys.press_later(&"move_up")  # already on Quit
	await _keys.press_later(&"cancel")  # back from the question
	assert_bool(menu.get_confirm().is_asking()).is_false()
	assert_bool(menu.is_open()).is_true()
	assert_array(_audio.sfx).is_equal([CONFIRM, MOVE, BACK])


func test_choosing_audio_plays_confirm_not_open_and_its_screen_sounds_too() -> void:
	var menu := _pause_menu()
	_audio.volumes[&"SFX"] = 0.0
	await _keys.press_later(&"pause")
	for _i: int in 2:
		await _keys.press_later(&"move_down")
	_audio.sfx.clear()
	await _keys.press_later(&"interact")
	assert_bool(menu.get_audio_screen().is_open()).is_true()
	assert_array(_audio.sfx).is_equal([CONFIRM])
	await _keys.press_later(&"move_up")  # already on Master
	await _keys.press_later(&"move_right")  # Master is already 100%: nothing changes
	for _i: int in 3:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_left")  # Effects is already 0%
	assert_array(_audio.sfx).is_equal([CONFIRM, MOVE, MOVE, MOVE])
	await _keys.press_later(&"move_right")  # Effects 0 -> 10%: heard at the new level
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")  # Mute
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_array(_audio.sfx).is_equal([CONFIRM, MOVE, MOVE, MOVE, MOVE, MOVE, CONFIRM, BACK])
	assert_bool(menu.is_open()).is_true()


# --- The operations board ------------------------------------------------------------------------------

func test_board_sounds_once_per_real_move_and_never_at_an_edge() -> void:
	var cycle := HqFakes.FakeNightCycle.new()
	cycle.offered = HqFakes.demo_operations()
	cycle.operation_registry.operations = HqFakes.demo_operations()
	var hq := HqFakes.FakeHeadquarters.new()
	_layer.add_child(cycle)
	_layer.add_child(hq)
	var board := (load(BOARD_SCENE) as PackedScene).instantiate() as OperationsBoard
	board.night_cycle = cycle
	board.headquarters = hq
	board.location_registry = HqFakes.locations()
	board.ui_sounds.audio = _audio
	_layer.add_child(board)
	EventBus.operations_board_requested.emit()
	assert_bool(board.is_open()).is_true()
	assert_array(_audio.sfx).is_equal([OPEN])
	await _keys.press_later(&"move_up")  # already on the first note
	await _keys.press_later(&"move_left")  # already in the left column
	assert_array(_audio.sfx).is_equal([OPEN])
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_right")
	assert_array(_audio.sfx).is_equal([OPEN, MOVE, MOVE])
	var ids: Array[StringName] = board.get_note_ids()
	board.select_note(ids[ids.size() - 1])
	await _keys.press_later(&"move_down")  # M14 G6: past the last note, the seal (a real move)
	await _keys.press_later(&"move_down")  # the seal, no assignment planned: the edge
	assert_array(_audio.sfx).is_equal([OPEN, MOVE, MOVE, MOVE])
	await _keys.press_later(&"move_up")  # back to the last note
	await _keys.press_later(&"interact")  # plans it
	await _keys.press_later(&"cancel")
	assert_bool(board.is_open()).is_false()
	assert_array(_audio.sfx).is_equal([OPEN, MOVE, MOVE, MOVE, MOVE, CONFIRM, BACK])


# --- The dialogue box: choices only --------------------------------------------------------------------

func _step(text: String, responses: PackedStringArray) -> DialogueStep:
	var step := DialogueStep.new()
	step.speaker_id = &"char_demo_lamplighter"
	step.speaker_name = "Lamplighter"
	step.text = text
	for response_text: String in responses:
		var view := DialogueResponseView.new()
		view.text = response_text
		view.approach = &"diplomatic"
		step.responses.append(view)
	return step


func test_dialogue_sounds_only_on_choice_moves_and_choosing() -> void:
	var session := FakeSession.new()
	var long_line := "The lamp oil is low again, and every street between here and the river is darker than it was a night ago, and nobody says why."
	session.steps = [_step(long_line, PackedStringArray()), _step("Well?", PackedStringArray(["Yes.", "No."])),
			_step("So be it.", PackedStringArray())]
	var box := (load(BOX_SCENE) as PackedScene).instantiate() as DialogueBox
	box.session_factory = func() -> DialogueSession: return session
	box.ui_sounds.audio = _audio
	_layer.add_child(box)
	EventBus.npc_talk_requested.emit(&"char_demo_lamplighter", null, "start")
	await _keys.press_later(&"interact")  # mid-typewriter: finishes the line, silently
	assert_bool(box.is_line_complete()).is_true()
	box.characters_per_second = 0.0  # from here every line shows at once
	await _keys.press_later(&"interact")  # advances to the choice, silently
	assert_array(Array(box.get_response_texts())).is_equal(["Yes.", "No."])
	assert_array(_audio.sfx).is_empty()
	await _keys.press_later(&"move_up")  # already on the first response
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")  # already on the last
	assert_array(_audio.sfx).is_equal([MOVE])
	await _keys.press_later(&"interact")  # chooses "No."
	assert_str(box.get_text()).is_equal("So be it.")
	await _keys.press_later(&"interact")  # the end
	assert_bool(box.is_open()).is_false()
	assert_array(Array(session.calls)).is_equal(["start", "advance", "choose 1", "advance"])
	assert_array(_audio.sfx).is_equal([MOVE, CONFIRM])
