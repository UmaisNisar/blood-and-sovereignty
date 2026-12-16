extends GdUnitTestSuite
## The guard's pure rules (M8 plan D12): GuardAlert (suspicion rises in sight and drains out of it; alarm on
## full suspicion, close sight, a hit; calm-down after a fight) and PatrolRoute (points in order, looping,
## pausing, never overshooting). Driven by explicit time steps; no scene.

const A := GuardAlert.Alert
const NAMES := ["UNAWARE", "SUSPICIOUS", "ALARMED"]


func _expect(alert: GuardAlert, state: GuardAlert.Alert, why: String) -> void:
	assert_str(NAMES[alert.get_alert()]).override_failure_message("%s: got %s, wanted %s" % [why,
			NAMES[alert.get_alert()], NAMES[state]]).is_equal(NAMES[state])


# --- Alert ----------------------------------------------------------------------------------------------

func test_the_defaults_are_the_plan_numbers() -> void:
	var alert := GuardAlert.new()
	assert_float(alert.suspicion_seconds).is_equal(1.0)
	assert_float(alert.calm_seconds).is_equal(3.0)
	assert_float(alert.close_range).is_equal(24.0)
	_expect(alert, A.UNAWARE, "start")


func test_unseen_stays_unaware() -> void:
	var alert := GuardAlert.new()
	assert_bool(alert.tick(10.0, false, 30.0)).is_false()
	_expect(alert, A.UNAWARE, "never seen")


func test_seen_suspicion_fills_over_a_second_then_alarms() -> void:
	var alert := GuardAlert.new()
	assert_bool(alert.tick(0.1, true, 60.0)).is_true()
	_expect(alert, A.SUSPICIOUS, "first glimpse")
	assert_float(alert.get_suspicion()).is_equal_approx(0.1, 0.0001)
	assert_bool(alert.tick(0.8, true, 60.0)).is_false()
	_expect(alert, A.SUSPICIOUS, "0.9 s")
	assert_bool(alert.tick(0.11, true, 60.0)).is_true()
	_expect(alert, A.ALARMED, "1.01 s")


func test_seen_close_alarms_at_once() -> void:
	# [distance, expected after one 1/60 s glimpse]
	var rows: Array = [[24.0, A.ALARMED], [10.0, A.ALARMED], [24.5, A.SUSPICIOUS]]
	for row: Array in rows:
		var alert := GuardAlert.new()
		alert.tick(1.0 / 60.0, true, row[0])
		_expect(alert, row[1], "seen at %s px" % row[0])


func test_out_of_sight_it_drains_and_calms_after_three_seconds() -> void:
	var alert := GuardAlert.new()
	alert.tick(0.6, true, 60.0)
	alert.tick(0.3, false, 60.0)
	assert_float(alert.get_suspicion()).is_equal_approx(0.3, 0.0001)
	alert.tick(2.69, false, 60.0)
	_expect(alert, A.SUSPICIOUS, "2.99 s unseen")
	assert_float(alert.get_suspicion()).is_equal(0.0)
	assert_bool(alert.tick(0.02, false, 60.0)).is_true()
	_expect(alert, A.UNAWARE, "3 s unseen")


func test_a_second_glimpse_resets_the_calm_timer_and_keeps_suspicion() -> void:
	var alert := GuardAlert.new()
	alert.tick(0.5, true, 60.0)
	alert.tick(2.0, false, 60.0)
	alert.tick(0.1, true, 60.0)
	assert_float(alert.get_unseen_time()).is_equal(0.0)
	assert_float(alert.get_suspicion()).is_equal_approx(0.1, 0.0001)
	alert.tick(2.9, false, 60.0)
	_expect(alert, A.SUSPICIOUS, "2.9 s after the second glimpse")


func test_alarm_holds_until_calm_down() -> void:
	var alert := GuardAlert.new()
	assert_bool(alert.alarm()).is_true()
	assert_bool(alert.alarm()).is_false()
	alert.tick(60.0, false, 500.0)
	_expect(alert, A.ALARMED, "unseen for a minute")
	assert_bool(alert.calm_down()).is_true()
	_expect(alert, A.SUSPICIOUS, "calmed")
	assert_float(alert.get_suspicion()).is_equal(0.0)
	alert.tick(3.01, false, 500.0)
	_expect(alert, A.UNAWARE, "patrolling again")
	assert_bool(alert.calm_down()).override_failure_message("only from ALARMED").is_false()


# --- Patrol ---------------------------------------------------------------------------------------------

func test_patrol_walks_the_points_in_order_and_loops() -> void:
	var route := PatrolRoute.new()
	route.points = PackedVector2Array([Vector2(10, 0), Vector2(10, 10), Vector2(0, 0)])
	route.pause_seconds = 0.0
	var at := Vector2.ZERO
	var visited: Array[Vector2] = []
	for frame: int in 600:
		var before := route.current_index()
		at += route.step(at, 1.0 / 60.0, 30.0) / 60.0
		if route.current_index() != before:
			visited.append(route.points[before])
	assert_array(visited.slice(0, 4)).is_equal([Vector2(10, 0), Vector2(10, 10), Vector2(0, 0), Vector2(10, 0)])


func test_patrol_never_overshoots_and_keeps_its_speed() -> void:
	var route := PatrolRoute.new()
	route.points = PackedVector2Array([Vector2(1, 0), Vector2(0, 0)])
	var velocity := route.step(Vector2.ZERO, 0.1, 28.0)
	assert_float(velocity.length() * 0.1).is_equal_approx(1.0, 0.0001)
	velocity = route.step(Vector2(-100, 0), 0.1, 28.0)
	assert_float(velocity.length()).is_equal_approx(28.0, 0.0001)


func test_patrol_pauses_at_each_point() -> void:
	var route := PatrolRoute.new()
	route.points = PackedVector2Array([Vector2.ZERO, Vector2(20, 0)])
	route.pause_seconds = 0.5
	assert_object(route.step(Vector2.ZERO, 0.1, 28.0)).is_equal(Vector2.ZERO)
	assert_int(route.current_index()).is_equal(1)
	assert_bool(route.is_waiting()).is_true()
	route.step(Vector2.ZERO, 0.45, 28.0)
	assert_bool(route.is_waiting()).is_true()
	route.step(Vector2.ZERO, 0.06, 28.0)
	assert_bool(route.is_waiting()).is_false()
	assert_float(route.step(Vector2.ZERO, 0.1, 28.0).x).is_greater(0.0)


func test_no_points_or_one_point_stands_still() -> void:
	var route := PatrolRoute.new()
	assert_object(route.step(Vector2(5, 5), 0.1, 28.0)).is_equal(Vector2.ZERO)
	route.points = PackedVector2Array([Vector2(5, 5)])
	assert_object(route.step(Vector2(5, 5), 0.1, 28.0)).is_equal(Vector2.ZERO)
	assert_bool(route.is_waiting()).is_false()
	assert_int(route.current_index()).is_equal(0)
