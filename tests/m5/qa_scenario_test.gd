extends GdUnitTestSuite
## QA M5: the "Done when" scenario (M5 plan §1, §3) end to end in the real game: core/main/main.tscn with
## the real SceneRouter, locations, player, DialogueBox, NPCs, dialogue file and consequences. Driven by
## injected input events (keys by physical keycode through Input.parse_input_event, so the input map is
## part of what is tested). `place_at` puts the player near a target between steps to save walking; every
## location change goes through a real door or edge exit. Fades are 0 s; the typewriter keeps its real
## 40 characters per second, so `interact` first completes a line, then advances.
##
## Approaches are read from the DialogueStep the box was given: the box's documented `session_factory`
## hook supplies a RecordingSession, a real DialogueSession that also keeps the steps it returned (the box
## has no public accessor for a response's approach). Tests that don't need approaches use the default
## session, so the box as main.tscn builds it is covered too.
##
## Every wait is capped (WAIT_FRAMES) and fails instead of hanging.

const MAIN_SCENE := "res://core/main/main.tscn"
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const DIALOGUE := "res://content/dialogue/demo_yard.dialogue"
const STREET := &"loc_demo_street"
const STUDY := &"loc_demo_study"
const YARD := &"loc_demo_yard"
const LAMPLIGHTER := &"char_demo_lamplighter"
const FERRYMAN_FLAG := &"flag_demo_ferryman_called"
const LETTER_FLAG := &"flag_demo_read_letter"
const NPC_LAYER := 1 << 2
const WAIT_FRAMES := 600
const MOVE_KEYS: Array[Key] = [KEY_W, KEY_A, KEY_S, KEY_D]

const FIRST_LINE := "Mind the ladder. Four lamps left, and one pair of hands to light them."
const ADRIAN_LINE := "You've done this side of the yard first. The far end's still dark."
const AGAIN_COOPERATIVE := "The ferryman's by the gate. Mind the step; I've not lit that end yet."
const AGAIN_FEARFUL := "I called him. He's at the gate. I've done what you asked."
const AGAIN_NEUTRAL := "The ferryman's at the gate. That's all I know."
const FERRYMAN_PLAIN := "The lamplighter says you wanted me. I don't ask why, and I don't wait."
const FERRYMAN_THREAT := "The lamplighter's hands are shaking. I'll take your fare, not your company."


## A real DialogueSession that keeps every step it returned, so a test can read response approaches.
class RecordingSession extends DialogueSession:
	var steps: Array[DialogueStep] = []

	func start(dialogue: Resource, title: String, character_id: StringName) -> DialogueStep:
		var step: DialogueStep = await super(dialogue, title, character_id)
		steps.append(step)
		return step

	func advance() -> DialogueStep:
		var step: DialogueStep = await super()
		steps.append(step)
		return step

	func choose(index: int) -> DialogueStep:
		var step: DialogueStep = await super(index)
		steps.append(step)
		return step


var _main: Node
var _saved_registry: LocationRegistry
var _saved_durations: Array[float] = []
var _session: RecordingSession = null
var _started: Array[StringName] = []
var _ended: Array[StringName] = []
var _inspects: int = 0
var _transitions: int = 0
## Taken in the dialogue_ended handler: was the Ferryman present (visible, on the npc layer, talkable)?
var _ferryman_at_end: Array[bool] = []


func before_test() -> void:
	GameState.reset()
	_started = []
	_ended = []
	_inspects = 0
	_transitions = 0
	_ferryman_at_end = []
	_session = null
	_saved_registry = SceneRouter.registry
	_saved_durations = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds,
			SceneRouter.first_fade_in_seconds]
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	EventBus.dialogue_started.connect(_on_started)
	EventBus.dialogue_ended.connect(_on_ended)
	EventBus.inspect_requested.connect(_on_inspect)
	SceneRouter.transition_started.connect(_on_transition)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], 4000)
	_transitions = 0


func after_test() -> void:
	for key: Key in MOVE_KEYS:
		_key_event(key, false)
	await _physics_frames(2)
	EventBus.dialogue_started.disconnect(_on_started)
	EventBus.dialogue_ended.disconnect(_on_ended)
	EventBus.inspect_requested.disconnect(_on_inspect)
	SceneRouter.transition_started.disconnect(_on_transition)
	_main.free()
	SceneRouter.setup(null, null, null, null)
	SceneRouter.registry = _saved_registry
	SceneRouter.fade_out_seconds = _saved_durations[0]
	SceneRouter.fade_in_seconds = _saved_durations[1]
	SceneRouter.first_fade_in_seconds = _saved_durations[2]
	GameState.reset()


