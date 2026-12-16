extends GdUnitTestSuite
## The dialogue box (M5 plan D9–D12): opening on the bus, the typewriter, selection and choosing, closing,
## the opening press, consumed input, coroutine sessions, and a box that never changes size (since M14 addendum 2
## the line has two fixed places: right of the portrait slot, or at the margin for a speaker with no portrait).

const BOX_SCENE := "res://ui/dialogue/dialogue_box.tscn"
const PORTRAIT := "res://assets/portraits/portrait_adrian.png"
const ACTION := &"interact"
const UP := &"move_up"
const DOWN := &"move_down"
const DEAD_ZONE := 0.25
const CHARACTER := &"char_demo_lamplighter"
const BOX_SIZE := Vector2(608, 113)
const LONG_LINE := "The lamp oil is low again, and every street between here and the river is darker than it was a night ago, and nobody will say why."


## A DialogueSession that returns scripted steps and records every call. With `delay_frames` above 0
## each call is a coroutine that waits that many frames, like a runner that yields.
class FakeSession extends DialogueSession:
	var steps: Array[DialogueStep] = []
	var calls: PackedStringArray = []
	var delay_frames: int = 0

	func start(_dialogue: Resource, start_title: String, character_id: StringName) -> DialogueStep:
		calls.append("start %s %s" % [character_id, start_title])
		return await _next()

	func advance() -> DialogueStep:
		calls.append("advance")
		return await _next()

	func choose(index: int) -> DialogueStep:
		calls.append("choose %d" % index)
		return await _next()

	func _next() -> DialogueStep:
		for _i: int in delay_frames:
			await (Engine.get_main_loop() as SceneTree).process_frame
		if steps.is_empty():
			var end := DialogueStep.new()
			end.is_end = true
			return end
		return steps.pop_front() as DialogueStep


## Records the input events that reach it. Added before the box, so it sees only what the box lets through.
class Recorder extends Node:
	var seen: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact"):
			seen += 1


## Each test action's original events and dead zone, restored after the suite; actions that didn't exist
## are erased instead.
var _saved_events: Dictionary[StringName, Array] = {}
var _saved_deadzones: Dictionary[StringName, float] = {}
var _added_actions: Array[StringName] = []
var _layer: CanvasLayer
var _session: FakeSession
var _factory_calls: int = 0
var _started: Array[StringName] = []
var _ended: Array[StringName] = []


## Known bindings while the suite runs, as in project.godot: `interact` on E; `move_up` and `move_down` on
## W/S, the left stick's Y axis and the d-pad, dead zone 0.25. The real map is restored after.
func before() -> void:
	_bind(ACTION, [_key_event(KEY_E)], 0.5)
	_bind(UP, [_key_event(KEY_W), _axis_event(-1.0), _dpad_event(JOY_BUTTON_DPAD_UP)], DEAD_ZONE)
	_bind(DOWN, [_key_event(KEY_S), _axis_event(1.0), _dpad_event(JOY_BUTTON_DPAD_DOWN)], DEAD_ZONE)


func after() -> void:
	for action: StringName in _saved_events:
		InputMap.action_erase_events(action)
		InputMap.action_set_deadzone(action, _saved_deadzones[action])
		for event: InputEvent in _saved_events[action]:
			InputMap.action_add_event(action, event)
	for action: StringName in _added_actions:
		InputMap.erase_action(action)


func _bind(action: StringName, events: Array[InputEvent], deadzone: float) -> void:
	if InputMap.has_action(action):
		_saved_events[action] = InputMap.action_get_events(action)
		_saved_deadzones[action] = InputMap.action_get_deadzone(action)
	else:
		InputMap.add_action(action)
		_added_actions.append(action)
	InputMap.action_erase_events(action)
	InputMap.action_set_deadzone(action, deadzone)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


