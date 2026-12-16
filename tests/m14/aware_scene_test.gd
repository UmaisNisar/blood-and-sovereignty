extends GdUnitTestSuite
## M14 §4C G8 (agent E): guard awareness with real physics (the M8 enemy test world). A guard finds a comrade's body in
## its cone with a clear ray, never through a wall; a noise reaches it within its radius, halved through a wall; its
## call about a body reaches only guards in earshot, who investigate (never alarmed by news); a patrol partner who
## fails to show sends it to check; and an investigation runs suspicious → investigating → cautious → unaware with the
## cone, the glyph and the takedown following. Short tunables; physics frames with caps, no fixed sleeps.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const A := GuardAlert.Alert
const C := GuardAlert.Cause
const POST := Vector2(200, 200)
const QUICK := {"react_seconds": 0.1, "search_look_seconds": 0.1, "cautious_seconds": 0.5, "investigate_speed": 60.0}

var _world: World


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()


func _guard(at: Vector2, facing: Vector2, settings: Dictionary = {}) -> Guard:
	var all := {"start_facing": facing}
	all.merge(QUICK, true)
	all.merge(settings, true)
	return _world.add_guard(at, all)


## A brawler at `at`, fed on (quietly, so no noise) by a player far away: a body.
func _body(at: Vector2) -> Enemy:
	var feeder := _world.add_player(Vector2(-900, -900))
	feeder.targetable = false
	var victim := _world.add_brawler(at)
	victim.get_feedable().available = true
	assert_bool(victim.get_feedable().begin(feeder)).is_true()
	assert_bool(victim.get_feedable().finish()).is_true()
	assert_bool(victim.is_in_group(Enemy.BODY_GROUP)).override_failure_message("no body left").is_true()
	return victim


func _alert_is(guard: Guard, alert: GuardAlert.Alert) -> Callable:
	return func() -> bool: return guard.get_alert() == alert


func test_a_body_in_the_cone_is_found_through_open_ground_not_through_a_wall() -> void:
	var finder := _guard(POST, Vector2.RIGHT, {"call_radius": 1.0})  # its call is another test's
	var blind := _guard(POST + Vector2(0, 120), Vector2.RIGHT)
	_world.add_wall(Rect2(POST + Vector2(20, 100), Vector2(8, 40)))
	var calls: Array[int] = []
	finder.called_out.connect(func(_point: Vector2, reached: int) -> void: calls.append(reached))
	_body(POST + Vector2(50, 0))
	_body(POST + Vector2(50, 120))
	await _world.frames_until(_alert_is(finder, A.SUSPICIOUS), 10)
	assert_int(finder.get_alert()).is_equal(A.SUSPICIOUS)
	assert_int(finder.get_alert_rules().get_cause()).is_equal(C.BODY)
	assert_str(finder.get_glyph().text).is_equal("?")
	await _world.frames_until(_alert_is(finder, A.INVESTIGATING), 20)
	assert_str(finder.get_glyph().text).is_equal("??")
	assert_object(finder.get_sight_cone().get_colour()).is_equal(SightCone.COLOURS[A.INVESTIGATING])
	assert_array(calls).override_failure_message("found a body: it calls out").has_size(1)
	await _world.frames(30)
	assert_int(blind.get_alert()).override_failure_message("saw a body through a wall").is_equal(A.UNAWARE)
	assert_int(finder.get_alert()).override_failure_message("news alone alarmed it").is_not_equal(A.ALARMED)


func test_a_noise_reaches_within_its_radius_and_half_of_it_through_a_wall() -> void:
	var near := _guard(POST + Vector2(90, 0), Vector2.DOWN)
	var far := _guard(POST + Vector2(110, 0), Vector2.DOWN)
	var walled := _guard(POST + Vector2(0, 60), Vector2.DOWN)
	var walled_close := _guard(POST + Vector2(0, -40), Vector2.UP)
	_world.add_wall(Rect2(POST + Vector2(-30, 20), Vector2(60, 8)))
	_world.add_wall(Rect2(POST + Vector2(-30, -24), Vector2(60, 8)))
	var struck := _world.add_brawler(POST)
	await _world.frames(2)
	assert_float(struck.hit_noise_radius).is_equal(96.0)
	assert_bool(await _world.swing(_world.add_hitbox(POST + Vector2(0, -14), Vector2(12, 12)), 5)).is_true()
	assert_int(near.get_alert()).override_failure_message("90 px, open").is_equal(A.SUSPICIOUS)
	assert_int(near.get_alert_rules().get_cause()).is_equal(C.NOISE)
	assert_object(near.get_alert_rules().get_interest()).is_equal(POST)
	assert_int(far.get_alert()).override_failure_message("110 px").is_equal(A.UNAWARE)
	assert_int(walled.get_alert()).override_failure_message("60 px behind a wall").is_equal(A.UNAWARE)
	assert_int(walled_close.get_alert()).override_failure_message("40 px behind a wall").is_equal(A.SUSPICIOUS)


func test_a_quiet_takedown_makes_no_noise_and_a_noticed_cancel_cries_out() -> void:
	var listener := _guard(POST + Vector2(60, 0), Vector2.DOWN)
	_body(POST)
	await _world.frames(3)
	assert_int(listener.get_alert()).override_failure_message("heard a finished feed").is_equal(A.UNAWARE)
	var feeder := _world.add_player(Vector2(-900, -900))
	feeder.targetable = false
	var victim := _world.add_brawler(POST + Vector2(0, 40))
	victim.get_feedable().available = true
	assert_bool(victim.get_feedable().begin(feeder)).is_true()
	victim.get_feedable().cancel()
	assert_int(listener.get_alert()).override_failure_message("the cry").is_equal(A.SUSPICIOUS)