# --- The scenario ---------------------------------------------------------------------------------------

func test_empathetic_path_calls_the_ferryman_who_appears_at_once_and_changes_the_lines() -> void:
	_record_sessions()
	await _walk_to_yard()
	var yard := SceneRouter.current_location()
	var ferryman := _npc(&"Ferryman")
	_assert_ferryman(ferryman, false)

	await _face_npc(&"Lamplighter")
	assert_str(_prompt().get_text()).is_equal("[E] Talk")
	await _press(KEY_E)
	assert_bool(_box().is_open()).is_true()
	assert_bool(_player().is_input_enabled()).is_false()
	assert_bool(_prompt().visible).is_false()
	assert_array(_started).is_equal([LAMPLIGHTER])
	assert_str(_box().get_text()).is_equal(FIRST_LINE)

	await _advance_to_choice()
	var step: DialogueStep = _session.steps.back()
	assert_array(_approaches(step)).contains_exactly_in_any_order([&"empathetic", &"diplomatic", &"intimidating"])
	assert_int(_box().get_response_texts().size()).is_equal(3)
	assert_bool(GameState.has_flag(FERRYMAN_FLAG)).is_false()

	await _choose(_approaches(step).find(&"empathetic"))
	await _finish_conversation()
	assert_bool(GameState.has_flag(FERRYMAN_FLAG)).is_true()
	assert_str(String(GameState.get_attitude(LAMPLIGHTER))).is_equal("cooperative")
	assert_array(_ended).is_equal([LAMPLIGHTER])
	assert_bool(_player().is_input_enabled()).is_true()
	await _physics_frames(2)
	assert_bool(_prompt().visible).is_true()

	# The Ferryman appeared in the same yard, without a reload, by the time the conversation ended.
	assert_object(SceneRouter.current_location()).is_same(yard)
	assert_array(_ferryman_at_end).is_equal([true])
	_assert_ferryman(ferryman, true)
	await _assert_blocks_the_player(ferryman)

	await _face_npc(&"Ferryman")
	await _press(KEY_E)
	assert_str(_box().get_speaker_name()).is_equal("Ferryman")
	assert_str(_box().get_text()).is_equal(FERRYMAN_PLAIN)
	await _advance_to_choice()
	await _choose(0)
	await _finish_conversation()
	assert_bool(_player().is_input_enabled()).is_true()

	assert_str(await _talk_line(&"Lamplighter")).is_equal(AGAIN_COOPERATIVE)
	assert_bool(_player().is_input_enabled()).is_true()
	assert_array(_ended).is_equal([LAMPLIGHTER, &"char_demo_ferryman", LAMPLIGHTER])


func test_intimidating_path_leaves_a_fearful_line_and_a_wary_ferryman() -> void:
	await _walk_to_yard()  # the box's own default session, as main.tscn builds it
	await _face_npc(&"Lamplighter")
	await _press(KEY_E)
	await _advance_to_choice()
	var texts := _box().get_response_texts()
	assert_int(texts.size()).is_equal(3)
	var index: int = -1
	for i: int in texts.size():
		if texts[i].begins_with("Come down off the ladder"):
			index = i
	assert_int(index).is_not_equal(-1)
	await _choose(index)
	await _finish_conversation()
	assert_bool(GameState.has_flag(FERRYMAN_FLAG)).is_true()
	assert_str(String(GameState.get_attitude(LAMPLIGHTER))).is_equal("fearful")
	assert_bool(GameState.has_choice(&"threatened_innocent")).is_true()
	assert_bool(_player().is_input_enabled()).is_true()
	_assert_ferryman(_npc(&"Ferryman"), true)

	assert_str(await _talk_line(&"Ferryman")).is_equal(FERRYMAN_THREAT)
	assert_bool(_player().is_input_enabled()).is_true()
	assert_str(await _talk_line(&"Lamplighter")).is_equal(AGAIN_FEARFUL)
	assert_bool(_player().is_input_enabled()).is_true()


