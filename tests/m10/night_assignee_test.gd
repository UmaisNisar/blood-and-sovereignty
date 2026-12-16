extends GdUnitTestSuite
## Tonight's assignee (M10 plan E8, E9): NightCycle.plan_assignee at dusk (your contacts, or an assignable
## recruit; never a transitioning one), the board's expectation and dawn's result from the recruit's rating
## and loyalty band (OperationResolver unchanged), the fallback to the contacts at dawn when the recruit
## can't go (the report says so), the Roster's dawn lines in the report (after the outcomes, before the
## autosave), and the plan's `assignee` in the night_cycle section. A fresh NightCycle with the M9 stand-ins
## and fixture operations (EASY, MID, HARD: difficulty 2, 3, 4), and a fresh Roster with fixture recruits.

const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const RosterScript := preload("res://systems/roster/roster_manager.gd")
const FakeRouter := preload("res://tests/m9/fixtures/night_fake_router.gd")
const FakeHeadquarters := preload("res://tests/m9/fixtures/night_fake_headquarters.gd")
const FakeNight := preload("res://tests/m10/fixtures/roster_fake_night.gd")
const Operations := preload("res://tests/m9/fixtures/night_fixtures.gd")
const Recruits := preload("res://tests/m10/fixtures/roster_fixtures.gd")
const HQ := &"loc_demo_hq"
const OUTSIDE := &"loc_router_a"

var _operations: Operations
var _router: FakeRouter
var _cycle: NightCycleScript
var _roster: RosterScript
var _plans: int = 0
## For each autosave: the HUMAN's nights left then (the roster's dawn must already have run).
var _nights_at_save: Array[int] = []


func before_test() -> void:
	_operations = Operations.new()
	_operations.install()
	GameState.consequence_registry.consequences.append_array(Recruits.consequences().consequences)
	_router = auto_free(FakeRouter.new()) as FakeRouter
	add_child(_router)
	_roster = auto_free(Recruits.roster(auto_free(FakeHeadquarters.new()) as FakeHeadquarters,
			auto_free(FakeNight.new()) as FakeNight)) as RosterScript
	add_child(_roster)
	_cycle = auto_free(NightCycleScript.new()) as NightCycleScript
	_cycle.router = _router
	_cycle.headquarters = auto_free(FakeHeadquarters.new()) as FakeHeadquarters
	_cycle.roster = _roster
	_cycle.operation_registry = Operations.operations()
	_cycle.autosave_call = func(_l: StringName, _s: StringName) -> Error:
		_nights_at_save.append(_roster.nights_left(Recruits.HUMAN))
		return OK
	add_child(_cycle)
	_plans = 0
	_nights_at_save.clear()
	_cycle.plan_changed.connect(func() -> void: _plans += 1)


func after_test() -> void:
	_operations.restore()


## Dusk of night 1 at the HQ.
func _at_dusk() -> void:
	_router.arrive(HQ)
	assert_bool(_cycle.end_night()).is_true()


## Puts recruits in states through a loaded section (a turned recruit needs consent).
func _load_roster(states: Dictionary) -> void:
	var data: Dictionary = {}
	for id: StringName in states:
		var state: StringName = states[id]
		data[String(id)] = {"state": String(state), "loyalty": 50, "consent": state in [&"transitioning", &"active"],
				"turning_failed": false, "nights_left": 3 if state == &"transitioning" else 0,
				"lost_reason": "left" if state == &"lost" else "", "warned": false}
	_roster.load_save_data(data)


func _dawn() -> DawnReport:
	_router.arrive(OUTSIDE)  # Leaving the HQ at dusk begins the night.
	return _cycle.run_dawn(false)


