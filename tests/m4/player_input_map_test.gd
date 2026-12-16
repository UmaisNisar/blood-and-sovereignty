extends GdUnitTestSuite
## The M4 input map in project.godot (M4 plan D1, D6; TDD §9 "Player"): keyboard and gamepad for every
## action the player and the Interactor read.


func test_move_actions_have_keys_stick_and_dpad() -> void:
	_assert_bindings(&"move_up", [KEY_W, KEY_UP], JOY_AXIS_LEFT_Y, -1.0, [JOY_BUTTON_DPAD_UP])
	_assert_bindings(&"move_down", [KEY_S, KEY_DOWN], JOY_AXIS_LEFT_Y, 1.0, [JOY_BUTTON_DPAD_DOWN])
	_assert_bindings(&"move_left", [KEY_A, KEY_LEFT], JOY_AXIS_LEFT_X, -1.0, [JOY_BUTTON_DPAD_LEFT])
	_assert_bindings(&"move_right", [KEY_D, KEY_RIGHT], JOY_AXIS_LEFT_X, 1.0, [JOY_BUTTON_DPAD_RIGHT])


func test_interact_has_keys_and_the_bottom_face_button() -> void:
	_assert_bindings(&"interact", [KEY_E, KEY_SPACE, KEY_ENTER], JOY_AXIS_INVALID, 0.0, [JOY_BUTTON_A])


func test_dead_zones() -> void:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		assert_float(InputMap.action_get_deadzone(action)).is_equal_approx(0.25, 0.001)
	assert_float(InputMap.action_get_deadzone(&"interact")).is_equal_approx(0.5, 0.001)


func _assert_bindings(action: StringName, keys: Array[Key], axis: JoyAxis, axis_value: float,
		buttons: Array[JoyButton]) -> void:
	assert_bool(InputMap.has_action(action)).override_failure_message("missing action %s" % action).is_true()
	var found_keys: Array[Key] = []
	var found_buttons: Array[JoyButton] = []
	var found_axis: bool = axis == JOY_AXIS_INVALID
	for event: InputEvent in InputMap.action_get_events(action):
		assert_int(event.device).override_failure_message("%s binds one device only" % action).is_equal(-1)
		if event is InputEventKey:
			found_keys.append((event as InputEventKey).physical_keycode)
		elif event is InputEventJoypadButton:
			found_buttons.append((event as InputEventJoypadButton).button_index)
		elif event is InputEventJoypadMotion:
			var motion: InputEventJoypadMotion = event
			found_axis = found_axis or (motion.axis == axis and signf(motion.axis_value) == signf(axis_value))
	assert_array(found_keys).contains_exactly_in_any_order(keys)
	assert_array(found_buttons).contains_exactly_in_any_order(buttons)
	assert_bool(found_axis).override_failure_message("%s has no stick axis" % action).is_true()