func test_the_study_letter_unlocks_an_investigative_fourth_response() -> void:
	_record_sessions()
	# Street -> study through the real door, inspect the letter, back through the door, east to the yard.
	await _through_door(Vector2(456, 150), &"DoorToStudy", STUDY)
	_player().place_at(Vector2(252, 172), Vector2i.UP)
	await _await_target(&"InspectLetter")
	await _press(KEY_E)
	assert_bool(_notice().is_open()).is_true()
	assert_bool(GameState.has_flag(LETTER_FLAG)).is_true()
	await _press(KEY_E)
	await _press(KEY_E)
	assert_bool(_notice().is_open()).is_false()
	await _through_door(Vector2(328, 64), &"DoorToStreet", STREET)
	await _walk_to_yard()

	await _face_npc(&"Lamplighter")
	await _press(KEY_E)
	await _advance_to_choice()
	var step: DialogueStep = _session.steps.back()
	var approaches := _approaches(step)
	assert_array(approaches).contains_exactly_in_any_order(
			[&"empathetic", &"diplomatic", &"intimidating", &"investigative"])
	assert_int(_box().get_response_texts().size()).is_equal(4)
	await _choose(approaches.find(&"investigative"))
	await _finish_conversation()
	assert_bool(GameState.has_flag(FERRYMAN_FLAG)).is_true()
	assert_str(String(GameState.get_attitude(LAMPLIGHTER))).is_equal("neutral")
	_assert_ferryman(_npc(&"Ferryman"), true)
	assert_str(await _talk_line(&"Lamplighter")).is_equal(AGAIN_NEUTRAL)


func test_empathetic_and_diplomatic_leave_identical_save_data() -> void:
	_record_sessions()
	await _walk_to_yard()
	var saves: Array[Dictionary] = []
	for approach: StringName in [&"empathetic", &"diplomatic"]:
		await _face_npc(&"Lamplighter")
		await _press(KEY_E)
		await _advance_to_choice()
		var approaches := _approaches(_session.steps.back())
		assert_int(approaches.size()).is_equal(3)
		await _choose(approaches.find(approach))
		await _finish_conversation()
		assert_bool(_player().is_input_enabled()).is_true()
		saves.append(GameState.to_save_data())
		# A new game's state, live: the Ferryman leaves the yard again and the first conversation returns.
		GameState.reset()
		_assert_ferryman(_npc(&"Ferryman"), false)
	assert_bool(saves[0].is_empty()).is_false()
	assert_dict(saves[1]).is_equal(saves[0])
	assert_array(saves[0]["flags"]).is_equal([String(FERRYMAN_FLAG)])
	assert_dict(saves[0]["attitudes"]).is_equal({String(LAMPLIGHTER): "cooperative"})


func test_save_round_trip_of_the_end_state_restores_the_ferryman_and_the_line() -> void:
	await _walk_to_yard()
	await _face_npc(&"Lamplighter")
	await _press(KEY_E)
	await _advance_to_choice()
	var texts := _box().get_response_texts()
	for i: int in texts.size():
		if texts[i].begins_with("Come down off the ladder"):
			await _choose(i)
			break
	await _finish_conversation()
	var saved := GameState.to_save_data()
	assert_array(saved["choices"]).has_size(1)

	var parsed: Variant = JSON.parse_string(JSON.stringify(saved))
	assert_bool(parsed is Dictionary).is_true()
	GameState.reset()
	_assert_ferryman(_npc(&"Ferryman"), false)
	GameState.load_save_data(parsed as Dictionary)
	assert_dict(GameState.to_save_data()).is_equal(saved)

	# Reload the yard through the real exits: west to the street, then east again.
	_player().place_at(Vector2(40, 184), Vector2i.LEFT)
	await _hold_until_transition(KEY_A)
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(STREET))
	await _walk_to_yard()
	_assert_ferryman(_npc(&"Ferryman"), true)
	assert_str(await _talk_line(&"Lamplighter")).is_equal(AGAIN_FEARFUL)
	assert_str(await _talk_line(&"Ferryman")).is_equal(FERRYMAN_THREAT)


