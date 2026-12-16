extends GdUnitTestSuite
## The `roster` save section (M10 plan E10; RosterSection): its exact shape, a JSON round trip of every kind
## of entry, the strict refusals (each reported, nothing changed), the fixed points a tampered save can't
## break (turned without consent, a human betraying, consent for someone who can't be turned), and the
## section through the real SaveManager: saved, loaded back while the screen is black, and a bad section
## refusing the whole load. Fixture recruits (roster_fixtures.gd); saves only under user://test_saves/.

const Fixtures := preload("res://tests/m10/fixtures/roster_fixtures.gd")
const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const RosterScript := preload("res://systems/roster/roster_manager.gd")
const HUMAN := "recruit_test_human"
const ALLY := "recruit_test_ally"
const DEFECTOR := "recruit_test_defector"

var _fixtures: Fixtures


func before_test() -> void:
	_fixtures = Fixtures.new()
	_fixtures.install()


func after_test() -> void:
	_fixtures.restore()


func _roster() -> RosterScript:
	var people := auto_free(Fixtures.roster(null, null)) as RosterScript
	add_child(people)
	return people


static func _entry(state: String, loyalty: Variant = 50, consent: Variant = false, failed: Variant = false,
		nights: Variant = 0, reason: Variant = "", warned: Variant = false) -> Dictionary:
	return {"state": state, "loyalty": loyalty, "consent": consent, "turning_failed": failed, "nights_left": nights,
			"lost_reason": reason, "warned": warned}


## One of each: transitioning (with consent), a failed turning, a betrayed defector, a human who left, met.
static func _every_kind() -> Dictionary:
	return {
		HUMAN: _entry("transitioning", 64, true, false, 2),
		ALLY: _entry("lost", 3, false, false, 0, "left"),
		DEFECTOR: _entry("lost", 0, false, false, 0, "betrayed"),
		"recruit_test_quiet": _entry("met", 10),
		"recruit_test_false_human": _entry("recruited", 100, false, true),
	}


func _round_trip(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data)) as Dictionary


func test_a_new_game_saves_an_empty_section_and_every_kind_of_entry_round_trips() -> void:
	var people := _roster()
	assert_dict(people.to_save_data()).is_empty()
	assert_str(people.validate_save_data({})).is_empty()
	var data := _every_kind()
	assert_str(people.validate_save_data(_round_trip(data))).is_empty()

	people.load_save_data(_round_trip(data))

	assert_dict(people.to_save_data()).is_equal(data)
	assert_array(people.to_save_data().keys()).is_equal(["recruit_test_ally", "recruit_test_defector",
			"recruit_test_false_human", "recruit_test_human", "recruit_test_quiet"])  # Sorted.
	assert_str(String(people.get_state(Fixtures.HUMAN))).is_equal("transitioning")
	assert_int(people.nights_left(Fixtures.HUMAN)).is_equal(2)
	assert_bool(people.has_consent(Fixtures.HUMAN)).is_true()
	assert_int(people.get_loyalty(Fixtures.HUMAN)).is_equal(64)
	assert_str(String(people.lost_reason(Fixtures.DEFECTOR))).is_equal("betrayed")
	assert_bool(people.turning_failed(Fixtures.FALSE_HUMAN)).is_true()
	var again := _roster()
	again.load_save_data(_round_trip(people.to_save_data()))
	assert_dict(again.to_save_data()).is_equal(data)
	# Loading resets first: what isn't in the section is forgotten, and an empty section empties it.
	again.load_save_data({})
	assert_dict(again.to_save_data()).is_empty()


func test_loading_sends_changed_once_or_not_at_all() -> void:
	var people := _roster()
	var changes: Array[int] = [0]
	people.changed.connect(func() -> void: changes[0] += 1)
	people.load_save_data(_round_trip(_every_kind()))
	assert_int(changes[0]).is_equal(1)
	people.load_save_data(_round_trip(_every_kind()))
	assert_int(changes[0]).is_equal(1)


