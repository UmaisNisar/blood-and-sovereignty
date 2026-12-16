extends GdUnitTestSuite
## M14 §4C G8 (agent E): the pure awareness rules. GuardAlert's stimulus path (unaware → suspicious → investigating →
## unaware and cautious → unaware), the causes' priority, a sighting while on edge (faster, and a lost one becomes a
## search) next to the unchanged M8 sighting; GuardSearch's walk, its stop when stuck, its look pattern. Explicit time
## steps; no scene.

const A := GuardAlert.Alert
const C := GuardAlert.Cause
const NAMES := ["UNAWARE", "SUSPICIOUS", "ALARMED", "INVESTIGATING"]
const POINT := Vector2(100, 40)


func _expect(alert: GuardAlert, state: GuardAlert.Alert, why: String) -> void:
	assert_str(NAMES[alert.get_alert()]).override_failure_message("%s: got %s, wanted %s" % [why,
			NAMES[alert.get_alert()], NAMES[state]]).is_equal(NAMES[state])


func _rules() -> GuardAlert:
	var alert := GuardAlert.new()
	alert.react_seconds = 0.5
	alert.cautious_seconds = 4.0
	return alert


func test_a_stimulus_goes_suspicious_investigating_then_cautious_then_unaware() -> void:
	var alert := _rules()
	assert_bool(alert.notice(C.BODY, POINT)).is_true()
	_expect(alert, A.SUSPICIOUS, "a body seen")
	assert_int(alert.get_cause()).is_equal(C.BODY)
	assert_object(alert.get_interest()).is_equal(POINT)
	assert_bool(alert.tick(0.4, false, INF)).is_false()
	_expect(alert, A.SUSPICIOUS, "still turned to it")
	assert_bool(alert.tick(0.11, false, INF)).is_true()
	_expect(alert, A.INVESTIGATING, "after the beat")
	assert_bool(alert.tick(30.0, false, INF)).override_failure_message("a search ends only when searched").is_false()
	assert_bool(alert.finish_search()).is_true()
	_expect(alert, A.UNAWARE, "searched, found nothing")
	assert_bool(alert.is_cautious()).is_true()
	alert.tick(3.9, false, INF)
	assert_bool(alert.is_cautious()).is_true()
	alert.tick(0.2, false, INF)
	assert_bool(alert.is_cautious()).override_failure_message("cautious for good").is_false()
	_expect(alert, A.UNAWARE, "calm again")


func test_a_stronger_cause_takes_over_an_equal_one_moves_the_point_a_weaker_one_waits() -> void:
	var alert := _rules()
	alert.notice(C.NOISE, POINT)
	alert.tick(0.6, false, INF)
	_expect(alert, A.INVESTIGATING, "a noise")
	assert_bool(alert.notice(C.NOISE, POINT + Vector2(20, 0))).override_failure_message("a second noise").is_false()
	_expect(alert, A.INVESTIGATING, "still on the first search")
	assert_object(alert.get_interest()).is_equal(POINT + Vector2(20, 0))
	assert_bool(alert.notice(C.BODY, Vector2(5, 5))).is_true()
	_expect(alert, A.SUSPICIOUS, "a body beats a noise")
	assert_bool(alert.notice(C.PARTNER, Vector2(9, 9))).is_false()
	assert_bool(alert.notice(C.CALL, Vector2(9, 9))).is_false()
	assert_object(alert.get_interest()).is_equal(Vector2(5, 5))


func test_news_never_alarms_and_an_alarm_or_a_sighting_ignores_it() -> void:
	var alert := _rules()
	for cause: GuardAlert.Cause in [C.NOISE, C.PARTNER, C.CALL, C.BODY]:
		alert.notice(cause, POINT)
		alert.tick(1.0, false, INF)
		assert_int(alert.get_alert()).is_not_equal(A.ALARMED)
	var watching := _rules()
	watching.tick(0.1, true, 60.0, POINT)
	assert_bool(watching.notice(C.BODY, Vector2.ZERO)).override_failure_message("watching Adrian").is_false()
	var alarmed := _rules()
	alarmed.alarm()
	assert_bool(alarmed.notice(C.BODY, Vector2.ZERO)).is_false()
	_expect(alarmed, A.ALARMED, "alarmed")