## QA M5 finding: a response is one row, cut with an ellipsis when too wide (DialogueBox). Every response
## the Lamplighter offers, the investigative one included, must fit its row. The letter is read through
## its own consequence here; test_the_study_letter_unlocks_an_investigative_fourth_response reads it
## through the real door and inspect.
func test_every_offered_response_fits_its_row() -> void:
	GameState.apply_consequence(&"csq_demo_read_letter", &"qa_scenario")
	await _walk_to_yard()
	await _face_npc(&"Lamplighter")
	await _press(KEY_E)
	await _advance_to_choice()
	var texts := _box().get_response_texts()
	assert_int(texts.size()).is_equal(4)
	var cut := PackedStringArray()
	for i: int in texts.size():
		var label := _box().get_node("Body/Response%d" % i) as Label
		var font := label.get_theme_font(&"font")
		var width: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				label.get_theme_font_size(&"font_size")).x
		if width > label.size.x:
			cut.append("'%s' is %d px in a %d px row" % [label.text, ceili(width), floori(label.size.x)])
	assert_array(cut).override_failure_message("responses cut off with an ellipsis:
" + "
".join(cut)).is_empty()


# --- Edges ----------------------------------------------------------------------------------------------

func test_the_press_that_opens_the_box_does_not_advance_it() -> void:
	await _walk_to_yard()
	await _face_npc(&"Lamplighter")
	await _press(KEY_E)
	assert_bool(_box().is_open()).is_true()
	assert_str(_box().get_text()).is_equal(FIRST_LINE)
	assert_bool(_box().is_line_complete()).is_false()
	await _press(KEY_E)  # completes the line, does not advance
	assert_bool(_box().is_line_complete()).is_true()
	assert_str(_box().get_text()).is_equal(FIRST_LINE)
	await _press(KEY_E)  # now advances, to Adrian's line with his portrait
	await _wait_until(func() -> bool: return _box().get_text() != FIRST_LINE)
	assert_str(_box().get_speaker_name()).is_equal("Adrian")
	assert_str(_box().get_text()).is_equal(ADRIAN_LINE)
	var portrait := _box().get_node(^"Body/PortraitFrame/Portrait") as TextureRect
	assert_object(portrait.texture).is_same(load("res://assets/portraits/portrait_adrian.png"))


func test_moving_during_dialogue_does_not_move_the_player() -> void:
	await _walk_to_yard()
	await _face_npc(&"Lamplighter")
	var feet := _player().global_position
	var facing := _player().facing
	await _press(KEY_E)
	for key: Key in MOVE_KEYS:
		await _hold(key, 12)
	# The player was walked into the Lamplighter to face it; the solver still settles that contact by
	# about 0.01 px, so "did not move" allows 0.05 px (a walking step is about 0.9 px a frame).
	assert_vector(_player().global_position).is_equal_approx(feet, Vector2(0.05, 0.05))
	assert_that(_player().facing).is_equal(facing)
	assert_int(_player().get_state()).is_equal(Player.State.INTERACTING)
	assert_bool(_box().is_open()).is_true()
	await _advance_to_choice()
	await _choose(0)
	await _finish_conversation()
	# Control: the same keys move the player once the conversation is over (away from the Lamplighter).
	await _hold(KEY_A, 12)
	assert_float(_player().global_position.x).is_less(feet.x - 4.0)


func test_an_exit_cannot_be_walked_into_mid_conversation() -> void:
	await _walk_to_yard()
	var arrivals: int = _transitions
	await _face_npc(&"Lamplighter")
	await _press(KEY_E)
	assert_bool(_box().is_open()).is_true()
	# Next to the yard's west exit (x 0-16) while the conversation is open.
	_player().place_at(Vector2(26, 184), Vector2i.LEFT)
	await _hold(KEY_A, 40)
	assert_int(_transitions).is_equal(arrivals)
	assert_vector(_player().global_position).is_equal(Vector2(26, 184))
	await _advance_to_choice()
	await _choose(0)
	await _finish_conversation()
	assert_int(_transitions).is_equal(arrivals)
	# Control: the same walk works once the conversation is over.
	await _hold_until_transition(KEY_A)
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(STREET))


