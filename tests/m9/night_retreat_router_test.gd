extends GdUnitTestSuite
## The forced retreat through the real SceneRouter script (M9 plan D3, D4): a router instance set up with
## the M4 router harness and a registry holding a test room as `loc_demo_hq` (spawn `rest`). When the clock
## runs out outside, Adrian is taken to the HQ, and dawn (with its autosave) runs only once that transition
## has finished, which is when the real SaveManager would accept it.

const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const RouterScript := preload("res://core/autoload/scene_router.gd")
const RouterHarness := preload("res://tests/m4/fixtures/router_harness.gd")
const FakeHeadquarters := preload("res://tests/m9/fixtures/night_fake_headquarters.gd")
const Fixtures := preload("res://tests/m9/fixtures/night_fixtures.gd")
const MAX_FRAMES := 300

var _fixtures: Fixtures
var _router: RouterScript
var _harness: RouterHarness
var _cycle: NightCycleScript
## Every autosave, as [location, spawn, router transitioning, the router's location id].
var _saves: Array[Array] = []
var _reports: Array[DawnReport] = []


func before_test() -> void:
	_fixtures = Fixtures.new()
	_fixtures.install()
	_saves.clear()
	_reports.clear()
	_router = auto_free(RouterScript.new()) as RouterScript
	add_child(_router)
	_harness = auto_free(RouterHarness.new()) as RouterHarness
	add_child(_harness)
	_harness.attach(_router)
	var registry := LocationRegistry.new()
	registry.scenes = {
		&"loc_router_a": "res://tests/m4/fixtures/router_room_a.tscn",
		&"loc_demo_hq": "res://tests/m9/fixtures/night_hq_room.tscn",
	}
	_router.registry = registry
	_cycle = auto_free(NightCycleScript.new()) as NightCycleScript
	_cycle.router = _router
	_cycle.headquarters = auto_free(FakeHeadquarters.new()) as FakeHeadquarters
	_cycle.operation_registry = Fixtures.operations()
	_cycle.autosave_call = func(location_id: StringName, spawn_id: StringName) -> Error:
		_saves.append([location_id, spawn_id, _router.is_transitioning(), _router.current_location().location_id])
		return OK
	add_child(_cycle)
	_cycle.dawn_reported.connect(func(report: DawnReport) -> void: _reports.append(report))


func after_test() -> void:
	_fixtures.restore()


func _until(done: Callable) -> bool:
	for frame: int in MAX_FRAMES:
		if done.call():
			return true
		await get_tree().process_frame
	return bool(done.call())


func _travel(location_id: StringName, spawn_id: StringName) -> void:
	_router.go_to(location_id, spawn_id)
	assert_bool(await _until(func() -> bool: return not _router.is_transitioning())).is_true()


func test_the_retreat_travels_to_the_hq_and_dawn_runs_after_the_transition() -> void:
	await _travel(&"loc_demo_hq", &"rest")
	assert_bool(_cycle.end_night()).is_true()  # The opening night ends; dusk of night 1.
	_saves.clear()
	_reports.clear()
	await _travel(&"loc_router_a", &"start")
	assert_str(String(_cycle.get_phase())).is_equal("night")
	assert_bool(_cycle.is_clock_running()).is_true()

	_cycle.debug_set_seconds_left(1)
	assert_bool(await _until(func() -> bool: return _reports.size() > 0)).is_true()

	assert_bool(_reports[0].forced_retreat).is_true()
	assert_array(_saves).is_equal([[&"loc_demo_hq", &"rest", false, &"loc_demo_hq"]])
	assert_str(String(_router.current_location().location_id)).is_equal("loc_demo_hq")
	assert_str(String(_cycle.get_phase())).is_equal("dusk")
	assert_int(GameState.get_night()).is_equal(2)
