extends GdUnitTestSuite
## The M7 actions in project.godot's input map (M7 plan §5): `senses` (Q, gamepad Y) and `journal` (J, Tab,
## gamepad Back), physical keycodes and any device, as the M4 and M6 actions; and none of their keys or
## buttons is bound to another of the project's actions. Godot's built-in `ui_*` actions are left out: Tab is
## also `ui_focus_next`, which only moves focus between controls (none has focus in play; the debug menu's
## buttons do, and the journal never opens over it).

const NEW_ACTIONS: Array[StringName] = [&"senses", &"journal"]


func test_senses_is_q_and_gamepad_y() -> void:
	_assert_bindings(&"senses", [KEY_Q], [JOY_BUTTON_Y])


func test_journal_is_j_tab_and_gamepad_back() -> void:
	_assert_bindings(&"journal", [KEY_J, KEY_TAB], [JOY_BUTTON_BACK])


func test_no_other_project_action_uses_their_keys_or_buttons() -> void:
	for action: StringName in NEW_ACTIONS:
		for event: InputEvent in InputMap.action_get_events(action):
			for other: StringName in InputMap.get_actions():
				if other == action or String(other).begins_with("ui_"):
					continue
				assert_bool(InputMap.event_is_action(event, other, true)).override_failure_message(
						"%s of %s is also on %s" % [event.as_text(), action, other]).is_false()


func _assert_bindings(action: StringName, keys: Array[Key], buttons: Array[JoyButton]) -> void:
	assert_bool(InputMap.has_action(action)).override_failure_message("missing action %s" % action).is_true()
	var found_keys: Array[Key] = []
	var found_buttons: Array[JoyButton] = []
	for event: InputEvent in InputMap.action_get_events(action):
		assert_int(event.device).override_failure_message("%s binds one device only" % action).is_equal(-1)
		if event is InputEventKey:
			var key := event as InputEventKey
			assert_int(key.keycode).override_failure_message("%s uses physical keys" % action).is_equal(KEY_NONE)
			found_keys.append(key.physical_keycode)
		elif event is InputEventJoypadButton:
			found_buttons.append((event as InputEventJoypadButton).button_index)
		else:
			fail("%s has an unexpected event %s" % [action, event])
	assert_array(found_keys).contains_exactly_in_any_order(keys)
	assert_array(found_buttons).contains_exactly_in_any_order(buttons)
	assert_float(InputMap.action_get_deadzone(action)).is_equal_approx(0.5, 0.001)
