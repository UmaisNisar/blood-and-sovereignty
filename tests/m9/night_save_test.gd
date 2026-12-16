extends GdUnitTestSuite
## The `night_cycle` save section (M9 plan D13): its exact shape, a JSON round trip mid-night that restores a
## running clock, the 3 → 4 migration's literal, and the strict refusals (NightCycleSection), which change
## nothing. A fresh NightCycle instance with fixture operations; no file is written.

const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const FakeRouter := preload("res://tests/m9/fixtures/night_fake_router.gd")
const FakeHeadquarters := preload("res://tests/m9/fixtures/night_fake_headquarters.gd")
const Fixtures := preload("res://tests/m9/fixtures/night_fixtures.gd")
## A full night (M13 retuned it to 960; the migrations keep their historical 480 for older saves).
const FULL := NightCycleScript.NIGHT_SECONDS

var _fixtures: Fixtures
var _router: FakeRouter


func before_test() -> void:
	_fixtures = Fixtures.new()
	_fixtures.install()
	_router = auto_free(FakeRouter.new()) as FakeRouter
	add_child(_router)


func after_test() -> void:
	_fixtures.restore()


func _cycle() -> NightCycleScript:
	var cycle := auto_free(NightCycleScript.new()) as NightCycleScript
	cycle.router = _router
	cycle.headquarters = auto_free(FakeHeadquarters.new()) as FakeHeadquarters
	cycle.operation_registry = Fixtures.operations()
	cycle.autosave_call = func(_l: StringName, _s: StringName) -> Error: return OK
	add_child(cycle)
	return cycle


## The migrations' literal for an older save (plan D13; the assignee since M10's 4 → 5), as JSON gives it back.
func _opening() -> Dictionary:
	return {"phase": "night", "clock": {"running": false, "seconds_left": 480.0},
			"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}}


func _round_trip(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data)) as Dictionary