## No door stands next to an NPC in the demo, so the conversation is requested the way an NpcHook does,
## on the bus, while the player stands at the study door with it as the Interactor's target.
func test_a_door_cannot_be_used_mid_conversation() -> void:
	_player().place_at(Vector2(456, 150), Vector2i.UP)
	await _hold(KEY_W, 20)
	await _await_target(&"DoorToStudy")
	EventBus.npc_talk_requested.emit(LAMPLIGHTER, load(DIALOGUE), "lamplighter")
	assert_bool(_box().is_open()).is_true()
	await _advance_to_choice()
	await _choose(0)
	await _finish_conversation()
	assert_int(_transitions).is_equal(0)
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(STREET))
	assert_str(_target_name()).is_equal("DoorToStudy")
	# Control: the door was a live target all along.
	await _press(KEY_E)
	await _wait_until(func() -> bool: return SceneRouter.current_location().location_id == STUDY)
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(STUDY))


## As above: the conversation is requested on the bus while the player faces the study letter.
func test_inspecting_is_impossible_mid_conversation() -> void:
	await _through_door(Vector2(456, 150), &"DoorToStudy", STUDY)
	_player().place_at(Vector2(252, 172), Vector2i.UP)
	await _await_target(&"InspectLetter")
	EventBus.npc_talk_requested.emit(LAMPLIGHTER, load(DIALOGUE), "lamplighter")
	await _advance_to_choice()
	await _choose(0)
	await _finish_conversation()
	assert_int(_inspects).is_equal(0)
	assert_bool(_notice().is_open()).is_false()
	assert_bool(GameState.has_flag(LETTER_FLAG)).is_false()
	# Control: the letter was a live target all along.
	await _press(KEY_E)
	assert_int(_inspects).is_equal(1)
	assert_bool(GameState.has_flag(LETTER_FLAG)).is_true()


# --- Steps ----------------------------------------------------------------------------------------------

## From the street (anywhere), into the yard through the real east exit.
func _walk_to_yard() -> void:
	_player().place_at(Vector2(912, 248), Vector2i.RIGHT)
	await _hold_until_transition(KEY_D)
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(YARD))


## Stands below `door_name`, walks up to it and uses it with `interact`.
func _through_door(feet: Vector2, door_name: StringName, arrive: StringName) -> void:
	_player().place_at(feet, Vector2i.UP)
	await _hold(KEY_W, 20)
	await _await_target(door_name)
	await _press(KEY_E)
	await _wait_until(func() -> bool:
		return SceneRouter.current_location().location_id == arrive and not SceneRouter.is_transitioning())
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(arrive))


## Puts the player 20 px west of the NPC, walks into it and waits for its hook to be the target.
func _face_npc(npc_name: StringName) -> void:
	var npc := _npc(npc_name)
	_player().place_at(npc.global_position + Vector2(-20, 0), Vector2i.RIGHT)
	await _hold(KEY_D, 20)
	await _await_target(&"NpcHook", npc)


## Talks to the NPC and returns its first line, then pages to the end, choosing the first response at a
## choice.
func _talk_line(npc_name: StringName) -> String:
	await _face_npc(npc_name)
	await _press(KEY_E)
	if not _box().is_open():
		return "<the box did not open>"
	var line := _box().get_text()
	await _finish_conversation()
	return line


## Presses `interact` until the current line is complete and shows responses.
func _advance_to_choice() -> void:
	for i: int in 12:
		if _box().is_line_complete() and not _box().get_response_texts().is_empty():
			return
		await _press_and_settle(KEY_E)
	fail("no choice reached; the box shows '%s'" % _box().get_text())


## Moves the selection to `index` with real move events, then confirms it with `interact`.
func _choose(index: int) -> void:
	assert_int(index).is_greater_equal(0)
	while _box().get_selected() < index:
		var before := _box().get_selected()
		await _press(KEY_S)
		if _box().get_selected() == before:
			fail("the selection did not move")
			return
	assert_int(_box().get_selected()).is_equal(index)
	await _press_and_settle(KEY_E)


## Presses `interact` until the box closes, choosing the first response at any further choice.
func _finish_conversation() -> void:
	for i: int in 20:
		if not _box().is_open():
			return
		await _press_and_settle(KEY_E)
	fail("the conversation did not end; the box shows '%s'" % _box().get_text())


## Presses `key` and waits until the box visibly reacts (line, completion, selection or open state).
func _press_and_settle(key: Key) -> void:
	var before := _box_snapshot()
	await _press(key)
	await _wait_until(func() -> bool: return _box_snapshot() != before)


