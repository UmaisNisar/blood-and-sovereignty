extends GdUnitTestSuite
## The M8 combat actions in project.godot's input map (M8 plan D4): `attack` (K, gamepad X), `dash` (L, Shift,
## gamepad RT; Blood Veil since M14) and `feed` (F, gamepad LT; `blood_bolt`, I and RB, went in M14 §4C), physical
## keycodes and any device, dead zone 0.5; and none of their keys, buttons or axes is bound to another of the
## project's actions. Godot's built-in `ui_*` actions are left out, as in tests/m7/ui_input_map_test.gd.

const NEW_ACTIONS: Array[StringName] = [&"attack", &"dash", &"feed"]


func test_attack_is_k_and_gamepad_x() -> void:
	_assert_bindings(&"attack", [KEY_K], [JOY_BUTTON_X], [])


func test_dash_is_l_shift_and_the_right_trigger() -> void:
	_assert_bindings(&"dash", [KEY_L, KEY_SHIFT], [], [JOY_AXIS_TRIGGER_RIGHT])


func test_blood_bolt_is_gone() -> void:
	assert_bool(InputMap.has_action(&"blood_bolt")).is_false()


func test_shadow_step_is_gone_since_m14() -> void:
	# M14 plan E1: Blood Veil (on `dash`) replaced Shadow Step; its O and LB bindings went with the action.
	assert_bool(InputMap.has_action(&"shadow_step")).is_false()


func test_feed_is_f_and_the_left_trigger() -> void:
	_assert_bindings(&"feed", [KEY_F], [], [JOY_AXIS_TRIGGER_LEFT])


func test_no_other_project_action_uses_their_keys_buttons_or_axes() -> void:
	for action: StringName in NEW_ACTIONS:
		for event: InputEvent in InputMap.action_get_events(action):
			for other: StringName in InputMap.get_actions():
				if other == action or String(other).begins_with("ui_"):
					continue
				assert_bool(InputMap.event_is_action(event, other, true)).override_failure_message(
						"%s of %s is also on %s" % [event.as_text(), action, other]).is_false()


func _assert_bindings(action: StringName, keys: Array[Key], buttons: Array[JoyButton], axes: Array[JoyAxis]) -> void:
	assert_bool(InputMap.has_action(action)).override_failure_message("missing action %s" % action).is_true()
	var found_keys: Array[Key] = []
	var found_buttons: Array[JoyButton] = []
	var found_axes: Array[JoyAxis] = []
	for event: InputEvent in InputMap.action_get_events(action):
		assert_int(event.device).override_failure_message("%s binds one device only" % action).is_equal(-1)
		if event is InputEventKey:
			var key := event as InputEventKey
			assert_int(key.keycode).override_failure_message("%s uses physical keys" % action).is_equal(KEY_NONE)
			found_keys.append(key.physical_keycode)
		elif event is InputEventJoypadButton:
			found_buttons.append((event as InputEventJoypadButton).button_index)
		elif event is InputEventJoypadMotion:
			var motion := event as InputEventJoypadMotion
			assert_float(motion.axis_value).override_failure_message("%s's trigger is pressed toward +1" % action) \
					.is_equal_approx(1.0, 0.001)
			found_axes.append(motion.axis)
		else:
			fail("%s has an unexpected event %s" % [action, event])
	assert_array(found_keys).contains_exactly_in_any_order(keys)
	assert_array(found_buttons).contains_exactly_in_any_order(buttons)
	assert_array(found_axes).contains_exactly_in_any_order(axes)
	assert_float(InputMap.action_get_deadzone(action)).is_equal_approx(0.5, 0.001)