## M13: a new game writes a full night of NIGHT_SECONDS; the migrations' older literal (480) still loads.
func test_a_new_game_writes_a_full_night_and_the_migrations_literal_still_loads() -> void:
	var data := _cycle().to_save_data()
	assert_dict(data).is_equal({"phase": "night", "clock": {"running": false, "seconds_left": FULL},
			"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}})
	var full := _opening()
	full["clock"]["seconds_left"] = float(FULL)
	assert_dict(_round_trip(data)).is_equal(full)
	assert_str(_cycle().validate_save_data(_opening())).is_empty()


func test_a_mid_night_save_round_trips_and_the_clock_keeps_running() -> void:
	var cycle := _cycle()
	_router.arrive(&"loc_demo_hq")
	cycle.end_night()  # Night 0 → dusk of night 1, nothing resolved.
	cycle.plan(Fixtures.REPEAT)
	_router.arrive(&"loc_demo_hq")
	cycle.end_night()  # Not night: refused.
	_router.arrive(&"loc_router_a")
	cycle.run_dawn(false)  # REPEAT resolved at night 1.
	cycle.plan(Fixtures.PLAY)
	cycle.plan(Fixtures.EASY)
	_router.arrive(&"loc_router_a")
	cycle._process(130.4)
	var data := cycle.to_save_data()
	assert_dict(data).is_equal({"phase": "night", "clock": {"running": true, "seconds_left": FULL - 130},
			"plan": {"operation": "op_test_play", "assignment": "op_test_easy", "assignee": ""},
			"records": {"op_test_repeat": {"result": "success", "night": 1}}})

	var loaded := _cycle()
	loaded.load_save_data(_round_trip(data))
	assert_dict(loaded.to_save_data()).is_equal(data)
	assert_str(String(loaded.get_phase())).is_equal("night")
	assert_bool(loaded.is_clock_running()).is_true()
	assert_str(String(loaded.planned_operation())).is_equal(String(Fixtures.PLAY))
	assert_dict(loaded.records()).is_equal({Fixtures.REPEAT: {"result": &"success", "night": 1}})
	loaded._process(1.0)
	assert_int(loaded.get_seconds_left()).is_equal(FULL - 131)


func test_records_are_written_in_id_order() -> void:
	var cycle := _cycle()
	var data := _opening()
	data["records"] = {"op_test_mid": {"result": "partial", "night": 3.0},
			"op_test_easy": {"result": "failure", "night": 2.0}}
	cycle.load_save_data(data)
	assert_array((cycle.to_save_data()["records"] as Dictionary).keys()).is_equal(["op_test_easy", "op_test_mid"])


func test_loading_a_dusk_save_sends_the_changes_once() -> void:
	var cycle := _cycle()
	var phases: Array[StringName] = []
	var plans: Array[int] = [0]
	cycle.phase_changed.connect(func(phase: StringName) -> void: phases.append(phase))
	cycle.plan_changed.connect(func() -> void: plans[0] += 1)
	var data := _opening()
	data["phase"] = "dusk"
	data["plan"] = {"operation": "op_test_play", "assignment": "", "assignee": ""}
	cycle.load_save_data(data)
	assert_array(phases).is_equal([&"dusk"])
	assert_int(plans[0]).is_equal(1)
	assert_int(cycle.plan(Fixtures.EASY)).is_equal(OK)


func test_invalid_sections_are_refused_and_change_nothing() -> void:
	# [what, change to the opening section, the reason]
	var table: Array[Array] = [
		["an unknown key", func(d: Dictionary) -> void: d["extra"] = 1, "the section has an unknown key 'extra'"],
		["no phase", func(d: Dictionary) -> void: d.erase("phase"), "the section has no 'phase'"],
		["dawn", func(d: Dictionary) -> void: d["phase"] = "dawn", "phase is not one of"],
		["a made-up phase", func(d: Dictionary) -> void: d["phase"] = "noon", "phase is not one of"],
		["a phase that isn't text", func(d: Dictionary) -> void: d["phase"] = 1, "phase is not one of"],
		["a clock that isn't a dictionary", func(d: Dictionary) -> void: d["clock"] = 480, "clock is not a dictionary"],
		["a clock key unknown", func(d: Dictionary) -> void: d["clock"]["paused"] = false, "clock has an unknown key 'paused'"],
		["no seconds", func(d: Dictionary) -> void: d["clock"].erase("seconds_left"), "clock has no 'seconds_left'"],
		["running not a bool", func(d: Dictionary) -> void: d["clock"]["running"] = 1, "clock.running is not true or false"],
		["seconds beyond any night", func(d: Dictionary) -> void:
				d["clock"]["seconds_left"] = NightCycleSection.MAX_SECONDS_LEFT + 1, "clock.seconds_left is not"],
		["seconds below 0", func(d: Dictionary) -> void: d["clock"]["seconds_left"] = -1, "clock.seconds_left is not"],
		["fractional seconds", func(d: Dictionary) -> void: d["clock"]["seconds_left"] = 12.5, "clock.seconds_left is not"],
		["seconds as text", func(d: Dictionary) -> void: d["clock"]["seconds_left"] = "480", "clock.seconds_left is not"],
		["a running clock at dusk", _running_at_dusk, "the clock runs at dusk"],
		["no plan", func(d: Dictionary) -> void: d.erase("plan"), "the section has no 'plan'"],
		["a plan key unknown", func(d: Dictionary) -> void: d["plan"]["recruit"] = "", "plan has an unknown key 'recruit'"],
		["an unknown planned operation", func(d: Dictionary) -> void: d["plan"]["operation"] = "op_test_gone",
				"plan.operation 'op_test_gone' is not in the operation registry"],
		["an assignment planned as the operation", func(d: Dictionary) -> void: d["plan"]["operation"] = "op_test_easy",
				"plan.operation 'op_test_easy' is an assignment"],
		["an operation planned as the assignment", func(d: Dictionary) -> void: d["plan"]["assignment"] = "op_test_play",
				"plan.assignment 'op_test_play' is a playable operation"],
		["a planned id that isn't text", func(d: Dictionary) -> void: d["plan"]["assignment"] = 3, "plan.assignment is not a string"],
		["records not a dictionary", func(d: Dictionary) -> void: d["records"] = [], "records is not a dictionary"],
		["an unknown record", func(d: Dictionary) -> void: d["records"]["op_test_gone"] = {"result": "success", "night": 1},
				"records: 'op_test_gone' is not in the operation registry"],
		["a record that isn't a dictionary", func(d: Dictionary) -> void: d["records"]["op_test_easy"] = "success",
				"records['op_test_easy'] is not a dictionary"],
		["a bad result", func(d: Dictionary) -> void: d["records"]["op_test_easy"] = {"result": "won", "night": 1},
				"records['op_test_easy'].result is not one of"],
		["a bad night", func(d: Dictionary) -> void: d["records"]["op_test_easy"] = {"result": "success", "night": -1},
				"records['op_test_easy'].night is not a whole number"],
		["a fractional night", func(d: Dictionary) -> void: d["records"]["op_test_easy"] = {"result": "success", "night": 1.5},
				"records['op_test_easy'].night is not a whole number"],
		["a record key unknown", _record_with_an_extra_key, "records['op_test_easy'] has an unknown key 'by'"],
		["a record with no night", func(d: Dictionary) -> void: d["records"]["op_test_easy"] = {"result": "success"},
				"records['op_test_easy'] has no 'night'"],
	]
	var cycle := _cycle()
	var good := _opening()
	good["phase"] = "dusk"
	good["plan"] = {"operation": "op_test_play", "assignment": "op_test_easy", "assignee": ""}
	cycle.load_save_data(good)
	var before := cycle.to_save_data()
	for row: Array in table:
		var data := _opening()
		(row[1] as Callable).call(data)
		var problem := cycle.validate_save_data(data)
		assert_str(problem).override_failure_message("%s: '%s'" % [row[0], problem]).starts_with(row[2])
		await assert_error(func() -> void: cycle.load_save_data(data)) \
				.is_push_error("NightCycle.load_save_data(): %s; nothing changed." % problem)
		assert_dict(cycle.to_save_data()).override_failure_message("%s changed the state" % row[0]).is_equal(before)


func _running_at_dusk(data: Dictionary) -> void:
	data["phase"] = "dusk"
	data["clock"]["running"] = true


func _record_with_an_extra_key(data: Dictionary) -> void:
	data["records"]["op_test_easy"] = {"result": "success", "night": 1, "by": "x"}


## M13 review: a save from a longer night (more seconds left than NIGHT_SECONDS) loads, clamped to a full night,
## at dusk and mid-night alike, so shortening the night never makes saves unloadable.
func test_more_seconds_left_than_the_night_load_clamped_to_a_full_night() -> void:
	for phase: String in ["dusk", "night"]:
		var data := _opening()
		data["phase"] = phase
		data["clock"] = {"running": phase == "night", "seconds_left": float(FULL + 300)}
		var loaded := _cycle()
		assert_str(loaded.validate_save_data(data)).override_failure_message(phase).is_empty()
		loaded.load_save_data(data)
		assert_str(String(loaded.get_phase())).is_equal(phase)
		assert_int(loaded.get_seconds_left()).override_failure_message(phase).is_equal(FULL)
		assert_int(int(loaded.to_save_data()["clock"]["seconds_left"])).is_equal(FULL)


func test_edge_values_are_accepted() -> void:
	var cycle := _cycle()
	for seconds: float in [0.0, 480.0, float(FULL)]:
		var data := _opening()
		data["clock"] = {"running": true, "seconds_left": seconds}
		assert_str(cycle.validate_save_data(data)).is_empty()
	var dusk := _opening()
	dusk["phase"] = "dusk"
	dusk["records"] = {"op_test_hard": {"result": "partial", "night": float(GameState.MAX_NIGHT)}}
	assert_str(cycle.validate_save_data(dusk)).is_empty()
