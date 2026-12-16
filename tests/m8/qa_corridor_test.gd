extends GdUnitTestSuite
## QA M8: the corridor (loc_demo_corridor) in the real game, the roadmap's light-stealth Done-when: the guard
## notices Adrian only inside its sight cone and with line of sight; "?" then "!"; leaving the cone before the
## alarm calms it; an alarm starts a fight and engages the brawler; feeding on an unaware guard from behind
## is a takedown; escaping through the door ends the encounter. Injected keys through tests/m8/qa_driver_m8.gd;
## `place_at` between steps, real doors. Saves: user://test_saves/qa_m8_corridor.
##
## The guard patrols (672, 204) <-> (1008, 204) at 28 px/s, starting east; the pillars stand at x 480, 704, 832
## and 960 (16 px wide, y 160-192), just above the patrol line.

const Session := preload("res://tests/m8/qa_session_m8.gd")
const Driver := preload("res://tests/m8/qa_driver_m8.gd")
const S := EnemyBrain.State
const A := GuardAlert.Alert
const SAVE_DIR := "user://test_saves/qa_m8_corridor"
## Just east of the pillar at x 832-848, above the patrol line: inside the cone's 72 px of a guard walking
## east toward it, with the pillar between them.
const BEHIND_PILLAR := Vector2(856, 173)

var _s: Session = null
var _d: Driver = null
var _alerts: Array[A] = []


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(_d.error.is_empty())
	_ok(await _d.street_to_yard())
	_ok(await _d.yard_to_corridor())
	_alerts.clear()
	_d.guard().alert_changed.connect(func(alert: A) -> void: _alerts.append(alert))


func after_test() -> void:
	await _s.stop()


func test_within_cone_range_behind_a_pillar_he_is_not_noticed() -> void:
	var guard := _d.guard()
	_d.player().place_at(BEHIND_PILLAR, Vector2i.LEFT)
	var counts: Array[int] = [0, 0]  # [in the cone with the pillar between, in the cone and in sight]
	var check := func() -> void:
		if guard.get_sight_cone().contains(_d.player()):
			counts[1 if guard.has_line_of_sight(_d.player()) else 0] += 1
	_d.tree.physics_frame.connect(check)
	_ok(await _d.wait_until(func() -> bool: return guard.global_position.x >= 830.0, "the guard at the pillar", 14000))
	_d.tree.physics_frame.disconnect(check)
	_d.player().place_at(Driver.CORRIDOR_ENTRY, Vector2i.DOWN)
	print("QA_M8_STEALTH behind the pillar: %d physics frames in the cone with no line of sight" % counts[0])
	assert_int(counts[0]).override_failure_message("never inside the cone behind the pillar").is_greater(20)
	assert_int(counts[1]).is_equal(0)
	assert_array(_alerts).is_empty()
	assert_int(guard.get_alert()).is_equal(A.UNAWARE)
	assert_array(_d.engaged()).is_empty()


func test_in_view_it_turns_suspicious_then_alarmed_and_the_alarm_engages_the_brawler() -> void:
	var guard := _d.guard()
	var brawler := _d.enemy("Brawler")
	_ok(await _d.wait_until(func() -> bool: return guard.global_position.x >= 700.0, "the guard walking east", 6000))
	assert_bool(guard.get_glyph().text.is_empty()).is_true()
	_d.player().place_at(guard.global_position + Vector2(50, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return guard.get_alert() == A.SUSPICIOUS, "suspicious", 1000))
	var since: int = Time.get_ticks_msec()
	assert_str(guard.get_glyph().text).is_equal("?")
	assert_object(guard.get_sight_cone().get_colour()).is_equal(SightCone.COLOURS[A.SUSPICIOUS])
	var stopped_at: Vector2 = guard.global_position
	await _d.physics_frames(10)
	assert_vector(guard.global_position).override_failure_message("a suspicious guard kept walking") \
			.is_equal_approx(stopped_at, Vector2(0.5, 0.5))
	_ok(await _d.wait_until(func() -> bool: return guard.get_alert() == A.ALARMED, "alarmed", 3000))
	var seconds: float = (Time.get_ticks_msec() - since) / 1000.0
	print("QA_M8_STEALTH suspicious -> alarmed in %.2f s" % seconds)
	assert_float(seconds).is_between(0.7, 1.5)
	assert_array(_alerts).is_equal([A.SUSPICIOUS, A.ALARMED])
	assert_str(guard.get_glyph().text).is_equal("!")
	assert_object(guard.get_sight_cone().get_colour()).is_equal(SightCone.COLOURS[A.ALARMED])
	# The fight: the guard chases like a brawler, and the brawler (about 390 px east) joins it.
	var both := func() -> bool:
		return guard.is_in_group(Enemy.ENGAGED_GROUP) and brawler.is_in_group(Enemy.ENGAGED_GROUP)
	_ok(await _d.wait_until(both, "both engaged", 1000))
	assert_int(brawler.get_state()).is_equal(S.CHASE)
	_d.health().set_invulnerable(&"qa_perf", true)
	_ok(await _d.wait_state(guard, S.WIND_UP, 4000))
	var times := await _measure(300)
	print("QA_M8_PERF corridor alarm fight: process avg %.3f ms max %.3f ms; physics avg %.3f ms max %.3f ms (%d frames)"
			% times)
	assert_float(times[0] + times[2]).is_less(16.6)


