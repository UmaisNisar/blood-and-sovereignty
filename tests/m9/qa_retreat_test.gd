extends GdUnitTestSuite
## QA M9: the forced retreat at dawn (Q-09 sunlight; plan D1, D3, D4) in the real game. The clock is set low on
## the debug menu's Night page (or with NightCycle.debug_set_seconds_left where a menu can't open) and runs
## out in the street, in the arena mid-fight, after a conversation and the journal held it, and while Adrian
## is dead. Each time he ends up at the HQ, dawn runs once, the report says the sun forced the retreat, and
## the retreat never hurts or kills him. First light shows on the HUD at FIRST_LIGHT_SECONDS left. Saves:
## user://test_saves/qa_m9_retreat (never user://saves).

const Session := preload("res://tests/m9/qa_session_m9.gd")
const Driver := preload("res://tests/m9/qa_driver_m9.gd")
const SAVE_DIR := "user://test_saves/qa_m9_retreat"
const FORCED_LINE := "The sun forced you back to the HQ."
## A hold is shown by the clock not moving for this long (real time) with under this much left.
const HOLD_MS := 2500

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(_d.error.is_empty())
	_ok(await _d.opening_night_to_dusk())
	_d.dawns.clear()  # night 0's report; each test counts its own dawns
	_ok(await _d.hq_to_yard())
	assert_bool(NightCycle.is_clock_running()).is_true()


func after_test() -> void:
	await _s.stop()


func test_in_the_street_first_light_shows_at_its_time_then_dawn_forces_him_back_unharmed() -> void:
	_ok(await _d.yard_to_street())
	_ok(await _d.debug_night(&"seconds_before_first_light"))
	_ok(await _d.wait_until(func() -> bool: return _d.first_lights == 1, "first light", 8000))
	# M14 G10: the notice is a critical entry on the notice card; it shows on the card's next frame, not in the signal.
	assert_array(_d.first_light_at.slice(0, 2)).is_equal([NightCycle.FIRST_LIGHT_SECONDS, true])
	assert_str(_d.hud().get_night_word()).is_equal("First light")
	assert_array(Array(await _d.first_light_notice())).is_equal(
			[GuidanceDirector.FIRST_LIGHT_TITLE, GuidanceDirector.FIRST_LIGHT_TEXT])
	_ok(await _d.debug_night(&"seconds_nearly_dawn"))
	_ok(await _d.await_dawn(0, 10000))
	await _assert_forced_retreat_once()


func test_in_the_arena_mid_fight_dawn_forces_him_back_and_the_fight_does_not_follow() -> void:
	_ok(await _d.yard_to_arena())
	_ok(await _d.debug_night(&"seconds_nearly_dawn"))
	var brawler: Enemy = _d.enemy("Brawler")
	_d.player().place_at(brawler.global_position + Vector2(-16, 0), Vector2i.RIGHT)
	await _d.tap(Driver.KEY_ATTACK)
	_ok(await _d.wait_until(func() -> bool: return not _d.engaged().is_empty(), "the brawler to engage"))
	_ok(await _d.await_dawn(0, 10000))
	await _assert_forced_retreat_once()
	assert_array(_d.engaged()).is_empty()


func test_a_conversation_and_the_journal_hold_the_clock_and_dawn_comes_after_them() -> void:
	NightCycle.debug_set_seconds_left(2)
	assert_bool(await _d.talk_to(&"Lamplighter")).is_true()
	assert_bool(_d.box().is_open()).is_true()
	await _hold_and_check("a conversation")
	_ok(await _d.choose_text(Driver.EMPATHETIC) and await _d.finish_conversation())
	# Talking took the clock to under a second, maybe to dawn already; give it 2 s again for the journal.
	if _d.dawns.is_empty():
		NightCycle.debug_set_seconds_left(2)
		_ok(await _d.open_journal())
		await _hold_and_check("the journal")
		_ok(await _d.close_journal())
	_ok(await _d.await_dawn(0, 6000))
	await _assert_forced_retreat_once()


func test_while_he_is_dead_dawn_waits_for_the_respawn_then_runs_once_at_the_hq() -> void:
	_ok(await _d.yard_to_arena())
	_d.health().debug_set_current(10)
	_d.player().place_at(_d.enemy("Brawler").global_position + Vector2(30, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return _d.deaths == 1, "the death", 6000))
	assert_int(_d.respawns).is_equal(0)
	# The debug menu opens over a dead Adrian; Force dawn while the respawn is pending.
	_ok(await _d.open_debug_night() and await _d.press_night(&"force_dawn"))
	assert_int(_d.dawns.size()).is_equal(0)
	_ok(await _d.wait_until(func() -> bool: return _d.respawns == 1, "the respawn", 8000))
	_ok(await _d.await_dawn(0, 8000))
	print("QA_M9 dead at dawn: respawned at %s, dawn ran %d time(s), deaths %d" % [_d.here(), _d.dawns.size(), _d.deaths])
	assert_int(_d.deaths).is_equal(1)
	await _assert_forced_retreat_once(1)


func test_at_the_hq_the_clock_running_out_starts_dawn_in_place() -> void:
	_ok(await _d.yard_to_hq())
	var transitions: int = _d.transitions
	NightCycle.debug_set_seconds_left(1)
	_ok(await _d.await_dawn(0, 5000))
	assert_int(_d.transitions).is_equal(transitions)
	assert_bool(_d.dawns[0].forced_retreat).is_false()  # Already at the HQ: no "forced back" line.
	print("QA_M9 dawn in place at the HQ, report: %s" % " / ".join(_d.dawn_lines()))
	_ok(await _d.close_dawn())


## The clock is under 3 s and something holds it: it must not move for HOLD_MS of real time.
func _hold_and_check(what: String) -> void:
	var seconds: int = NightCycle.get_seconds_left()
	var deadline: int = Time.get_ticks_msec() + HOLD_MS
	while Time.get_ticks_msec() < deadline:
		await _d.frames(1)
	assert_int(NightCycle.get_seconds_left()).override_failure_message("%s did not hold the clock" % what) \
			.is_equal(seconds)
	assert_array(_d.dawns).is_empty()
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))


func _assert_forced_retreat_once(deaths: int = 0) -> void:
	await _d.frames(30)
	assert_int(_d.dawns.size()).is_equal(1)
	assert_bool(_d.dawns[0].forced_retreat).is_true()
	assert_array(Array(_d.dawn_lines())).contains([FORCED_LINE, "Dawn ends night 1."])
	assert_str(String(_d.here())).is_equal(String(Driver.HQ))
	assert_vector(_d.player().global_position).is_equal(Driver.HQ_REST_FEET)
	assert_int(_d.deaths).is_equal(deaths)
	assert_bool(_d.player().get_state() == Player.State.DEAD).is_false()
	assert_int(_d.health().current).is_equal(_d.health().maximum)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	assert_int(GameState.get_night()).is_equal(2)
	_ok(await _d.close_dawn())
	assert_bool(_d.player().is_input_enabled()).is_true()


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()