func test_invalid_sections_are_refused_and_change_nothing() -> void:
	# [what, section, the reason's start]
	var table: Array[Array] = [
		["an unknown recruit", {"recruit_test_gone": _entry("met")}, "'recruit_test_gone' is not in the recruit registry"],
		["an empty id", {"": _entry("met")}, "'' is not in the recruit registry"],
		["an entry that isn't a dictionary", {HUMAN: "met"}, "'recruit_test_human' is not a dictionary"],
		["an unknown key", {HUMAN: _with(_entry("met"), "dead", false)}, "'recruit_test_human': unknown key 'dead'"],
		["a missing key", {HUMAN: _without(_entry("met"), "consent")}, "'recruit_test_human': no 'consent'"],
		["a made-up state", {HUMAN: _entry("dead")}, "'recruit_test_human': state is not one of"],
		["unknown, which is left out", {HUMAN: _entry("unknown")}, "'recruit_test_human': state is not one of"],
		["a state that isn't text", {HUMAN: _with(_entry("met"), "state", 1)}, "'recruit_test_human': state is not"],
		["loyalty above 100", {HUMAN: _entry("met", 101)}, "'recruit_test_human': loyalty is not a whole number"],
		["loyalty below 0", {HUMAN: _entry("met", -1)}, "'recruit_test_human': loyalty is not a whole number"],
		["fractional loyalty", {HUMAN: _entry("met", 50.5)}, "'recruit_test_human': loyalty is not a whole number"],
		["loyalty as text", {HUMAN: _entry("met", "50")}, "'recruit_test_human': loyalty is not a whole number"],
		["consent as text", {HUMAN: _entry("recruited", 50, "true")}, "'recruit_test_human': consent is not true or false"],
		["failed as a number", {HUMAN: _entry("recruited", 50, false, 1)},
				"'recruit_test_human': turning_failed is not true or false"],
		["nights above the transition", {HUMAN: _entry("transitioning", 50, true, false, 4)},
				"'recruit_test_human': nights_left is not a whole number from 0 to 3"],
		["negative nights", {HUMAN: _entry("recruited", 50, false, false, -1)}, "'recruit_test_human': nights_left is not"],
		["nights while recruited", {HUMAN: _entry("recruited", 50, false, false, 2)},
				"'recruit_test_human': nights_left must be above 0 exactly while transitioning"],
		["transitioning with no nights", {HUMAN: _entry("transitioning", 50, true, false, 0)},
				"'recruit_test_human': nights_left must be above 0 exactly while transitioning"],
		["a reason that isn't text", {HUMAN: _entry("lost", 50, false, false, 0, 3)}, "'recruit_test_human': lost_reason is not a string"],
		["lost without a reason", {HUMAN: _entry("lost")}, "'recruit_test_human': a lost recruit's lost_reason is not one of"],
		["lost and dead", {HUMAN: _entry("lost", 50, false, false, 0, "dead")}, "'recruit_test_human': a lost recruit's lost_reason"],
		["a reason while recruited", {HUMAN: _entry("recruited", 50, false, false, 0, "left")},
				"'recruit_test_human': lost_reason is set, but the recruit is not lost"],
		["a human who betrayed", {HUMAN: _entry("lost", 50, false, false, 0, "betrayed")},
				"'recruit_test_human': only a defector can betray"],
		["consent for an ally who can't be turned", {ALLY: _entry("recruited", 50, true)},
				"'recruit_test_ally': consent is recorded for someone who can't be turned"],
		["consent for a defector", {DEFECTOR: _entry("recruited", 50, true)},
				"'recruit_test_defector': consent is recorded for someone who can't be turned"],
		["consent from a candidate", {HUMAN: _entry("candidate", 50, true)},
				"'recruit_test_human': consent is recorded before they joined"],
		["a defector's failed turning", {DEFECTOR: _entry("recruited", 50, false, true)},
				"'recruit_test_defector': a failed turning is recorded for someone who isn't human"],
		["turned without consent", {HUMAN: _entry("transitioning", 50, false, false, 3)},
				"'recruit_test_human': transitioning without informed consent"],
		["active without consent", {HUMAN: _entry("active")}, "'recruit_test_human': active without informed consent"],
		["active after a failed turning", {HUMAN: _entry("active", 50, true, true)}, "'recruit_test_human': active without"],
		["an active defector", {DEFECTOR: _entry("active")}, "'recruit_test_defector': active without"],
		["warned as text", {DEFECTOR: _entry("recruited", 10, false, false, 0, "", "yes")},
				"'recruit_test_defector': warned is not true or false"],
		["a warned human", {HUMAN: _entry("recruited", 10, false, false, 0, "", true)},
				"'recruit_test_human': warned is set for someone who isn't a wavering defector"],
		["a warned steady defector", {DEFECTOR: _entry("recruited", 34, false, false, 0, "", true)},
				"'recruit_test_defector': warned is set for someone who isn't a wavering defector"],
		["a warned lost defector", {DEFECTOR: _entry("lost", 10, false, false, 0, "betrayed", true)},
				"'recruit_test_defector': warned is set for someone who isn't a wavering defector"],
		["a warned candidate", {DEFECTOR: _entry("candidate", 10, false, false, 0, "", true)},
				"'recruit_test_defector': warned is set"],
	]
	var people := _roster()
	people.load_save_data(_round_trip(_every_kind()))
	var before := people.to_save_data()
	for row: Array in table:
		var data := _round_trip(row[1])
		var problem := people.validate_save_data(data)
		assert_str(problem).override_failure_message("%s: '%s'" % [row[0], problem]).starts_with(row[2])
		await assert_error(func() -> void: people.load_save_data(data)) \
				.is_push_error("Roster.load_save_data(): %s; nothing changed." % problem)
		assert_dict(people.to_save_data()).override_failure_message("%s changed the state" % row[0]).is_equal(before)


