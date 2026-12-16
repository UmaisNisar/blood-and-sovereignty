extends GdUnitTestSuite
## The GameState autoload (M5 plan D4–D6, TDD §6.2, §6.3, §8.4.2): `changed` is sent once per call that
## really changed something, consequences come only through the registry, and the save section survives
## a JSON round trip with its ints still ints.
##
## GameState is the real autoload, shared by the whole run: every test starts and ends with a reset and
## no injected registry.

const CHAR := &"char_test_a"
const FLAG := &"flag_test_a"
const OTHER_FLAG := &"flag_test_b"
const TAG := &"tag_test_a"
const SOURCE := &"dlg_test_source"

var _changed_count: int = 0


func before_test() -> void:
	_reset_game_state()
	GameState.changed.connect(_on_changed)
	_changed_count = 0


func after_test() -> void:
	if GameState.changed.is_connected(_on_changed):
		GameState.changed.disconnect(_on_changed)
	_reset_game_state()


func _reset_game_state() -> void:
	GameState.reset()
	GameState.consequence_registry = null


func _effect(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	effect.value = value
	return effect


## A registry with csq_test_many (three effects) and csq_test_flag (one).
func _registry() -> ConsequenceRegistry:
	var many := ConsequenceData.new()
	many.id = &"csq_test_many"
	many.story_effects = [
		_effect(StoryEffectData.Type.SET_FLAG, FLAG),
		_effect(StoryEffectData.Type.SET_ATTITUDE, CHAR, Attitude.FEARFUL),
		_effect(StoryEffectData.Type.RECORD_CHOICE, TAG),
	]
	var flag := ConsequenceData.new()
	flag.id = &"csq_test_flag"
	flag.story_effects = [_effect(StoryEffectData.Type.SET_FLAG, FLAG)]
	var registry := ConsequenceRegistry.new()
	registry.consequences = [many, flag]
	return registry


## One of everything GameState holds.
func _fill() -> void:
	GameState.set_night(4)
	GameState.set_flag(FLAG)
	GameState.set_flag(OTHER_FLAG)
	GameState.add_to_counter(&"notoriety", 35)
	GameState.add_to_counter(&"debt", -2)
	GameState.add_item(&"item_test_letter")
	GameState.set_attitude(CHAR, Attitude.FEARFUL)
	GameState.set_attitude(&"char_test_b", Attitude.TRUSTING)
	GameState.record_choice(TAG, SOURCE)
	GameState.set_night(9)
	GameState.record_choice(&"tag_test_b", &"insp_test")


func _on_changed() -> void:
	_changed_count += 1


func test_flags_send_changed_only_when_they_change() -> void:
	GameState.set_flag(FLAG)
	GameState.set_flag(FLAG)
	assert_bool(GameState.has_flag(FLAG)).is_true()
	assert_int(_changed_count).is_equal(1)

	GameState.clear_flag(FLAG)
	GameState.clear_flag(FLAG)
	assert_bool(GameState.has_flag(FLAG)).is_false()
	assert_int(_changed_count).is_equal(2)


func test_counters() -> void:
	GameState.add_to_counter(&"notoriety", 3)
	GameState.add_to_counter(&"notoriety", 0)
	assert_int(GameState.get_counter(&"notoriety")).is_equal(3)
	assert_int(GameState.get_counter(&"unknown")).is_equal(0)
	assert_int(_changed_count).is_equal(1)

	GameState.add_to_counter(&"notoriety", -3)
	assert_int(GameState.get_counter(&"notoriety")).is_equal(0)
	assert_int(_changed_count).is_equal(2)


func test_items() -> void:
	GameState.add_item(&"item_test_letter")
	GameState.add_item(&"item_test_letter")
	assert_bool(GameState.has_item(&"item_test_letter")).is_true()
	GameState.remove_item(&"item_test_letter")
	GameState.remove_item(&"item_test_letter")
	assert_bool(GameState.has_item(&"item_test_letter")).is_false()
	assert_int(_changed_count).is_equal(2)


func test_attitudes_default_to_neutral_and_send_changed_only_when_they_change() -> void:
	assert_str(String(GameState.get_attitude(CHAR))).is_equal("neutral")
	GameState.set_attitude(CHAR, Attitude.NEUTRAL)
	assert_int(_changed_count).is_equal(0)

	GameState.set_attitude(CHAR, Attitude.FEARFUL)
	GameState.set_attitude(CHAR, Attitude.FEARFUL)
	assert_str(String(GameState.get_attitude(CHAR))).is_equal("fearful")
	assert_int(_changed_count).is_equal(1)

	GameState.set_attitude(CHAR, Attitude.NEUTRAL)
	assert_str(String(GameState.get_attitude(CHAR))).is_equal("neutral")
	assert_int(_changed_count).is_equal(2)


func test_attitude_outside_the_list_fails_loudly_and_changes_nothing() -> void:
	GameState.set_attitude(CHAR, Attitude.SUSPICIOUS)
	await assert_error(func() -> void: GameState.set_attitude(CHAR, &"Fearful")) \
			.is_push_error("GameState.set_attitude(char_test_a): 'Fearful' is not an attitude; nothing changed.")
	assert_str(String(GameState.get_attitude(CHAR))).is_equal("suspicious")
	assert_int(_changed_count).is_equal(1)


func test_empty_id_fails_loudly_and_changes_nothing() -> void:
	await assert_error(func() -> void: GameState.set_flag(&"")) \
			.is_push_error("GameState.set_flag(): empty id; nothing changed.")
	assert_bool(GameState.has_flag(&"")).is_false()
	assert_int(_changed_count).is_equal(0)


func test_choices_record_tag_source_and_night_and_are_returned_as_a_copy() -> void:
	GameState.set_night(4)
	GameState.record_choice(TAG, SOURCE)
	GameState.record_choice(TAG, &"insp_test")
	assert_bool(GameState.has_choice(TAG)).is_true()
	assert_bool(GameState.has_choice(&"tag_test_other")).is_false()
	assert_int(_changed_count).is_equal(3)

	var choices := GameState.get_choices()
	assert_array(choices).is_equal([{"tag": TAG, "source": SOURCE, "night": 4},
			{"tag": TAG, "source": &"insp_test", "night": 4}])
	choices[0]["tag"] = &"tag_test_tampered"
	choices.clear()
	assert_str(String(GameState.get_choices()[0]["tag"])).is_equal("tag_test_a")


func test_night() -> void:
	GameState.set_night(2)
	GameState.set_night(2)
	assert_int(GameState.get_night()).is_equal(2)
	assert_int(_changed_count).is_equal(1)
	await assert_error(func() -> void: GameState.set_night(-1)) \
			.is_push_error("GameState.set_night(-1): the night must be 0 to 99999; nothing changed.")
	await assert_error(func() -> void: GameState.set_night(100000)) \
			.is_push_error("GameState.set_night(100000): the night must be 0 to 99999; nothing changed.")
	assert_int(GameState.get_night()).is_equal(2)
	GameState.set_night(99999)
	assert_int(GameState.get_night()).is_equal(99999)


func test_world_view_is_a_snapshot() -> void:
	GameState.set_flag(FLAG)
	GameState.set_attitude(CHAR, Attitude.COOPERATIVE)
	GameState.record_choice(TAG, SOURCE)
	var view := GameState.world_view()
	GameState.reset()

	assert_bool(view.has_flag(FLAG)).is_true()
	assert_str(String(view.attitude(CHAR))).is_equal("cooperative")
	assert_bool(view.has_choice(TAG)).is_true()
	assert_bool(GameState.world_view().has_flag(FLAG)).is_false()


func test_apply_consequence_applies_every_effect_and_sends_changed_once() -> void:
	GameState.consequence_registry = _registry()
	GameState.set_night(5)
	_changed_count = 0

	assert_bool(GameState.apply_consequence(&"csq_test_many", SOURCE)).is_true()

	assert_int(_changed_count).is_equal(1)
	assert_bool(GameState.has_flag(FLAG)).is_true()
	assert_str(String(GameState.get_attitude(CHAR))).is_equal("fearful")
	assert_array(GameState.get_choices()).is_equal([{"tag": TAG, "source": SOURCE, "night": 5}])


func test_apply_consequence_that_changes_nothing_sends_nothing() -> void:
	GameState.consequence_registry = _registry()
	GameState.set_flag(FLAG)
	_changed_count = 0

	assert_bool(GameState.apply_consequence(&"csq_test_flag", SOURCE)).is_true()

	assert_int(_changed_count).is_equal(0)


func test_unknown_consequence_fails_loudly_and_changes_nothing() -> void:
	GameState.consequence_registry = _registry()
	var result: Array[bool] = []
	await assert_error(func() -> void: result.append(GameState.apply_consequence(&"csq_test_missing", SOURCE))) \
			.is_push_error("GameState.apply_consequence(): unknown consequence 'csq_test_missing' (from "
			+ "'dlg_test_source'); nothing changed.")
	assert_bool(result[0]).is_false()
	assert_int(_changed_count).is_equal(0)
	assert_bool(GameState.has_flag(FLAG)).is_false()


func test_reset_clears_everything_once_and_keeps_the_registry() -> void:
	var registry := _registry()
	GameState.consequence_registry = registry
	_fill()
	_changed_count = 0

	GameState.reset()
	GameState.reset()

	assert_int(_changed_count).is_equal(1)
	assert_dict(GameState.to_save_data()).is_equal({"flags": [], "counters": {}, "items": [], "attitudes": {},
			"choices": [], "night": 0})
	assert_object(GameState.consequence_registry).is_same(registry)


func test_save_section_uses_plain_strings() -> void:
	_fill()
	var data := GameState.to_save_data()
	assert_dict(data).is_equal({
		"flags": ["flag_test_a", "flag_test_b"],
		"counters": {"notoriety": 35, "debt": -2},
		"items": ["item_test_letter"],
		"attitudes": {"char_test_a": "fearful", "char_test_b": "trusting"},
		"choices": [{"tag": "tag_test_a", "source": "dlg_test_source", "night": 4},
				{"tag": "tag_test_b", "source": "insp_test", "night": 9}],
		"night": 9,
	})
	assert_int(typeof((data["flags"] as Array)[0])).is_equal(TYPE_STRING)
	assert_int(typeof((data["attitudes"] as Dictionary)["char_test_a"])).is_equal(TYPE_STRING)
	assert_int(typeof(((data["choices"] as Array)[0] as Dictionary)["source"])).is_equal(TYPE_STRING)


func test_save_round_trip_through_json() -> void:
	_fill()
	var saved := GameState.to_save_data()
	var parsed: Variant = JSON.parse_string(JSON.stringify(saved))
	GameState.reset()
	_changed_count = 0

	GameState.load_save_data(parsed as Dictionary)

	assert_int(_changed_count).is_equal(1)
	assert_bool(GameState.has_flag(FLAG)).is_true()
	assert_bool(GameState.has_flag(OTHER_FLAG)).is_true()
	assert_bool(GameState.has_item(&"item_test_letter")).is_true()
	assert_str(String(GameState.get_attitude(CHAR))).is_equal("fearful")
	assert_str(String(GameState.get_attitude(&"char_test_b"))).is_equal("trusting")
	assert_array(GameState.get_choices()).is_equal([{"tag": TAG, "source": SOURCE, "night": 4},
			{"tag": &"tag_test_b", "source": &"insp_test", "night": 9}])
	# JSON hands every number back as a float; GameState must turn them back into ints.
	assert_int(typeof(GameState.get_counter(&"notoriety"))).is_equal(TYPE_INT)
	assert_int(GameState.get_counter(&"notoriety")).is_equal(35)
	assert_int(GameState.get_counter(&"debt")).is_equal(-2)
	assert_int(typeof(GameState.get_night())).is_equal(TYPE_INT)
	assert_int(GameState.get_night()).is_equal(9)
	var choice: Dictionary = GameState.get_choices()[1]
	assert_int(typeof(choice["night"])).is_equal(TYPE_INT)
	assert_int(typeof(choice["tag"])).is_equal(TYPE_STRING_NAME)
	# Writing it again gives the same section, ints and all.
	var resaved := GameState.to_save_data()
	assert_dict(resaved).is_equal(saved)
	assert_int(typeof((resaved["counters"] as Dictionary)["notoriety"])).is_equal(TYPE_INT)
	assert_int(typeof(resaved["night"])).is_equal(TYPE_INT)


func test_load_resets_first_and_tolerates_missing_keys() -> void:
	_fill()
	_changed_count = 0

	GameState.load_save_data({"flags": ["flag_test_c"]})

	assert_int(_changed_count).is_equal(1)
	assert_dict(GameState.to_save_data()).is_equal({"flags": ["flag_test_c"], "counters": {}, "items": [],
			"attitudes": {}, "choices": [], "night": 0})

	GameState.load_save_data({})
	assert_bool(GameState.has_flag(&"flag_test_c")).is_false()
	assert_int(_changed_count).is_equal(2)


func test_loading_the_same_state_sends_nothing() -> void:
	_fill()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save_data()))
	_changed_count = 0

	GameState.load_save_data(saved)

	assert_int(_changed_count).is_equal(0)


