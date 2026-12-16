extends RefCounted
## Fakes for the ability bar and page tests (M14 plan E13): a fake ability node that follows the AbilityStatus
## contract (group, `get_status()`, `use_refused`, `hud_order`) and test input actions with known bindings.


class FakeAbility:
	extends Node
	signal use_refused(reason: StringName)

	var hud_order: int = 0
	var status := AbilityStatus.new()

	func _ready() -> void:
		add_to_group(AbilityStatus.GROUP)

	## A fresh copy each call, as the real abilities build one per call.
	func get_status() -> AbilityStatus:
		var copy := AbilityStatus.new()
		for field: String in ["id", "display_name", "action", "cooldown_total",
				"cooldown_left", "active", "active_left", "unavailable_reason", "summary"]:
			copy.set(field, status.get(field))
		return copy


## Test actions: [name, key, gamepad event].
const ACTIONS: Array[Array] = [
	[&"test_ab_veil", KEY_SHIFT, "axis_rt"],
	[&"test_ab_bolt", KEY_I, JOY_BUTTON_RIGHT_SHOULDER],
	[&"test_ab_grasp", KEY_O, JOY_BUTTON_LEFT_SHOULDER],
	[&"test_ab_frenzy", KEY_U, JOY_BUTTON_RIGHT_STICK],
	[&"test_ab_senses", KEY_Q, JOY_BUTTON_Y],
	[&"test_ab_feed", KEY_F, "axis_lt"],
]


static func install_actions() -> void:
	for row: Array in ACTIONS:
		var action: StringName = row[0]
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = row[1]
		InputMap.action_add_event(action, key)
		if row[2] is String:
			var axis := InputEventJoypadMotion.new()
			axis.axis = JOY_AXIS_TRIGGER_RIGHT if row[2] == "axis_rt" else JOY_AXIS_TRIGGER_LEFT
			axis.axis_value = 1.0
			InputMap.action_add_event(action, axis)
		else:
			var button := InputEventJoypadButton.new()
			button.button_index = row[2]
			InputMap.action_add_event(action, button)


static func remove_actions() -> void:
	for row: Array in ACTIONS:
		if InputMap.has_action(row[0]):
			InputMap.erase_action(row[0])


## A fake ability with `id`, `name`, test action `action` and bar place `order`. `_cost` is ignored (M14 §4C, G3:
## no ability costs Blood any more; the parameter stays so older callers keep their argument order).
static func ability(id: StringName, display_name: String, action: StringName, _cost: int, order: int,
		summary: String = "") -> FakeAbility:
	var fake := FakeAbility.new()
	fake.name = String(id)
	fake.hud_order = order
	fake.status.id = id
	fake.status.display_name = display_name
	fake.status.action = action
	fake.status.summary = summary
	return fake


## The six abilities of plan §4A as fakes, in bar order.
static func six() -> Array[FakeAbility]:
	var made: Array[FakeAbility] = [
		ability(&"feed", "Feed", &"test_ab_feed", 0, 1, "Drink from a foe taken from behind or reeling."),
		ability(&"blood_veil", "Blood Veil", &"test_ab_veil", 15, 2, "Dissolve into mist and reform a short way off."),
		ability(&"blood_bolt", "Blood Bolt", &"test_ab_bolt", 20, 3, "Hurl a bolt of Blood; it breaks a wind-up."),
		ability(&"predatory_grasp", "Predatory Grasp", &"test_ab_grasp", 15, 4, "Tendrils pull a light enemy close."),
		ability(&"blood_frenzy", "Blood Frenzy", &"test_ab_frenzy", 30, 5, "Faster, stronger blows for a few seconds."),
		ability(&"enhanced_senses", "Enhanced Senses", &"test_ab_senses", 1, 6, "See what others miss."),
	]
	return made


## Adrian's three abilities since M14 §4C (G2), as fakes, in bar order: Veil (Shift), Senses (Q), Feeding (F).
static func three() -> Array[FakeAbility]:
	return [
		ability(&"blood_veil", "Blood Veil", &"test_ab_veil", 0, 1, "Dissolve into mist and reform a short way off."),
		ability(&"enhanced_senses", "Enhanced Senses", &"test_ab_senses", 0, 2, "See what others miss."),
		ability(&"feed", "Feed", &"test_ab_feed", 0, 3, "Drink from a foe taken from behind or reeling."),
	]
