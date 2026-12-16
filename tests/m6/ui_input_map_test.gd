extends GdUnitTestSuite
## The M6 actions in project.godot's input map (M6 plan D7, D8): `pause` (Esc, Start), `cancel` (Esc,
## Backspace, B) and `debug_menu` (F1). Physical keycodes, as M4's actions; any device.

const KEY_EVENTS := "physical keys"


func test_pause_is_escape_and_start() -> void:
	_assert_bindings(&"pause", [KEY_ESCAPE], [JOY_BUTTON_START])


func test_cancel_is_escape_backspace_and_b() -> void:
	_assert_bindings(&"cancel", [KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_B])


func test_debug_menu_is_f1_only() -> void:
	_assert_bindings(&"debug_menu", [KEY_F1], [])


func test_escape_presses_both_pause_and_cancel() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	assert_bool(event.is_action_pressed(&"pause")).is_true()
	assert_bool(event.is_action_pressed(&"cancel")).is_true()
	assert_bool(event.is_action_pressed(&"interact")).is_false()


func _assert_bindings(action: StringName, keys: Array[Key], buttons: Array[JoyButton]) -> void:
	assert_bool(InputMap.has_action(action)).override_failure_message("missing action %s" % action).is_true()
	var found_keys: Array[Key] = []
	var found_buttons: Array[JoyButton] = []
	for event: InputEvent in InputMap.action_get_events(action):
		assert_int(event.device).override_failure_message("%s binds one device only" % action).is_equal(-1)
		if event is InputEventKey:
			var key := event as InputEventKey
			assert_int(key.keycode).override_failure_message("%s uses %s" % [action, KEY_EVENTS]).is_equal(KEY_NONE)
			found_keys.append(key.physical_keycode)
		elif event is InputEventJoypadButton:
			found_buttons.append((event as InputEventJoypadButton).button_index)
		else:
			fail("%s has an unexpected event %s" % [action, event])
	assert_array(found_keys).contains_exactly_in_any_order(keys)
	assert_array(found_buttons).contains_exactly_in_any_order(buttons)
	assert_float(InputMap.action_get_deadzone(action)).is_equal_approx(0.5, 0.001)