func test_on_edge_a_glimpse_alarms_sooner_and_a_lost_one_is_searched() -> void:
	var alert := _rules()
	alert.notice(C.NOISE, POINT)
	alert.tick(0.6, false, INF)
	alert.tick(0.5, true, 60.0, Vector2(70, 0))
	_expect(alert, A.SUSPICIOUS, "a glimpse while investigating")
	assert_float(alert.get_suspicion()).is_equal_approx(0.5 / 0.6, 0.001)
	alert.tick(3.0, false, INF)
	_expect(alert, A.INVESTIGATING, "lost him: search where he was")
	assert_object(alert.get_interest()).is_equal(Vector2(70, 0))
	alert.tick(0.2, true, 60.0, Vector2(70, 0))
	alert.tick(0.41, true, 60.0, Vector2(70, 0))
	_expect(alert, A.ALARMED, "0.61 s in sight on edge (0.6 s)")


func test_a_calm_guard_keeps_the_m8_sighting_rules() -> void:
	var alert := _rules()
	alert.tick(0.5, true, 60.0, POINT)
	assert_float(alert.get_suspicion()).is_equal_approx(0.5, 0.001)
	alert.tick(3.0, false, INF)
	_expect(alert, A.UNAWARE, "lost him while calm: back to the patrol")
	assert_bool(alert.is_cautious()).is_false()


func test_after_a_fight_it_calms_to_unaware_but_cautious() -> void:
	var alert := _rules()
	alert.alarm()
	assert_bool(alert.calm_down()).is_true()
	_expect(alert, A.SUSPICIOUS, "home after the fight")
	alert.tick(3.0, false, INF)
	_expect(alert, A.UNAWARE, "calmed")
	assert_bool(alert.is_cautious()).is_true()


func test_the_search_walks_there_stops_short_and_looks_ahead_both_sides_and_behind() -> void:
	var search := GuardSearch.new()
	search.look_seconds = 0.5
	search.begin(Vector2(100, 0), Vector2.ZERO, Vector2.RIGHT)
	var at := Vector2.ZERO
	var frames := 0
	while search.get_phase() == GuardSearch.Phase.GOING and frames < 600:
		at += search.step(at, 1.0 / 60.0, 30.0) / 60.0
		frames += 1
	assert_int(search.get_phase()).is_equal(GuardSearch.Phase.LOOKING)
	assert_float(at.x).is_between(100.0 - search.arrive_distance - 1.0, 100.0 - search.arrive_distance + 0.5)
	var looks: Array[Vector2] = []
	while search.get_phase() == GuardSearch.Phase.LOOKING and frames < 1200:
		var look := search.look_direction()
		if looks.is_empty() or not looks[-1].is_equal_approx(look):
			looks.append(look)
		search.step(at, 1.0 / 60.0, 30.0)
		frames += 1
	assert_bool(search.is_done()).is_true()
	assert_int(looks.size()).is_equal(4)
	assert_float(looks[0].dot(Vector2.RIGHT)).is_greater(0.99)
	assert_float(absf(looks[1].angle_to(looks[2]))).is_greater(2.0)
	assert_float(looks[3].dot(Vector2.RIGHT)).is_less(-0.99)


func test_a_blocked_search_looks_where_it_stands() -> void:
	var search := GuardSearch.new()
	search.begin(Vector2(200, 0), Vector2.ZERO, Vector2.RIGHT)
	var t := 0.0
	while search.get_phase() == GuardSearch.Phase.GOING and t < 3.0:
		search.step(Vector2.ZERO, 0.1, 30.0)  # a wall: it never gets closer
		t += 0.1
	assert_int(search.get_phase()).is_equal(GuardSearch.Phase.LOOKING)
	assert_float(t).is_less_equal(search.stuck_seconds + 0.15)