func _key_event(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	return event


func _axis_event(value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_Y
	event.axis_value = value
	return event


func _dpad_event(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event


func before_test() -> void:
	_session = FakeSession.new()
	_factory_calls = 0
	_started.clear()
	_ended.clear()
	EventBus.dialogue_started.connect(_on_started)
	EventBus.dialogue_ended.connect(_on_ended)
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)


## Freed at once, not queued: a box left in the tree would also answer the next test's request.
func after_test() -> void:
	EventBus.dialogue_started.disconnect(_on_started)
	EventBus.dialogue_ended.disconnect(_on_ended)
	_layer.free()


func _on_started(character_id: StringName) -> void:
	_started.append(character_id)


func _on_ended(character_id: StringName) -> void:
	_ended.append(character_id)


func _make_session() -> DialogueSession:
	_factory_calls += 1
	return _session


func _box(chars_per_second: float = 0.0) -> DialogueBox:
	var box := (load(BOX_SCENE) as PackedScene).instantiate() as DialogueBox
	box.characters_per_second = chars_per_second
	box.session_factory = _make_session
	_layer.add_child(box)
	return box


func _step(text: String, responses: PackedStringArray = PackedStringArray(), speaker: String = "Lamplighter",
		portrait: Texture2D = null) -> DialogueStep:
	var step := DialogueStep.new()
	step.speaker_id = CHARACTER if not speaker.is_empty() else &""
	step.speaker_name = speaker
	step.text = text
	step.portrait = portrait
	for response_text: String in responses:
		var view := DialogueResponseView.new()
		view.text = response_text
		view.approach = &"diplomatic"
		step.responses.append(view)
	return step


func _talk(character_id: StringName = CHARACTER) -> void:
	EventBus.npc_talk_requested.emit(character_id, null, "start")


## Waits until the engine's process-frame counter moves on, so the next press is a later frame than the
## one that opened the box (see tests/m4/interaction_ui_test.gd).
func _next_frame() -> void:
	var start: int = Engine.get_process_frames()
	while Engine.get_process_frames() == start:
		await get_tree().process_frame


## One press of `action`: pressed, then released, as a key or button sends it.
func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_tree().root.push_input(event)
	var release := InputEventAction.new()
	release.action = action
	get_tree().root.push_input(release)


## Sends `event` in a later frame than the last one.
func _push_later(event: InputEvent) -> void:
	await _next_frame()
	get_tree().root.push_input(event)


## The left stick's Y axis at `value` (down is positive), in a later frame.
func _stick_later(value: float) -> void:
	await _push_later(_axis_event(value))


func _dpad_later(button: JoyButton, pressed: bool) -> void:
	var event := _dpad_event(button)
	event.pressed = pressed
	await _push_later(event)


func _key_later(key: Key, pressed: bool, echo: bool = false) -> void:
	var event := _key_event(key)
	event.pressed = pressed
	event.echo = echo
	await _push_later(event)


## Presses `action` in a later frame than the last press.
func _press_later(action: StringName) -> void:
	await _next_frame()
	_press(action)


## Waits for `done` to return true, for at most `limit` frames, so a broken box fails instead of hanging.
func _wait_until(done: Callable, limit: int = 120) -> void:
	var start: int = Engine.get_process_frames()
	while not done.call() and Engine.get_process_frames() - start < limit:
		await get_tree().process_frame


func _cursor_rows(box: DialogueBox) -> PackedStringArray:
	var rows := PackedStringArray()
	for i: int in DialogueBox.MAX_RESPONSES:
		rows.append((box.get_node("Body/Cursor%d" % i) as Label).text)
	return rows


# --- Opening ------------------------------------------------------------------------------------------

func test_opens_on_the_signal_and_sends_started() -> void:
	_session.steps = [_step("Evening, sir.")]
	var box := _box()
	assert_bool(box.is_open()).is_false()
	assert_bool(box.visible).is_false()
	_talk()
	assert_bool(box.is_open()).is_true()
	assert_bool(box.visible).is_true()
	assert_array(_started).is_equal([CHARACTER])
	assert_array(_ended).is_empty()
	assert_int(_factory_calls).is_equal(1)
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start")
	assert_str(box.get_speaker_name()).is_equal("Lamplighter")
	assert_str(box.get_text()).is_equal("Evening, sir.")
	assert_str(box.get_hint()).is_equal("[E] Next")


func test_a_second_request_while_open_is_ignored() -> void:
	_session.steps = [_step("Evening, sir.")]
	var box := _box()
	_talk()
	_talk(&"char_demo_ferryman")
	await _next_frame()
	_talk(&"char_demo_ferryman")
	assert_int(_factory_calls).is_equal(1)
	assert_array(_started).is_equal([CHARACTER])
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start")
	assert_str(box.get_text()).is_equal("Evening, sir.")


func test_the_press_that_opened_the_box_does_not_advance_it() -> void:
	_session.steps = [_step(LONG_LINE), _step("Second.")]
	var box := _box(1.0)
	_talk()
	_press(ACTION)  # same frame as the open: the press that opened it
	assert_bool(box.is_line_complete()).is_false()
	_press(ACTION)
	assert_bool(box.is_line_complete()).is_false()
	assert_str(box.get_text()).is_equal(LONG_LINE)
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start")


# --- Text and advancing -------------------------------------------------------------------------------

func test_interact_completes_the_line_then_advances() -> void:
	_session.steps = [_step(LONG_LINE), _step("Second.")]
	var box := _box(1.0)
	_talk()
	var line := box.get_node("Body/Line") as Label
	await _next_frame()
	assert_bool(box.is_line_complete()).is_false()
	assert_int(line.visible_characters).is_less(LONG_LINE.length())
	await _press_later(ACTION)
	assert_bool(box.is_line_complete()).is_true()
	assert_int(line.visible_characters).is_equal(-1)
	assert_str(box.get_text()).is_equal(LONG_LINE)
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start")
	await _press_later(ACTION)
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start, advance")
	assert_str(box.get_text()).is_equal("Second.")
	assert_bool(box.is_line_complete()).is_false()


func test_the_typewriter_finishes_on_its_own() -> void:
	_session.steps = [_step("Short.")]
	var box := _box(600.0)
	_talk()
	await _wait_until(box.is_line_complete)
	assert_bool(box.is_line_complete()).is_true()
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start")


func test_box_closes_on_an_end_step_and_sends_ended_once() -> void:
	_session.steps = [_step("Goodnight.")]
	var box := _box()
	_talk()
	await _press_later(ACTION)
	assert_bool(box.is_open()).is_false()
	assert_bool(box.visible).is_false()
	assert_array(_ended).is_equal([CHARACTER])
	await _press_later(ACTION)
	assert_array(_ended).is_equal([CHARACTER])
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start, advance")


func test_a_conversation_that_ends_at_once_still_sends_both_signals() -> void:
	var box := _box()
	_talk()
	assert_bool(box.is_open()).is_false()
	assert_array(_started).is_equal([CHARACTER])
	assert_array(_ended).is_equal([CHARACTER])


# --- Responses ----------------------------------------------------------------------------------------

func test_responses_appear_once_the_line_is_complete() -> void:
	_session.steps = [_step(LONG_LINE, PackedStringArray(["One.", "Two.", "Three."]))]
	var box := _box(1.0)
	_talk()
	var row := box.get_node("Body/Response0") as Label
	assert_bool(row.visible).is_false()
	assert_str(box.get_hint()).is_equal("[E] Next")
	await _press_later(ACTION)
	assert_bool(row.visible).is_true()
	assert_array(Array(box.get_response_texts())).is_equal(["One.", "Two.", "Three."])
	assert_str(box.get_hint()).is_equal("[E] Choose")
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start")


func test_selection_moves_without_wrapping_and_choose_sends_the_index() -> void:
	_session.steps = [
		_step("Well?", PackedStringArray(["One.", "Two.", "Three."])),
		_step("And now?", PackedStringArray(["Four.", "Five."])),
	]
	var box := _box()
	_talk()
	assert_int(box.get_selected()).is_equal(0)
	await _press_later(&"move_up")
	assert_int(box.get_selected()).is_equal(0)
	await _press_later(&"move_down")
	await _press_later(&"move_down")
	await _press_later(&"move_down")
	assert_int(box.get_selected()).is_equal(2)
	await _press_later(&"move_up")
	assert_int(box.get_selected()).is_equal(1)
	assert_array(Array(_cursor_rows(box))).is_equal(["", DialogueBox.CURSOR, "", ""])
	await _press_later(ACTION)
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start, choose 1")
	assert_str(box.get_text()).is_equal("And now?")
	assert_int(box.get_selected()).is_equal(0)
	assert_array(Array(_cursor_rows(box))).is_equal([DialogueBox.CURSOR, "", "", ""])
	await _press_later(&"move_down")
	await _press_later(ACTION)
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start, choose 1, choose 1")
	assert_array(_ended).is_equal([CHARACTER])


func _four_responses_open() -> DialogueBox:
	_session.steps = [_step("Well?", PackedStringArray(["One.", "Two.", "Three.", "Four."]))]
	var box := _box()
	_talk()
	return box


func test_one_stick_push_moves_one_step() -> void:
	var box := _four_responses_open()
	for value: float in [0.3, 0.6, 0.9, 1.0, 0.95, 0.8]:
		await _stick_later(value)
	assert_int(box.get_selected()).is_equal(1)


func test_the_stick_moves_again_only_after_returning_below_the_dead_zone() -> void:
	var box := _four_responses_open()
	for value: float in [0.5, 0.9, 1.0]:
		await _stick_later(value)
	assert_int(box.get_selected()).is_equal(1)
	await _stick_later(0.2)  # back inside the dead zone: released
	assert_int(box.get_selected()).is_equal(1)
	for value: float in [0.4, 0.8, 1.0]:
		await _stick_later(value)
	assert_int(box.get_selected()).is_equal(2)
	for value: float in [-0.7, -1.0, -0.9]:  # straight across to up: down released, up pressed
		await _stick_later(value)
	assert_int(box.get_selected()).is_equal(1)


func test_dpad_and_keys_move_one_step_per_press() -> void:
	var box := _four_responses_open()
	await _dpad_later(JOY_BUTTON_DPAD_DOWN, true)
	await _dpad_later(JOY_BUTTON_DPAD_DOWN, false)
	await _dpad_later(JOY_BUTTON_DPAD_DOWN, true)
	await _dpad_later(JOY_BUTTON_DPAD_DOWN, false)
	assert_int(box.get_selected()).is_equal(2)
	await _key_later(KEY_W, true)
	await _key_later(KEY_W, true, true)  # a held key's repeats don't scroll
	await _key_later(KEY_W, true, true)
	assert_int(box.get_selected()).is_equal(1)
	await _key_later(KEY_W, false)
	await _key_later(KEY_S, true)
	await _key_later(KEY_S, false)
	await _key_later(KEY_S, true)
	await _key_later(KEY_S, false)
	assert_int(box.get_selected()).is_equal(3)


func test_a_direction_held_when_the_box_opens_waits_for_its_release() -> void:
	Input.action_press(DOWN)  # still walking down when the conversation starts
	var box := _four_responses_open()
	Input.action_release(DOWN)
	await _dpad_later(JOY_BUTTON_DPAD_DOWN, true)  # the held direction's events: no new press
	assert_int(box.get_selected()).is_equal(0)
	await _dpad_later(JOY_BUTTON_DPAD_DOWN, false)
	await _dpad_later(JOY_BUTTON_DPAD_DOWN, true)
	assert_int(box.get_selected()).is_equal(1)


func test_handled_input_never_reaches_the_world() -> void:
	_session.steps = [_step("Well?", PackedStringArray(["One.", "Two."]))]
	var recorder := Recorder.new()
	_layer.add_child(recorder)
	var box := _box()
	_press(ACTION)
	assert_int(recorder.seen).is_equal(1)  # closed: the press passes through
	_talk()
	_press(ACTION)  # the opening frame's press is consumed too
	await _press_later(&"move_down")
	await _press_later(ACTION)
	assert_bool(box.is_open()).is_false()
	assert_int(recorder.seen).is_equal(1)


# --- Coroutine sessions -------------------------------------------------------------------------------

func test_coroutine_session_steps_arrive_and_presses_while_pending_are_dropped() -> void:
	_session.delay_frames = 3
	_session.steps = [_step("First."), _step("Second.")]
	var box := _box()
	_talk()
	assert_bool(box.is_open()).is_true()
	assert_bool(box.visible).is_false()
	assert_array(_started).is_equal([CHARACTER])
	await _wait_until(func() -> bool: return not box.get_text().is_empty())
	assert_bool(box.visible).is_true()
	await _press_later(ACTION)
	await _press_later(ACTION)  # still waiting for advance()
	await _wait_until(func() -> bool: return box.get_text() != "First.")
	assert_str(box.get_text()).is_equal("Second.")
	assert_str(", ".join(_session.calls)).is_equal("start char_demo_lamplighter start, advance")


# --- Layout -------------------------------------------------------------------------------------------

func test_box_rectangle_never_changes() -> void:
	var portrait := load(PORTRAIT) as Texture2D
	var long_text: String = LONG_LINE + " " + LONG_LINE + " " + LONG_LINE
	var four := PackedStringArray(["One.", "Two.", "Three.", "A response far too long for its row ".repeat(4)])
	_session.steps = [
		_step("Evening, sir.", PackedStringArray(), "Lamplighter", portrait),
		_step("Well?", four),
		_step(long_text),
		_step(long_text, four, ""),
	]
	var box := _box()
	_talk()
	await get_tree().process_frame
	var parts: PackedStringArray = ["Body", "Body/Line", "Body/PortraitFrame", "Body/PortraitFrame/Portrait",
			"NameTab", "NameTab/Name", "HintTab", "HintTab/Hint"]
	var expected: Array[Rect2] = [box.get_global_rect()]
	for part: String in parts:
		expected.append((box.get_node(part) as Control).get_global_rect())
	var viewport: Vector2 = box.get_viewport_rect().size
	assert_vector(box.size).is_equal(BOX_SIZE)
	assert_float(box.get_global_rect().end.y).is_equal(viewport.y - 16.0)
	assert_float(box.get_global_rect().position.x).is_equal(floorf((viewport.x - BOX_SIZE.x) / 2.0))
	var portrait_rect := box.get_node("Body/PortraitFrame/Portrait") as TextureRect
	assert_vector(portrait_rect.size).is_equal(Vector2(64, 64))
	assert_object(portrait_rect.texture).is_same(portrait)
	assert_int(portrait_rect.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	# M14 addendum 2 and review: a speaker with no portrait has no empty slot, and the line keeps its place (it never
	# jumps between speakers). Everything stays put.
	var with_portrait: Rect2 = expected[2]
	var without_portrait := with_portrait
	for step_index: int in 3:
		await _press_later(ACTION)
		await get_tree().process_frame
		var actual: Array[Rect2] = [box.get_global_rect()]
		for part: String in parts:
			actual.append((box.get_node(part) as Control).get_global_rect())
		expected[2] = with_portrait if box.is_portrait_shown() else without_portrait
		assert_bool(box.is_portrait_shown()).is_equal(portrait_rect.texture != null)
		assert_array(actual).is_equal(expected)
	# The last step: no portrait, no name, a long line and four responses, all inside the body.
	assert_object(portrait_rect.texture).is_null()
	assert_bool((box.get_node("NameTab") as Control).visible).is_false()
	var line := box.get_node("Body/Line") as Label
	assert_int(line.get_visible_line_count()).is_less_equal(DialogueBox.ROWS - 4)
	var body_height: float = (box.get_node("Body") as Control).size.y
	for i: int in DialogueBox.MAX_RESPONSES:
		var row := box.get_node("Body/Response%d" % i) as Label
		assert_bool(row.visible).is_true()
		assert_float(row.size.y).is_equal(float(DialogueBox.ROW_LABEL_HEIGHT))
		assert_float(row.position.y + row.size.y).is_less_equal(body_height)
		assert_float(row.position.y).is_greater_equal(line.get_visible_line_count() * float(DialogueBox.ROW_HEIGHT))
