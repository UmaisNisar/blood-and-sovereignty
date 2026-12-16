extends GdUnitTestSuite
## Dawn against the **real** Headquarters autoload (M9 plan D9, D12). Depends on agent C1's implementation of
## systems/headquarters/headquarters.gd: until it lands (the skeleton returns 0 for every change) these tests
## fail by design. Everything else about dawn is covered with a stand-in in night_cycle_test.gd. A fresh
## NightCycle instance with fixture operations, the real Headquarters and GameState, and an autosave double.

const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const FakeRouter := preload("res://tests/m9/fixtures/night_fake_router.gd")
const Fixtures := preload("res://tests/m9/fixtures/night_fixtures.gd")

var _fixtures: Fixtures
var _router: FakeRouter
var _cycle: NightCycleScript


func before_test() -> void:
	_fixtures = Fixtures.new()
	_fixtures.install()
	Headquarters.reset()
	_router = auto_free(FakeRouter.new()) as FakeRouter
	add_child(_router)
	_cycle = auto_free(NightCycleScript.new()) as NightCycleScript
	_cycle.router = _router
	_cycle.operation_registry = Fixtures.operations()
	_cycle.autosave_call = func(_l: StringName, _s: StringName) -> Error: return OK
	add_child(_cycle)
	_router.arrive(&"loc_demo_hq")
	_cycle.end_night()  # The opening night ends; dusk of night 1.


func after_test() -> void:
	Headquarters.reset()
	_fixtures.restore()


func _dawn(operation: StringName, assignment: StringName) -> DawnReport:
	for id: StringName in [operation, assignment]:
		assert_int(_cycle.plan(id)).is_equal(OK)
	_router.arrive(&"loc_router_a")
	_router.arrive(&"loc_demo_hq")
	var reports: Array[DawnReport] = []
	_cycle.dawn_reported.connect(func(report: DawnReport) -> void: reports.append(report), CONNECT_ONE_SHOT)
	assert_bool(_cycle.end_night()).is_true()
	return reports[0]


func test_dawn_changes_the_hqs_resources_by_the_outcomes() -> void:
	GameState.set_flag(Fixtures.FLAG_WON)
	var report := _dawn(Fixtures.PLAY, Fixtures.EASY)
	assert_int(Headquarters.get_money()).is_equal(Headquarters.START_MONEY + 12 + 25)
	assert_int(Headquarters.get_blood_reserve()).is_equal(Headquarters.START_BLOOD_RESERVE + 3 + 10)
	assert_int(Headquarters.get_notoriety()).is_equal(Headquarters.START_NOTORIETY + 1 + 5)
	assert_int(report.money_change).is_equal(37)
	assert_int(report.blood_reserve_change).is_equal(13)
	assert_int(report.notoriety_change).is_equal(6)


func test_the_report_holds_the_change_actually_made_when_a_resource_clamps() -> void:
	Headquarters.set_money(4)
	var report := _dawn(Fixtures.PLAY, Fixtures.HARD)  # Both fail: money −10 against 4.
	assert_int(Headquarters.get_money()).is_equal(0)
	assert_int(report.money_change).is_equal(-4)


func test_the_board_expectation_reads_the_hqs_intel() -> void:
	assert_int(Headquarters.intel_bonus()).is_equal(0)
	assert_str(String(_cycle.expectation(Fixtures.MID))).is_equal("partial")
