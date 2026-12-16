extends GdUnitTestSuite
## Scene tests on the real game: core/main/main.tscn with the real registry, locations, player, camera,
## SceneRouter autoload and UI. Input is injected as real events (keys by physical keycode, joypad axis
## and button events through Input.parse_input_event), so the project's input map is part of what is
## tested. Fades are set to 0 s to keep the suite quick; they still take a frame each.
##
## Contact lines used below (where the feet shape first touches, measured with a shape query): in the
## study the left wall at x 21 and the desk's front at y 118; on the street the facade at y 134 and the
## barrel pair (228/244, 140) at y 146 for x 236. A body pushed into a wall rests within 0.1 px of it.

const MAIN_SCENE := "res://core/main/main.tscn"
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const STREET := &"loc_demo_street"
const STUDY := &"loc_demo_study"
const YARD := &"loc_demo_yard"
const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const TIMEOUT_MS := 4000

var _main: Node
var _saved_registry: LocationRegistry
var _saved_durations: Array[float] = []


func before_test() -> void:
	_saved_registry = SceneRouter.registry
	_saved_durations = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds,
			SceneRouter.first_fade_in_seconds]
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)


func after_test() -> void:
	for action: StringName in MOVES:
		Input.action_release(action)
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		_stick(axis, 0.0)
	await _physics_frames(2)
	_main.free()
	SceneRouter.setup(null, null, null, null)
	SceneRouter.registry = _saved_registry
	SceneRouter.fade_out_seconds = _saved_durations[0]
	SceneRouter.fade_in_seconds = _saved_durations[1]
	SceneRouter.first_fade_in_seconds = _saved_durations[2]


# --- Collision ------------------------------------------------------------------------------------------

func test_study_wall_stops_the_player() -> void:
	await _travel(STUDY, &"from_street")
	var stop := await _walk_into(Vector2(40, 150), &"move_left", 40)
	assert_float(stop.x).is_between(21.0, 21.1)
	assert_float(stop.y).is_equal_approx(150.0, 0.01)


func test_study_desk_stops_the_player() -> void:
	await _travel(STUDY, &"from_street")
	var stop := await _walk_into(Vector2(232, 140), &"move_up", 40)
	assert_float(stop.y).is_between(118.0, 118.1)


func test_street_facade_stops_the_player() -> void:
	var stop := await _walk_into(Vector2(360, 156), &"move_up", 40)
	assert_float(stop.y).is_between(134.0, 134.1)


func test_street_barrels_stop_the_player() -> void:
	var stop := await _walk_into(Vector2(236, 170), &"move_up", 45)
	assert_float(stop.y).is_between(146.0, 146.1)


# --- Doors and exits ------------------------------------------------------------------------------------

func test_door_round_trip_street_study_street() -> void:
	_assert_at(STREET, Vector2(360, 156), Vector2i.DOWN)
	assert_vector(_camera().global_position).is_equal(Vector2(360, 180))  # clamped at the top edge

	_player().place_at(Vector2(456, 150), Vector2i.DOWN)
	await _hold(&"move_up", 20)
	assert_str(_target_name()).is_equal("DoorToStudy")
	await _through_transition(_press_key.bind(KEY_E))
	_assert_at(STUDY, Vector2(328, 76), Vector2i.DOWN)
	assert_vector(_camera().global_position).is_equal(Vector2(200, 104))  # a small room is centred

	await _hold(&"move_up", 30)
	assert_str(_target_name()).is_equal("DoorToStreet")
	await _through_transition(_press_key.bind(KEY_SPACE))
	_assert_at(STREET, Vector2(456, 156), Vector2i.DOWN)
	assert_vector(_camera().global_position).is_equal(Vector2(456, 180))


