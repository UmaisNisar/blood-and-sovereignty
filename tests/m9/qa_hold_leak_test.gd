extends GdUnitTestSuite
## QA M9 (bug report, expected to FAIL until fixed): NightCycle's clock holds outlive the scene that caused
## them. The inspect notice is freed with the main scene without sending inspect_closed, and NightCycle (an
## autoload) keeps `_inspecting` through GameState.reset(), so in the next game started in the same process
## (a future "return to title, new game"; today, any test that ends with a notice open) the night clock never
## runs. Saves: user://test_saves/qa_m9_hold_leak (never user://saves).

const Session := preload("res://tests/m9/qa_session_m9.gd")
const Driver := preload("res://tests/m9/qa_driver_m9.gd")
const SAVE_DIR := "user://test_saves/qa_m9_hold_leak"

var _s: Session = null
var _d: Driver = null


func after_test() -> void:
	if _s != null:
		await _s.stop()
	# Undo the leak this test provokes, so later suites in the run are not held.
	EventBus.inspect_closed.emit()


func test_a_new_game_after_the_scene_was_freed_with_a_notice_open_still_runs_the_night_clock() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(await _d.opening_night_to_dusk() and await _d.hq_to_street())
	_d.player().place_at(Driver.NOTEBOOK_FEET, Vector2i.UP)
	_ok(await _d.await_target(&"InspectNotebook"))
	await _d.press(KEY_E)
	assert_bool(_d.notice().is_open()).is_true()
	# The game ends with the notice open (the main scene is freed), then a new game starts.
	await _s.stop()
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(await _d.opening_night_to_dusk() and await _d.hq_to_yard())
	assert_bool(NightCycle.is_clock_running()).is_true()
	var seconds: int = NightCycle.get_seconds_left()
	var ran: bool = await _d.wait_until(func() -> bool: return NightCycle.get_seconds_left() < seconds,
			"the night clock to run", 3000)
	assert_bool(ran).override_failure_message("the clock is held in a new game (NightCycle._inspecting = %s)"
			% NightCycle.get("_inspecting")).is_true()


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()