func test_load_skips_bad_entries_and_keeps_the_rest() -> void:
	var data := {"flags": ["flag_test_a", 3], "attitudes": {"char_test_a": "grateful", "char_test_b": "fearful"},
			"night": 2.0}
	await assert_error(func() -> void: GameState.load_save_data(data)) \
			.is_push_error("GameState.load_save_data(): 'grateful' is not an attitude (for 'char_test_a'); skipped.")
	assert_array(GameState.to_save_data()["flags"]).is_equal(["flag_test_a"])
	assert_str(String(GameState.get_attitude(&"char_test_a"))).is_equal("neutral")
	assert_str(String(GameState.get_attitude(&"char_test_b"))).is_equal("fearful")
	assert_int(GameState.get_night()).is_equal(2)


## Corrupt or tampered numbers (code review, M5): each case is one bad value next to a good flag. The bad
## value is reported and skipped; the flag still loads. Each case: [name, save section, expected error].
func test_load_skips_numbers_out_of_range() -> void:
	var prefix := "GameState.load_save_data(): "
	var int_range := "-9223372036854775808 to 9223372036854775807"
	var cases: Array = [
		["night 1e999 from JSON (inf)", JSON.parse_string('{"night": 1e999}'),
				prefix + "the night is not a whole number; skipped."],
		["night inf", {"night": INF}, prefix + "the night is not a whole number; skipped."],
		["night nan", {"night": NAN}, prefix + "the night is not a whole number; skipped."],
		["night 2.5", {"night": 2.5}, prefix + "the night is not a whole number; skipped."],
		["night 1000.001", {"night": 1000.001}, prefix + "the night is not a whole number; skipped."],
		["night -1", {"night": -1.0}, prefix + "the night (-1) is outside 0 to 99999; skipped."],
		["night 100000", {"night": 100000.0}, prefix + "the night (100000) is outside 0 to 99999; skipped."],
		["night 1e20", {"night": 1e20}, prefix + "the night (100000000000000000000.0) is outside 0 to 99999; skipped."],
		["counter 1e20", {"counters": {"c": 1e20}},
				prefix + "counter 'c' (100000000000000000000.0) is outside %s; skipped." % int_range],
		["counter 2^63", {"counters": {"c": 9223372036854775808.0}},
				prefix + "counter 'c' (9223372036854775800.0) is outside %s; skipped." % int_range],
		["counter -inf", {"counters": {"c": -INF}}, prefix + "counter 'c' is not a whole number; skipped."],
		["counter nan", {"counters": {"c": NAN}}, prefix + "counter 'c' is not a whole number; skipped."],
		["choice night -5", {"choices": [{"tag": "tag_test_a", "source": "s", "night": -5.0}]},
				prefix + "the night of choice 'tag_test_a' (-5) is outside 0 to 99999; skipped."],
		["choice night inf", {"choices": [{"tag": "tag_test_a", "source": "s", "night": INF}]},
				prefix + "the night of choice 'tag_test_a' is not a whole number; skipped."],
		["choice night 100000", {"choices": [{"tag": "tag_test_a", "source": "s", "night": 100000.0}]},
				prefix + "the night of choice 'tag_test_a' (100000) is outside 0 to 99999; skipped."],
	]
	for case: Array in cases:
		var data: Dictionary = case[1]
		data["flags"] = ["flag_test_kept"]
		await assert_error(func() -> void: GameState.load_save_data(data)) \
				.append_failure_message("case '%s'" % case[0]).is_push_error(case[2] as String)
		var loaded := GameState.to_save_data()
		assert_dict(loaded).override_failure_message("case '%s' loaded %s" % [case[0], loaded]) \
				.is_equal({"flags": ["flag_test_kept"], "counters": {}, "items": [], "attitudes": {},
				"choices": [], "night": 0})


## The edges of each range still load, exactly.
func test_load_accepts_numbers_at_the_edges() -> void:
	GameState.load_save_data({"night": 99999.0,
			"counters": {"low": -9223372036854775808.0, "high": 9223372036854775807},
			"choices": [{"tag": "tag_test_a", "source": "s", "night": 0.0},
					{"tag": "tag_test_b", "source": "s", "night": 99999.0}]})
	assert_int(GameState.get_night()).is_equal(99999)
	assert_int(GameState.get_counter(&"low")).is_equal(-9223372036854775807 - 1)
	assert_int(GameState.get_counter(&"high")).is_equal(9223372036854775807)
	assert_array(GameState.get_choices().map(func(entry: Dictionary) -> int: return entry["night"])) \
			.is_equal([0, 99999])