func test_edge_exit_round_trip_street_yard_street() -> void:
	_player().place_at(Vector2(912, 248), Vector2i.LEFT)
	Input.action_press(&"move_right")
	await await_signal_on(SceneRouter, "transition_started", [], TIMEOUT_MS)
	Input.action_release(&"move_right")
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	_assert_at(YARD, Vector2(48, 184), Vector2i.RIGHT)

	Input.action_press(&"move_left")
	await await_signal_on(SceneRouter, "transition_started", [], TIMEOUT_MS)
	Input.action_release(&"move_left")
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	_assert_at(STREET, Vector2(912, 248), Vector2i.LEFT)


## QA M4 S3: an edge exit must cover the whole walkable edge. Along the lowest walkable row (feet y 360
## on the street, 248 in the yard) walking into the edge used to press against the map edge instead.
func test_edge_exits_fire_along_the_lowest_walkable_row() -> void:
	_player().place_at(Vector2(930, 360), Vector2i.RIGHT)
	Input.action_press(&"move_right")
	await await_signal_on(SceneRouter, "transition_started", [], TIMEOUT_MS)
	Input.action_release(&"move_right")
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	_assert_at(YARD, Vector2(48, 184), Vector2i.RIGHT)

	_player().place_at(Vector2(40, 248), Vector2i.LEFT)
	Input.action_press(&"move_left")
	await await_signal_on(SceneRouter, "transition_started", [], TIMEOUT_MS)
	Input.action_release(&"move_left")
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	_assert_at(STREET, Vector2(912, 248), Vector2i.LEFT)


# --- Inspecting -----------------------------------------------------------------------------------------

func test_inspecting_the_desk_blocks_movement_until_the_notice_closes() -> void:
	await _travel(STUDY, &"from_street")
	_player().place_at(Vector2(232, 124), Vector2i.UP)
	await _await_target()
	assert_str(_target_name()).is_equal("InspectDesk")
	assert_str(_prompt().get_text()).is_equal("[E] Inspect")

	await _press_key(KEY_E)
	assert_bool(_notice().is_open()).is_true()
	assert_str(_notice().get_text()).starts_with("A writing desk")
	assert_bool(_player().is_input_enabled()).is_false()
	assert_bool(_prompt().visible).is_false()
	await _hold(&"move_down", 15)
	assert_vector(_player().global_position).is_equal(Vector2(232, 124))

	await _press_key(KEY_E)  # page 2
	assert_int(_notice().get_page()).is_equal(1)
	await _press_key(KEY_ENTER)  # close
	assert_bool(_notice().is_open()).is_false()
	assert_bool(_player().is_input_enabled()).is_true()
	await _physics_frames(2)
	assert_bool(_prompt().visible).is_true()
	await _hold(&"move_down", 15)
	assert_float(_player().global_position.y).is_greater(130.0)


# --- Gamepad --------------------------------------------------------------------------------------------

func test_joypad_stick_moves_and_respects_the_dead_zone() -> void:
	var start := _player().global_position
	_stick(JOY_AXIS_LEFT_X, 1.0)
	await _physics_frames(20)
	_stick(JOY_AXIS_LEFT_X, 0.0)
	await _physics_frames(6)
	assert_float(_player().global_position.x - start.x).is_greater(12.0)
	assert_that(_player().facing).is_equal(Vector2i.RIGHT)

	var rest := _player().global_position
	_stick(JOY_AXIS_LEFT_Y, 0.2)  # inside the 0.25 radial dead zone
	await _physics_frames(15)
	assert_vector(_player().global_position).is_equal(rest)
	_stick(JOY_AXIS_LEFT_Y, -1.0)
	await _physics_frames(10)
	assert_float(_player().global_position.y).is_less(rest.y - 4.0)
	assert_that(_player().facing).is_equal(Vector2i.UP)


