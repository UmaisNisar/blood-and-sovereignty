extends GdUnitTestSuite
## The AbilityStatus contract for agent B2's abilities (M14 plan §4A, E13): each is in the group `player_ability` on
## the real player scene with its `hud_order` (Feed 0), a `use_refused` signal and a `get_status()` with every field
## filled. M14 §4C (G2, G3) removed Bolt, Grasp and Frenzy (and their actions) and Blood costs from the contract.

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const MINE: Dictionary[String, Array] = {
	"Feeding": [&"feed", 0],
}

var _adrian: Player = null


func after_test() -> void:
	if is_instance_valid(_adrian):
		_adrian.free()


func test_each_ability_meets_the_contract() -> void:
	_adrian = PLAYER_SCENE.instantiate()
	add_child(_adrian)
	await get_tree().physics_frame
	var in_group: Array[Node] = get_tree().get_nodes_in_group(AbilityStatus.GROUP)
	for node_name: String in MINE:
		var node := _adrian.get_node(NodePath(node_name))
		var expected: Array = MINE[node_name]
		assert_bool(node in in_group).override_failure_message(node_name + " not in the group").is_true()
		assert_bool(node.has_signal(&"use_refused")).is_true()
		assert_int(node.get(&"hud_order") as int).override_failure_message(node_name).is_equal(expected[1] as int)
		var status := node.call(&"get_status") as AbilityStatus
		assert_str(String(status.action)).is_equal(String(expected[0]))
		assert_bool(InputMap.has_action(status.action)).is_true()
		assert_str(String(status.id)).is_not_empty()
		assert_str(status.display_name).is_not_empty()
		assert_str(status.summary).is_not_empty()
		assert_bool(status.summary.contains("0") or status.summary.contains("5")).is_false()  # no digits needed


func test_the_removed_actions_are_gone() -> void:
	for action: StringName in [&"blood_frenzy", &"predatory_grasp", &"blood_bolt"]:
		assert_bool(InputMap.has_action(action)).override_failure_message(String(action)).is_false()


func _assert_only(action: StringName, key: Key, button: JoyButton) -> void:
	var keys: Array[Key] = []
	var buttons: Array[JoyButton] = []
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			assert_int((event as InputEventKey).keycode).is_equal(KEY_NONE)
			keys.append((event as InputEventKey).physical_keycode)
		elif event is InputEventJoypadButton:
			buttons.append((event as InputEventJoypadButton).button_index)
	assert_array(keys).is_equal([key])
	assert_array(buttons).is_equal([button])
	for other: StringName in InputMap.get_actions():
		if other == action or String(other).begins_with("ui_"):
			continue
		for event: InputEvent in InputMap.action_get_events(other):
			var clash: bool = (event is InputEventKey and (event as InputEventKey).physical_keycode == key) \
					or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == button)
			assert_bool(clash).override_failure_message("%s also uses %s's binding" % [other, action]).is_false()