func test_an_assignee_is_planned_only_at_dusk_and_only_if_assignable() -> void:
	_load_roster({Recruits.HUMAN: &"recruited", Recruits.ALLY: &"candidate"})
	assert_int(_cycle.plan_assignee(Recruits.HUMAN)).is_equal(ERR_UNAVAILABLE)  # The opening night.
	_at_dusk()
	_plans = 0
	assert_int(_cycle.plan_assignee(&"recruit_test_nobody")).is_equal(ERR_DOES_NOT_EXIST)
	assert_int(_cycle.plan_assignee(Recruits.ALLY)).is_equal(ERR_UNAVAILABLE)  # A candidate.
	assert_int(_cycle.plan_assignee(Recruits.QUIET)).is_equal(ERR_UNAVAILABLE)  # Unknown.
	assert_int(_plans).is_equal(0)
	assert_int(_cycle.plan_assignee(Recruits.HUMAN)).is_equal(OK)
	assert_str(String(_cycle.planned_assignee())).is_equal(String(Recruits.HUMAN))
	assert_int(_plans).is_equal(1)
	assert_int(_cycle.plan_assignee(Recruits.HUMAN)).is_equal(OK)
	assert_int(_plans).is_equal(1)  # Unchanged: nothing sent.
	assert_int(_cycle.plan_assignee(&"")).is_equal(OK)  # Your contacts.
	assert_str(String(_cycle.planned_assignee())).is_empty()
	assert_int(_cycle.plan_assignee(Recruits.HUMAN)).is_equal(OK)
	# Planning or clearing the operations keeps the assignee; dawn clears it.
	assert_int(_cycle.plan(Operations.MID)).is_equal(OK)
	_cycle.clear_plan(false)
	assert_str(String(_cycle.planned_assignee())).is_equal(String(Recruits.HUMAN))
	_dawn()
	assert_str(String(_cycle.planned_assignee())).is_empty()
	# Transitioning: can't be planned.
	_load_roster({Recruits.HUMAN: &"transitioning"})
	assert_int(_cycle.plan_assignee(Recruits.HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_str(String(_cycle.planned_assignee())).is_empty()


func test_the_expectation_uses_the_assignee_s_rating_and_band() -> void:
	_load_roster({Recruits.HUMAN: &"recruited", Recruits.ALLY: &"recruited", Recruits.DEFECTOR: &"recruited"})
	_roster.debug_set_loyalty(Recruits.ALLY, 95)
	_roster.debug_set_loyalty(Recruits.DEFECTOR, 20)
	_at_dusk()
	# [assignee, EASY (2), MID (3), HARD (4)]: score = rating + band (wavering -1, steady 0, devoted +1).
	var table: Array[Array] = [
		[&"", "success", "partial", "failure"],  # Contacts: 2, steady.
		[Recruits.HUMAN, "success", "success", "partial"],  # 3, steady.
		[Recruits.ALLY, "success", "partial", "failure"],  # 1, devoted.
		[Recruits.DEFECTOR, "success", "success", "partial"],  # 4, wavering.
	]
	for row: Array in table:
		for index: int in 3:
			var operation: StringName = [Operations.EASY, Operations.MID, Operations.HARD][index]
			assert_str(String(_cycle.expectation_with(operation, row[0]))) \
					.append_failure_message("%s on %s" % [row[0], operation]).is_equal(row[index + 1])
	# A band change shows at once: the same recruit wavering scores one less.
	_roster.debug_set_loyalty(Recruits.HUMAN, 10)
	assert_str(String(_cycle.expectation_with(Operations.MID, Recruits.HUMAN))).is_equal("partial")
	_roster.debug_set_loyalty(Recruits.HUMAN, 90)
	assert_str(String(_cycle.expectation_with(Operations.HARD, Recruits.HUMAN))).is_equal("success")
	# expectation() reads the planned assignee.
	assert_str(String(_cycle.expectation(Operations.HARD))).is_equal("failure")
	_cycle.plan_assignee(Recruits.HUMAN)
	assert_str(String(_cycle.expectation(Operations.HARD))).is_equal("success")
	# Someone who can't go counts as the contacts, as at dawn.
	_load_roster({Recruits.HUMAN: &"transitioning"})
	assert_str(String(_cycle.expectation_with(Operations.HARD, Recruits.HUMAN))).is_equal("failure")


func test_dawn_resolves_the_assignment_with_the_recruit() -> void:
	_load_roster({Recruits.HUMAN: &"recruited"})
	_roster.debug_set_loyalty(Recruits.HUMAN, 90)
	_at_dusk()
	assert_int(_cycle.plan(Operations.HARD)).is_equal(OK)
	assert_int(_cycle.plan_assignee(Recruits.HUMAN)).is_equal(OK)
	var report := _dawn()
	assert_str(String(report.assignee)).is_equal(String(Recruits.HUMAN))
	assert_str(report.assignee_name).is_equal("Name of recruit_test_human")  # the report text's {who}
	assert_str(String(report.entries[0]["result"])).is_equal("success")
	assert_array(Array(report.roster_lines)).is_empty()
	assert_str(String(_cycle.records()[Operations.HARD]["result"])).is_equal("success")


func test_a_planned_recruit_who_can_no_longer_go_is_cleared_at_once() -> void:
	for state: StringName in [&"transitioning", &"lost"]:
		_load_roster({Recruits.HUMAN: &"recruited"})
		_router.arrive(HQ)
		if _cycle.get_phase() != NightPhase.DUSK:
			assert_bool(_cycle.end_night()).is_true()
		assert_int(_cycle.plan(Operations.MID)).is_equal(OK)
		assert_int(_cycle.plan_assignee(Recruits.HUMAN)).is_equal(OK)
		_roster.debug_set_loyalty(Recruits.HUMAN, 90)
		assert_str(String(_cycle.expectation(Operations.MID))).append_failure_message(String(state)).is_equal("success")
		_plans = 0
		_load_roster({Recruits.HUMAN: state})  # Turned at dusk, or lost since the plan was made.
		assert_str(String(_cycle.planned_assignee())).append_failure_message(String(state)).is_empty()
		assert_int(_plans).append_failure_message(String(state)).is_equal(1)
		assert_str(String(_cycle.expectation(Operations.MID))).append_failure_message(String(state)).is_equal("partial")

		var report := _dawn()

		assert_str(String(report.assignee)).append_failure_message(String(state)).is_empty()
		assert_str(String(report.entries[0]["result"])).append_failure_message(String(state)).is_equal("partial")
		for line: String in report.roster_lines:
			assert_str(line).append_failure_message(String(state)).not_contains("could not go")


## A save can still hold a planned recruit who can't go (the night_cycle section checks only the registry):
## dawn falls back to the contacts and the report says so.
func test_a_loaded_assignee_who_can_t_go_at_dawn_is_replaced_by_the_contacts_and_the_report_says_so() -> void:
	_load_roster({Recruits.HUMAN: &"lost"})
	_at_dusk()
	assert_int(_cycle.plan(Operations.MID)).is_equal(OK)
	var data := _cycle.to_save_data()
	data["plan"]["assignee"] = String(Recruits.HUMAN)
	_cycle.load_save_data(JSON.parse_string(JSON.stringify(data)) as Dictionary)
	assert_str(String(_cycle.planned_assignee())).is_equal(String(Recruits.HUMAN))

	var report := _dawn()

	assert_str(String(report.assignee)).is_empty()
	assert_str(report.assignee_name).is_equal(DawnReport.CONTACTS_NAME)  # the contacts went, not the recruit
	assert_str(String(report.entries[0]["result"])).is_equal("partial")
	assert_array(Array(report.roster_lines)).is_equal(
			["Name of recruit_test_human could not go; your contacts took the assignment instead."])
	# A recruit who can't go with no assignment planned: nothing to say.
	data = _cycle.to_save_data()
	data["plan"]["assignee"] = String(Recruits.HUMAN)
	_cycle.load_save_data(JSON.parse_string(JSON.stringify(data)) as Dictionary)
	assert_array(Array(_dawn().roster_lines)).is_empty()


func test_the_roster_s_dawn_runs_after_the_outcomes_and_before_the_autosave() -> void:
	_load_roster({Recruits.HUMAN: &"transitioning", Recruits.DEFECTOR: &"recruited"})
	_roster.debug_set_loyalty(Recruits.DEFECTOR, 10)  # Wavering: night 0's dawn is the warning (W3).
	GameState.set_flag(Recruits.FLAG_BETRAY_A)
	_at_dusk()  # Night 0's dawn: the first transition night.
	assert_array(_nights_at_save).is_equal([2])
	assert_int(_cycle.plan(Operations.EASY)).is_equal(OK)
	assert_int(_cycle.plan_assignee(Recruits.DEFECTOR)).is_equal(OK)
	GameState.set_flag(Recruits.FLAG_BETRAY_B)  # Now the defector's conditions all hold.

	var report := _dawn()

	# The assignment went with the defector (it resolved before the roster's dawn), then they betrayed.
	assert_str(String(report.assignee)).is_equal(String(Recruits.DEFECTOR))
	assert_str(String(report.entries[0]["result"])).is_equal("success")
	assert_array(Array(report.roster_lines)).is_equal(["Name of recruit_test_human is still in the transition.",
			"Name of recruit_test_defector has betrayed you."])
	assert_str(String(_roster.get_state(Recruits.DEFECTOR))).is_equal("lost")
	assert_array(_nights_at_save).is_equal([2, 1])


func test_the_plan_s_assignee_is_saved_loaded_and_checked() -> void:
	_load_roster({Recruits.HUMAN: &"recruited"})
	_at_dusk()
	_cycle.plan(Operations.EASY)
	_cycle.plan_assignee(Recruits.HUMAN)
	var data := _cycle.to_save_data()
	assert_dict(data["plan"]).is_equal({"operation": "", "assignment": "op_test_easy", "assignee": "recruit_test_human"})
	var round_trip := JSON.parse_string(JSON.stringify(data)) as Dictionary

	_cycle.reset()
	assert_str(_cycle.validate_save_data(round_trip)).is_empty()
	_cycle.load_save_data(round_trip)
	assert_str(String(_cycle.planned_assignee())).is_equal(String(Recruits.HUMAN))
	assert_dict(_cycle.to_save_data()).is_equal(data)

	# [what, change to the plan, the reason]
	var table: Array[Array] = [
		["no assignee", func(p: Dictionary) -> void: p.erase("assignee"), "plan has no 'assignee'"],
		["an assignee that isn't text", func(p: Dictionary) -> void: p["assignee"] = 3, "plan.assignee is not a string"],
		["an unknown recruit", func(p: Dictionary) -> void: p["assignee"] = "recruit_test_gone",
				"plan.assignee 'recruit_test_gone' is not in the recruit registry"],
	]
	for row: Array in table:
		var bad := round_trip.duplicate(true)
		(row[1] as Callable).call(bad["plan"])
		assert_str(_cycle.validate_save_data(bad)).append_failure_message(row[0]).is_equal(row[2])
	# A known recruit who can't go now is still a valid save: dawn falls back to the contacts.
	var lost := round_trip.duplicate(true)
	lost["plan"]["assignee"] = String(Recruits.DEFECTOR)
	assert_str(_cycle.validate_save_data(lost)).is_empty()