func test_joypad_button_zero_inspects_and_closes() -> void:
	_player().place_at(Vector2(392, 150), Vector2i.DOWN)
	_stick(JOY_AXIS_LEFT_Y, -1.0)
	await _physics_frames(25)
	_stick(JOY_AXIS_LEFT_Y, 0.0)
	await _physics_frames(4)
	assert_str(_target_name()).is_equal("InspectWindow")
	assert_str(_prompt().get_text()).is_equal("(A) Inspect")

	await _press_button(JOY_BUTTON_A)
	assert_bool(_notice().is_open()).is_true()
	assert_bool(_player().is_input_enabled()).is_false()
	await _press_button(JOY_BUTTON_A)
	await _press_button(JOY_BUTTON_A)
	assert_bool(_notice().is_open()).is_false()
	assert_bool(_player().is_input_enabled()).is_true()


# --- Helpers --------------------------------------------------------------------------------------------

## Runs `action` (which may finish after the transition already has, with 0 s fades) and waits until
## SceneRouter reports the transition finished.
func _through_transition(action: Callable) -> void:
	var finished: Array[bool] = [false]
	var on_finished := func() -> void: finished[0] = true
	SceneRouter.transition_finished.connect(on_finished)
	await action.call()
	for i: int in 240:
		if finished[0]:
			break
		await get_tree().physics_frame
	SceneRouter.transition_finished.disconnect(on_finished)
	assert_bool(finished[0]).override_failure_message("no transition finished").is_true()


func _travel(location_id: StringName, spawn_id: StringName) -> void:
	SceneRouter.go_to(location_id, spawn_id)
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)


## Puts the feet at `from`, holds `action` for `frames` physics frames, and returns where the feet ended.
## Also checks the player has come to rest: pressed into a wall, the body still moves by about 0.005 px
## a frame as the solver pushes it out and back, so "at rest" allows 0.01 px.
func _walk_into(from: Vector2, action: StringName, frames: int) -> Vector2:
	_player().place_at(from, Vector2i.DOWN)
	Input.action_press(action)
	await _physics_frames(frames)
	var before := _player().global_position
	await _physics_frames(5)
	Input.action_release(action)
	assert_vector(_player().global_position).is_equal_approx(before, Vector2(0.01, 0.01))
	return before


func _hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await _physics_frames(frames)
	Input.action_release(action)
	await _physics_frames(4)


func _press_key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	await _send(event)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	await _send(event)


func _press_button(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = button
	event.pressed = true
	await _send(event)
	event = event.duplicate() as InputEventJoypadButton
	event.pressed = false
	await _send(event)


func _stick(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


## Parsed events are buffered until the next frame; wait two so the event has been handled.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


## After a teleport the Interactor sees the new overlaps only after a physics step or two.
func _await_target() -> void:
	for i: int in 10:
		if not _target_name().is_empty():
			return
		await get_tree().physics_frame


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _assert_at(location_id: StringName, feet: Vector2, facing: Vector2i) -> void:
	var location := SceneRouter.current_location()
	assert_str(String(location.location_id)).is_equal(String(location_id))
	assert_int((_main.get_node(^"World/WorldRoot") as Node).get_child_count()).is_equal(1)
	assert_object(_player().get_parent()).is_same(location.get_sorted_root())
	assert_vector(_player().global_position).is_equal(feet)
	assert_that(_player().facing).is_equal(facing)
	assert_bool(_player().is_input_enabled()).is_true()


func _player() -> Player:
	for child: Node in SceneRouter.current_location().get_sorted_root().get_children():
		if child is Player:
			return child as Player
	return null


func _camera() -> WorldCamera:
	return _main.get_node(^"World/WorldCamera") as WorldCamera


func _notice() -> InspectNotice:
	return _main.get_node(^"UI/InspectNotice") as InspectNotice


func _prompt() -> InteractionPrompt:
	return _main.get_node(^"UI/InteractionPrompt") as InteractionPrompt


func _target_name() -> String:
	var target: Interactable = (_player().get_node(^"Interactor") as Interactor).target
	return String(target.name) if target != null else ""