func test_edge_values_are_accepted() -> void:
	var people := _roster()
	for data: Dictionary in [{HUMAN: _entry("met", 0)}, {HUMAN: _entry("met", 100.0)},
			{HUMAN: _entry("transitioning", 50, true, false, 3.0)}, {HUMAN: _entry("transitioning", 50, true, false, 1)},
			{HUMAN: _entry("lost", 50, true, true, 0, "left")}, {HUMAN: _entry("refused")},
			{HUMAN: _entry("recruited", 50, true, true)}, {DEFECTOR: _entry("recruited", 33, false, false, 0, "", true)}]:
		assert_str(people.validate_save_data(data)).override_failure_message(JSON.stringify(data)).is_empty()


func test_the_section_survives_a_real_save_and_load_and_a_bad_one_refuses_the_whole_load() -> void:
	var saved_registry := Roster.recruit_registry
	Roster.recruit_registry = Fixtures.recruits()
	var harness := Harness.new("m10_roster")
	add_child(harness)
	Roster.load_save_data(_round_trip(_every_kind()))
	GameState.set_flag(&"flag_test_saved")
	assert_int(SaveManager.save_checkpoint(1, Harness.ROOM_A, &"start")).is_equal(OK)
	var written := harness.read_json(harness.slot_path(1))
	assert_float(float(written["save_version"])).is_equal(7.0)  # 5 in M10; 6 since M11; 7 since M14.
	assert_dict(written["roster"]).is_equal(_round_trip(_every_kind()))
	assert_array(written.keys()).contains(["roster", "night_cycle"])

	GameState.reset()
	assert_dict(Roster.to_save_data()).is_empty()
	assert_int(await harness.load_and_wait(1)).is_equal(OK)
	assert_dict(Roster.to_save_data()).is_equal(_every_kind())
	assert_bool(GameState.has_flag(&"flag_test_saved")).is_true()

	# A tampered roster (a human turned without consent): the whole load is refused, nothing changes.
	written["roster"][HUMAN]["consent"] = false
	harness.write_text(harness.slot_path(2), JSON.stringify(written))
	GameState.reset()
	GameState.set_flag(&"flag_test_current")
	assert_int(SaveManager.load_slot(2)).is_equal(ERR_INVALID_DATA)
	assert_bool(GameState.has_flag(&"flag_test_current")).is_true()
	assert_dict(Roster.to_save_data()).is_empty()
	# No roster section at all in a current (version-6) file: damaged.
	written.erase("roster")
	harness.write_text(harness.slot_path(3), JSON.stringify(written))
	assert_int(SaveManager.load_slot(3)).is_equal(ERR_FILE_CORRUPT)
	harness.close()
	harness.free()
	Roster.recruit_registry = saved_registry


static func _with(data: Dictionary, key: String, value: Variant) -> Dictionary:
	var copy := data.duplicate()
	copy[key] = value
	return copy


static func _without(data: Dictionary, key: String) -> Dictionary:
	var copy := data.duplicate()
	copy.erase(key)
	return copy
