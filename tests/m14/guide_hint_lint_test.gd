extends GdUnitTestSuite
## The hint lint (tests/m14/guide_hint_lint.gd) over the real hints, flags and locations, and over planted problems
## so the lint is shown to catch each one. Also: every ZONE hint is placed by some HintZone (agent W's placement).

const Lint := preload("res://tests/m14/guide_hint_lint.gd")


func test_the_real_hints_pass() -> void:
	var lint := _real_lint()
	assert_int(lint.hints.hints.size()).is_greater_equal(3)
	assert_array(Array(lint.check_all())).is_empty()


func test_every_zone_hint_is_placed_in_a_location() -> void:
	assert_array(Array(_real_lint().unplaced())).is_empty()


func test_the_lint_reports_every_planted_problem() -> void:
	var flags := IdRegistry.new()
	flags.ids = [&"flag_hint_ok"]
	var hints := HintRegistry.new()
	var bad_event := _hint(&"hint_ok", HintData.Trigger.EVENT, &"no_such_event", "Press {no_such_action}.")
	var bad_zone := _hint(&"hint_ok", HintData.Trigger.ZONE, &"guard_seen", "")
	var condition := ConditionData.new()
	condition.subject = &"flag_unregistered"
	bad_zone.conditions = [condition]
	hints.hints = [bad_event, bad_zone, _hint(&"tip_no_prefix", HintData.Trigger.EVENT, &"guard_seen", "Words.")]
	var lint := Lint.new(hints, flags)
	lint.zones = [[&"hint_missing", "Quay/HintZone"], [&"tip_no_prefix", "Hold/HintZone"]]
	var text := "\n".join(lint.check_all())
	for expected: String in [
		"hint 'hint_ok': listed more than once",
		"hint 'tip_no_prefix': the id must start with hint_",
		"hint 'hint_ok': no text",
		"hint 'hint_ok': {no_such_action} is not an input action",
		"hint 'hint_ok': unknown event 'no_such_event'",
		"hint 'hint_ok': a zone hint names no event",
		"hint 'tip_no_prefix': its seen flag 'flag_tip_no_prefix' is not registered",
		"hint 'hint_ok': condition on unregistered flag 'flag_unregistered'",
		"Quay/HintZone: HintZone names 'hint_missing', which is no zone hint",
		"Hold/HintZone: HintZone names 'tip_no_prefix', which is no zone hint",
	]:
		assert_str(text).contains(expected)
	assert_array(Array(lint.unplaced())).is_equal(["hint_ok"])  # a zone hint no HintZone names
	lint.zones.append([&"hint_ok", "Yard/HintZone"])
	assert_array(Array(lint.unplaced())).is_empty()


func _real_lint() -> Lint:
	var lint := Lint.new(load(HintRegistry.PATH) as HintRegistry, load(IdRegistry.FLAGS_PATH) as IdRegistry)
	var locations := load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	for id: StringName in locations.scenes:
		var root := (load(locations.scene_path(id)) as PackedScene).instantiate()
		for node: Node in root.find_children("*", "", true, false):
			if node is HintZone:
				lint.zones.append([(node as HintZone).hint_id, "%s/%s" % [id, root.get_path_to(node)]])
		root.free()
	return lint


static func _hint(id: StringName, trigger: HintData.Trigger, event: StringName, text: String) -> HintData:
	var hint := HintData.new()
	hint.id = id
	hint.trigger = trigger
	hint.event = event
	hint.text = text
	return hint