func _box_snapshot() -> Array:
	return [_box().is_open(), _box().get_text(), _box().is_line_complete(), _box().get_selected()]


## Holds `key` until SceneRouter starts a transition, then waits for it to finish.
func _hold_until_transition(key: Key) -> void:
	var before: int = _transitions
	_key_event(key, true)
	await _wait_until(func() -> bool: return _transitions > before)
	_key_event(key, false)
	await _wait_until(func() -> bool: return not SceneRouter.is_transitioning())
	assert_int(_transitions).override_failure_message("no transition started").is_greater(before)


func _assert_blocks_the_player(npc: Npc) -> void:
	_player().place_at(npc.global_position + Vector2(-24, 0), Vector2i.RIGHT)
	await _hold(KEY_D, 40)
	# Two 10 px feet capsules touch at 10 px apart; with no body there the player would walk through.
	assert_float(_player().global_position.x).is_between(npc.global_position.x - 10.5, npc.global_position.x - 9.5)


func _assert_ferryman(ferryman: Npc, present: bool) -> void:
	assert_object(ferryman).is_not_null()
	assert_bool(ferryman.visible).override_failure_message("Ferryman visible: expected %s" % present).is_equal(present)
	assert_int(ferryman.collision_layer).is_equal(NPC_LAYER if present else 0)
	assert_bool(ferryman.get_hook().enabled).is_equal(present)


# --- Input ----------------------------------------------------------------------------------------------

func _press(key: Key) -> void:
	_key_event(key, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_key_event(key, false)
	await get_tree().process_frame
	await get_tree().process_frame


func _hold(key: Key, frames: int) -> void:
	_key_event(key, true)
	await _physics_frames(frames)
	_key_event(key, false)
	await _physics_frames(4)


func _key_event(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


# --- Waiting --------------------------------------------------------------------------------------------

func _wait_until(done: Callable) -> void:
	for i: int in WAIT_FRAMES:
		if done.call():
			return
		await get_tree().process_frame
	fail("timed out after %d frames" % WAIT_FRAMES)


## After a teleport the Interactor sees new overlaps only after a physics step or two.
func _await_target(target_name: StringName, owner_npc: Npc = null) -> void:
	for i: int in 30:
		var target := _interactor().target
		if target != null and target.name == target_name and (owner_npc == null or target.get_parent() == owner_npc):
			return
		await get_tree().physics_frame
	fail("the target is '%s', not %s" % [_target_name(), target_name])


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


# --- Signals and lookups --------------------------------------------------------------------------------

func _record_sessions() -> void:
	_box().session_factory = func() -> DialogueSession:
		_session = RecordingSession.new()
		return _session


func _on_started(character_id: StringName) -> void:
	_started.append(character_id)


func _on_ended(character_id: StringName) -> void:
	_ended.append(character_id)
	var ferryman := _npc(&"Ferryman") if SceneRouter.current_location().location_id == YARD else null
	if ferryman != null and character_id == LAMPLIGHTER and _ferryman_at_end.is_empty():
		_ferryman_at_end.append(ferryman.visible and ferryman.collision_layer == NPC_LAYER and ferryman.get_hook().enabled)


func _on_inspect(_lines: PackedStringArray) -> void:
	_inspects += 1


func _on_transition() -> void:
	_transitions += 1


func _approaches(step: DialogueStep) -> Array[StringName]:
	var approaches: Array[StringName] = []
	for view: DialogueResponseView in step.responses:
		approaches.append(view.approach)
	return approaches


func _npc(npc_name: StringName) -> Npc:
	return SceneRouter.current_location().get_sorted_root().get_node_or_null(NodePath(String(npc_name))) as Npc


func _player() -> Player:
	return _main.get(&"_player") as Player


func _interactor() -> Interactor:
	return _player().get_node(^"Interactor") as Interactor


func _target_name() -> String:
	var target := _interactor().target
	return String(target.name) if target != null else ""


func _box() -> DialogueBox:
	return _main.get_node(^"UI/DialogueBox") as DialogueBox


func _notice() -> InspectNotice:
	return _main.get_node(^"UI/InspectNotice") as InspectNotice


func _prompt() -> InteractionPrompt:
	return _main.get_node(^"UI/InteractionPrompt") as InteractionPrompt
