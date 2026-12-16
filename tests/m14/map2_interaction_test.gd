extends GdUnitTestSuite
## M14 §4E (agent MU): the map still works with the reworked layers, on the real map content and the HQ's screen.
## - Keyboard and gamepad navigation reach every known target (the four directions, from where it opens).
## - A real key and a real D-pad press still move the selection (the marks layer takes no input).
## - The mouse: a click on a known place's marker selects it; moving over a district inks its edge; leaving clears it.
## - Adrian's pin follows SceneRouter.location_changed onto his new place, and stays the last mark.

const SCREEN_SCENE := "res://ui/map/map_screen.tscn"
const Fakes := preload("res://tests/m14/fixtures/map_fakes.gd")
const FactionFakes := preload("res://tests/m11/fixtures/ui_factions_fakes.gd")
const M10Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const DIRECTIONS: Array[StringName] = [MenuInput.UP, MenuInput.DOWN, &"move_left", &"move_right"]

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _state: Fakes.FakeState
var _quests: Fakes.FakeQuests
var _factions: FactionFakes.FakeFactions
var _cycle: M10Fakes.FakeCycle
var _screen: MapScreen
var _map: GravenholmMap
var _here: StringName = &"loc_demo_hq"


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_here = &"loc_demo_hq"  # the suite instance is shared between tests
	_state = Fakes.FakeState.new()
	_state.flags = {&"flag_slice_active": true, &"flag_visited_loc_demo_hq": true}
	_quests = Fakes.FakeQuests.new()
	_quests.registry = load(QuestRegistry.PATH) as QuestRegistry
	_factions = FactionFakes.FakeFactions.new()
	_cycle = M10Fakes.FakeCycle.new()
	_cycle.planned = &"op_slice_warehouse"
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_state, _quests, _factions, _cycle]:
		_layer.add_child(node)
	_screen = (load(SCREEN_SCENE) as PackedScene).instantiate() as MapScreen
	_screen.night_cycle = _cycle
	_layer.add_child(_screen)
	_map = _screen.get_map()
	_map.data = load(MapData.PATH) as MapData
	_map.game_state = _state
	_map.factions = _factions
	_map.quests = _quests
	_map.night_cycle = _cycle
	_map.quest_registry = _quests.registry
	_map.operation_registry = load(OperationRegistry.PATH) as OperationRegistry
	_map.location_source = func() -> StringName: return _here


func after_test() -> void:
	_layer.free()


func test_the_directions_reach_every_known_target() -> void:
	for flags: Dictionary in [{}, {&"flag_visited_loc_slice_docks": true, &"flag_visited_loc_slice_warehouse": true}]:
		_state.flags.merge(flags, true)
		_screen.open()
		var targets: Dictionary[StringName, Vector2] = _map.get_knowledge().targets()
		var reached: Dictionary[StringName, bool] = {_map.get_selected(): true}
		var queue: Array[StringName] = [_map.get_selected()]
		while not queue.is_empty():
			var from: StringName = queue.pop_front()
			for action: StringName in DIRECTIONS:
				_map.select(from)
				assert_bool(_map.handle_action(action)).is_true()
				if not reached.has(_map.get_selected()):
					reached[_map.get_selected()] = true
					queue.append(_map.get_selected())
		for id: StringName in targets:
			assert_bool(reached.has(id)).override_failure_message("%s can't be reached" % id).is_true()
		assert_int(reached.size()).is_equal(targets.size())
		_screen.close()


func test_a_key_and_the_d_pad_still_move_it() -> void:
	_screen.open()
	await _keys.next_frame()
	var points: Dictionary[StringName, Vector2] = _map.get_knowledge().targets()
	var start: StringName = _map.get_selected()
	var right: StringName = MapKnowledge.step(points, start, Vector2.RIGHT)
	assert_str(String(right)).is_not_equal(String(start))
	await _keys.tap_key_later(KEY_D)
	assert_str(String(_map.get_selected())).is_equal(String(right))
	await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_LEFT, true))
	await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_LEFT, false))
	assert_str(String(_map.get_selected())).is_equal(String(MapKnowledge.step(points, right, Vector2.LEFT)))


func test_the_mouse_selects_a_marked_place_and_hovering_inks_a_district() -> void:
	_screen.open()
	await _keys.next_frame()
	var canvas: MapCanvas = _map.get_map_canvas()
	await _mouse(canvas, MapMarks.centre(_map.data.find_place(&"place_quay")), true)
	assert_str(String(_map.get_selected())).is_equal("place_quay")
	var garrison: Vector2 = _map.data.find_district(&"dist_garrison").anchor  # on its own mask colour (content test)
	await _mouse(canvas, garrison, false)
	assert_str(String(canvas.hovered)).is_equal("dist_garrison")
	assert_array(canvas.inked_districts()).is_equal([&"dist_lowtown", &"dist_garrison"])
	canvas.notification(Control.NOTIFICATION_MOUSE_EXIT)
	assert_str(String(canvas.hovered)).is_empty()
	assert_array(canvas.inked_districts()).is_equal([&"dist_lowtown"])
	# Review S4: with the mouse resting on a district, moving the selection by keyboard or pad drops the hover, so
	# only the selected district's edge is inked.
	await _mouse(canvas, garrison, false)
	assert_bool(_map.handle_action(&"move_right")).is_true()
	assert_str(String(canvas.hovered)).is_empty()
	assert_int(canvas.inked_districts().size()).is_less_equal(1)


func test_the_pin_follows_a_location_change_and_stays_on_top() -> void:
	_screen.open()
	var canvas: MapCanvas = _map.get_map_canvas()
	var before: Array = canvas.get_marks().plan()[-1]
	assert_str(String(before[0])).is_equal(String(MapMarks.HERE))
	assert_str(String(before[2])).is_equal("place_hq")
	_state.flags[&"flag_visited_loc_slice_docks"] = true
	_here = &"loc_slice_docks"
	SceneRouter.location_changed.emit(&"loc_slice_docks")
	var after: Array = canvas.get_marks().plan()[-1]
	assert_str(String(after[0])).is_equal(String(MapMarks.HERE))
	assert_str(String(after[2])).is_equal("place_quay")
	assert_vector(after[3] as Vector2).is_not_equal(before[3] as Vector2)
	assert_vector(canvas.here_point()).is_equal(after[3] as Vector2)


## A press (and release) or a move at map pixel `at`, pushed through the viewport like a real mouse.
func _mouse(canvas: MapCanvas, at: Vector2, click: bool) -> void:
	var where: Vector2 = canvas.get_global_transform_with_canvas() * (at + Vector2(0.5, 0.5))
	var events: Array[InputEvent] = []
	if click:
		for pressed: bool in [true, false]:
			var button := InputEventMouseButton.new()
			button.button_index = MOUSE_BUTTON_LEFT
			button.pressed = pressed
			events.append(button)
	else:
		events.append(InputEventMouseMotion.new())
	for event: InputEvent in events:
		(event as InputEventMouse).position = where
		(event as InputEventMouse).global_position = where
		canvas.get_viewport().push_input(event)
	await _keys.next_frame()