func test_leaving_the_cone_before_the_alarm_calms_it_back_to_its_patrol() -> void:
	var guard := _d.guard()
	_ok(await _d.wait_until(func() -> bool: return guard.global_position.x >= 700.0, "the guard walking east", 6000))
	_d.player().place_at(guard.global_position + Vector2(50, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return guard.get_alert_rules().get_suspicion() >= 0.4, "suspicion", 2000))
	_d.player().place_at(guard.global_position + Vector2(-80, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return guard.get_alert() == A.UNAWARE, "calm", 6000))
	assert_array(_alerts).is_equal([A.SUSPICIOUS, A.UNAWARE])
	assert_bool(guard.get_glyph().text.is_empty()).is_true()
	var feet: Vector2 = guard.global_position
	_ok(await _d.wait_until(func() -> bool: return guard.global_position.distance_to(feet) > 4.0, "the patrol", 3000))
	assert_array(_d.engaged()).is_empty()


func test_seen_up_close_it_is_alarmed_at_once_and_cannot_be_fed_on_from_the_front() -> void:
	var guard := _d.guard()
	_ok(await _d.wait_until(func() -> bool: return guard.global_position.x >= 700.0, "the guard walking east", 6000))
	_d.player().place_at(guard.global_position + Vector2(14, 0), Vector2i.LEFT)
	await _d.tap(Driver.KEY_FEED)
	_ok(await _d.wait_until(func() -> bool: return guard.get_alert() == A.ALARMED, "alarmed", 500))
	assert_int(_d.player().get_state()).is_not_equal(Player.State.FEED)
	assert_bool(guard.is_defeated()).is_false()
	assert_bool(GameState.has_flag(Driver.FED_FLAG)).is_false()


func test_feeding_on_the_unaware_guard_from_behind_is_a_takedown_and_a_pause_does_not_spoil_it() -> void:
	var guard := _d.guard()
	_ok(await _d.wait_until(func() -> bool: return guard.global_position.x >= 690.0, "the guard walking east", 6000))
	# Begun from behind, then interrupted by the pause menu (Esc): not noticed, still unaware and feedable.
	_d.player().place_at(guard.global_position + Vector2(-12, 0), Vector2i.RIGHT)
	_d.key(Driver.KEY_FEED, true)
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() == Player.State.FEED, "the feeding", 1000))
	await _d.press(KEY_ESCAPE)
	_ok(await _d.wait_until(_d.pause_menu().is_open, "the pause menu", 2000))
	_d.key(Driver.KEY_FEED, false)
	await _d.press(KEY_ESCAPE)
	_ok(await _d.wait_until(func() -> bool: return not _d.pause_menu().is_open() and _d.player().is_input_enabled(),
			"the game again", 2000))
	await _d.physics_frames(3)
	assert_int(guard.get_alert()).override_failure_message("a pause during the takedown alarmed the guard") \
			.is_equal(A.UNAWARE)
	assert_bool(guard.is_defeated()).is_false()
	# Again, held to the end: defeated, the demo flag, no alarm and nobody engaged.
	_d.player().place_at(guard.global_position + Vector2(-12, 0), Vector2i.RIGHT)
	await _d.physics_frames(2)
	_ok(await _d.feed_on(guard))
	assert_int(guard.get_state()).is_equal(S.DEFEATED)
	assert_bool(GameState.has_flag(Driver.FED_FLAG)).is_true()
	assert_bool(_alerts.has(A.ALARMED)).is_false()
	assert_bool(guard.get_sight_cone().visible).is_false()
	assert_array(_d.engaged()).is_empty()


func test_escaping_through_the_door_ends_the_encounter_and_it_resets_on_return() -> void:
	var guard := _d.guard()
	_ok(await _d.wait_until(func() -> bool: return guard.global_position.x >= 700.0, "the guard walking east", 6000))
	_d.player().place_at(guard.global_position + Vector2(20, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return _d.engaged().size() == 2, "the alarm and the brawler", 2000))
	assert_bool(_d.clock().in_combat()).is_true()
	_ok(await _d.corridor_to_yard())
	await _d.physics_frames(2)
	assert_array(_d.engaged()).is_empty()
	assert_bool(_d.clock().in_combat()).is_false()
	assert_bool(_d.player().is_dead()).is_false()
	_ok(await _d.yard_to_corridor())
	assert_int(_d.guard().get_alert()).is_equal(A.UNAWARE)
	assert_int(_d.enemy("Brawler").get_state()).is_equal(S.IDLE)
	assert_array(_d.engaged()).is_empty()


# --- Helpers ----------------------------------------------------------------------------------------------

func _measure(count: int) -> Array:
	var process := PackedFloat64Array()
	var physics := PackedFloat64Array()
	for i: int in count:
		await _d.tree.process_frame
		process.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	var sums: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for i: int in count:
		sums[0] += process[i]
		sums[1] = maxf(sums[1], process[i])
		sums[2] += physics[i]
		sums[3] = maxf(sums[3], physics[i])
	return [sums[0] / count, sums[1], sums[2] / count, sums[3], count]


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()