func test_the_call_reaches_only_guards_in_earshot_and_they_investigate_not_alarm() -> void:
	var finder := _guard(POST, Vector2.RIGHT, {"react_seconds": 0.05})
	var in_reach := _guard(POST + Vector2(-150, 0), Vector2.LEFT)
	var too_far := _guard(POST + Vector2(0, 170), Vector2.DOWN)
	var behind_wall := _guard(POST + Vector2(0, -120), Vector2.UP)
	_world.add_wall(Rect2(POST + Vector2(-20, -70), Vector2(40, 8)))
	var body := _body(POST + Vector2(40, 0))
	var reached: Array[int] = []
	finder.called_out.connect(func(_point: Vector2, count: int) -> void: reached.append(count))
	await _world.frames_until(func() -> bool: return not reached.is_empty(), 30)
	assert_array(reached).is_equal([1])
	assert_int(in_reach.get_alert()).is_equal(A.SUSPICIOUS)
	assert_int(in_reach.get_alert_rules().get_cause()).is_equal(C.CALL)
	assert_object(in_reach.get_alert_rules().get_interest()).is_equal(body.global_position)
	assert_bool(in_reach.get_senses().knows(body)).override_failure_message("the call told it of the body").is_true()
	assert_int(too_far.get_alert()).override_failure_message("170 px").is_equal(A.UNAWARE)
	assert_int(behind_wall.get_alert()).override_failure_message("120 px behind a wall").is_equal(A.UNAWARE)
	await _world.frames_until(_alert_is(in_reach, A.INVESTIGATING), 20)
	assert_int(in_reach.get_alert()).is_equal(A.INVESTIGATING)
	for guard: Guard in [finder, in_reach, too_far, behind_wall]:
		assert_bool(guard.is_engaged()).override_failure_message("%s engaged by news" % guard.name).is_false()


func test_a_partner_who_fails_to_show_is_looked_for_where_last_seen() -> void:
	var partner := _guard(POST + Vector2(40, 0), Vector2.LEFT, {"patrol_pair": &"pair"})
	var walker := _guard(POST, Vector2.RIGHT, {"patrol_pair": &"pair", "partner_overdue_seconds": 0.4,
			"patrol_pause": 0.0, "patrol_speed": 60.0,
			"patrol_points": PackedVector2Array([POST, POST + Vector2(0, 60)])})
	await _world.frames(3)
	assert_bool(walker.get_senses().has_partner()).is_true()
	var seen_at := partner.global_position
	partner.queue_free()  # gone from the beat, out of sight: no body to find, only an absence
	await _world.frames_until(_alert_is(walker, A.SUSPICIOUS), 240)
	assert_int(walker.get_alert()).is_equal(A.SUSPICIOUS)
	assert_int(walker.get_alert_rules().get_cause()).is_equal(C.PARTNER)
	assert_object(walker.get_alert_rules().get_interest()).is_equal(seen_at)


func test_a_partner_still_on_his_beat_raises_nothing() -> void:
	var partner := _guard(POST + Vector2(20, 0), Vector2.LEFT, {"patrol_pair": &"pair"})
	var walker := _guard(POST, Vector2.RIGHT, {"patrol_pair": &"pair", "partner_overdue_seconds": 0.4,
			"patrol_pause": 0.0, "patrol_speed": 60.0,
			"patrol_points": PackedVector2Array([POST, POST + Vector2(0, 20)])})
	await _world.frames(120)
	assert_int(walker.get_alert()).is_equal(A.UNAWARE)
	assert_int(partner.get_alert()).is_equal(A.UNAWARE)


func test_investigating_then_cautious_then_unaware_with_the_cone_glyph_and_takedown_following() -> void:
	var guard := _guard(POST, Vector2.RIGHT, {"cautious_seconds": 0.6})
	var base := guard.get_sight_cone().half_angle_degrees
	var player := _world.add_player(POST + Vector2(-300, 0))
	player.targetable = false
	assert_bool(guard.hear(POST + Vector2(60, 0), 96.0, C.NOISE)).is_true()
	await _world.frames_until(_alert_is(guard, A.INVESTIGATING), 20)
	assert_float(guard.get_sight_cone().half_angle_degrees).is_equal(base + guard.cautious_extra_degrees)
	assert_int(guard.get_stance()).is_equal(EnemyStance.Stance.SUSPICIOUS)
	# Behind an investigating guard: still a takedown.
	player.position = guard.global_position - guard.facing * 12.0
	await _world.frames(2)
	assert_bool(guard.get_feedable().available).override_failure_message("no takedown while investigating").is_true()
	player.position = POST + Vector2(-300, 0)
	var start := guard.global_position
	await _world.frames_until(func() -> bool: return guard.get_search().get_phase() == GuardSearch.Phase.LOOKING, 120)
	assert_float(guard.global_position.distance_to(start)).override_failure_message("it never walked").is_greater(30.0)
	await _world.frames_until(_alert_is(guard, A.UNAWARE), 120)
	assert_int(guard.get_alert()).is_equal(A.UNAWARE)
	assert_bool(guard.get_alert_rules().is_cautious()).is_true()
	assert_str(guard.get_glyph().text).is_equal("")
	assert_float(guard.get_sight_cone().half_angle_degrees).is_equal(base + guard.cautious_extra_degrees)
	await _world.frames_until(func() -> bool: return not guard.get_alert_rules().is_cautious(), 60)
	await _world.frames(1)
	assert_float(guard.get_sight_cone().half_angle_degrees).override_failure_message("still wide").is_equal(base)
