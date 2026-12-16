extends GdUnitTestSuite
## M14 §4C G8 (agent E): awareness in the vertical slice as built. The quay yard's two guards are patrol partners who
## always meet within their overdue time (so neither goes looking while the other walks his beat, whatever their
## phase); the stealth takedown still works there: a quiet takedown leaves a body the other guard finds on his beat,
## investigates without an alarm, and he can then be taken from behind too; a reload after a takedown knows nothing.
## In the warehouse the crew can't see each other's posts and the keepers' fight at the grate is beyond the loader's
## hearing (the tuned two-man fight). The yard run is real physics at 4x time scale.

const FakePlayer := preload("res://tests/m8/fixtures/enemy_fake_player.gd")
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const DOCKS := &"loc_slice_docks"
const WAREHOUSE := &"loc_slice_warehouse"
const A := GuardAlert.Alert
const STEP := 1.0 / 60.0
const TIME_SCALE := 4.0

var _location: Location = null
var _player: CharacterBody2D = null


func before_test() -> void:
	GameState.reset()


func after_test() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(_location):
		_location.free()
	if is_instance_valid(_player):
		_player.free()
	GameState.reset()


func _instance(id: StringName) -> Location:
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(id)
	return (load(path) as PackedScene).instantiate() as Location


func _quay_guards(docks: Location) -> Array[Guard]:
	return [docks.find_child("QuayGuard", true, false) as Guard, docks.find_child("QuayGuard2", true, false) as Guard]


func _frames_until(done: Callable, cap: int) -> int:
	var waited := 0
	while not bool(done.call()) and waited < cap:
		await get_tree().physics_frame
		waited += 1
	return waited


## Feeds on `guard` from right behind it, as the takedown does. True when it went down.
func _take_down(player: CharacterBody2D, guard: Guard) -> bool:
	player.position = guard.global_position - guard.facing * 12.0
	await _frames_until(func() -> bool: return guard.get_feedable().available, 10)
	if not guard.get_feedable().available or not guard.get_feedable().begin(player):
		return false
	var done := guard.get_feedable().finish()
	player.position = Vector2(-2000, -2000)
	return done and guard.is_defeated()


func test_the_quay_partners_always_meet_within_their_overdue_time() -> void:
	var docks := _instance(DOCKS)
	var guards := _quay_guards(docks)
	for guard: Guard in guards:
		assert_str(String(guard.patrol_pair)).is_equal("sable_quay_yard")
	# Any phase: one guard held up by up to a whole cycle (a glimpse, a search) and then walking on.
	for delay: float in [0.0, 3.1, 7.7, 12.6, 19.0]:
		var gaps := _longest_unseen(guards, delay)
		for i: int in guards.size():
			assert_float(gaps[i]).override_failure_message("%s goes %.1f s without his partner (delay %.1f s)"
					% [guards[i].name, gaps[i], delay]).is_less(guards[i].partner_overdue_seconds)
	docks.free()


func test_a_takedown_leaves_a_body_the_partner_finds_and_he_can_be_taken_too() -> void:
	_location = _instance(DOCKS)
	add_child(_location)
	var player := FakePlayer.new()
	_player = player
	player.targetable = false  # the yard's sighting balance is the M13 test's; this is the body's path
	player.position = Vector2(-2000, -2000)
	add_child(player)
	var guards := _quay_guards(_location)
	var first := guards[0]
	var second := guards[1]
	await _frames_until(func() -> bool: return false, 3)
	assert_bool(await _take_down(player, first)).override_failure_message("the first takedown").is_true()
	assert_bool(first.is_in_group(Enemy.BODY_GROUP)).is_true()
	Engine.time_scale = TIME_SCALE
	var waited := await _frames_until(func() -> bool: return second.get_senses().knows(first), 1200)
	print("AWARE_SLICE the partner found the body after %.1f s" % (waited * STEP * TIME_SCALE))
	assert_bool(second.get_senses().knows(first)).override_failure_message("never found the body").is_true()
	await _frames_until(func() -> bool: return second.get_alert() == A.INVESTIGATING, 120)
	assert_int(second.get_alert()).is_equal(A.INVESTIGATING)
	Engine.time_scale = 1.0
	assert_bool(second.is_engaged()).override_failure_message("a body alone started a fight").is_false()
	assert_bool(await _take_down(player, second)).override_failure_message("no takedown of the searcher").is_true()


func test_a_reload_after_a_takedown_knows_nothing() -> void:
	GameState.set_flag(&"flag_slice_quay_guard_a_down")
	_location = _instance(DOCKS)
	add_child(_location)
	await _frames_until(func() -> bool: return false, 5)
	var second := _location.find_child("QuayGuard2", true, false) as Guard
	assert_bool(second.get_senses().has_partner()).override_failure_message("a partner absent on load").is_false()
	assert_array(get_tree().get_nodes_in_group(Enemy.BODY_GROUP)).is_empty()
	assert_int(second.get_alert()).is_equal(A.UNAWARE)


func test_the_warehouse_crew_cannot_see_each_other_and_the_hold_fight_stays_two_men() -> void:
	var warehouse := _instance(WAREHOUSE)
	var tallyman := warehouse.find_child("Tallyman", true, false) as Guard
	var loader := warehouse.find_child("Loader", true, false) as Guard
	var cone := loader.get_node(^"SightCone") as SightCone
	var reach: float = cone.range_px + SightCone.BODY_MARGIN
	var beat := loader.patrol_points
	var nearest := INF
	for i: int in 101:
		var at: Vector2 = beat[0].lerp(beat[1], i / 100.0)
		nearest = minf(nearest, at.distance_to(tallyman.position))
	assert_float(nearest).override_failure_message("the loader's cone can reach the tallyman").is_greater(reach)
	assert_float(nearest).override_failure_message("the loader hears the tallyman's cry").is_greater(
			tallyman.cry_noise_radius)
	for keeper_name: String in ["KeeperWest", "KeeperEast"]:
		var keeper := warehouse.find_child(keeper_name, true, false) as Enemy
		var gap := INF
		for i: int in 101:
			gap = minf(gap, beat[0].lerp(beat[1], i / 100.0).distance_to(keeper.position))
		assert_float(gap).override_failure_message("the loader hears %s's fight" % keeper_name).is_greater(
				maxf(keeper.hit_noise_radius, keeper.fall_noise_radius))
	warehouse.free()


## Per guard, the longest time (s) it goes without perceiving the other (cone wedge or PARTNER_NEAR), over four
## patrol cycles, with the second guard starting `delay` seconds late. Pure: PatrolRoute and the cone geometry.
func _longest_unseen(guards: Array[Guard], delay: float) -> Array[float]:
	var routes: Array[PatrolRoute] = []
	var positions: Array[Vector2] = []
	var facings: Array[Vector2] = []
	var period := 0.0
	for guard: Guard in guards:
		var route := PatrolRoute.new()
		route.points = guard.patrol_points
		route.pause_seconds = guard.patrol_pause
		routes.append(route)
		positions.append(guard.patrol_points[0])
		facings.append(guard.start_facing.normalized())
		var points := guard.patrol_points
		var cycle := 0.0
		for i: int in points.size():
			cycle += points[i].distance_to(points[(i + 1) % points.size()]) / guard.patrol_speed + guard.patrol_pause
		period = maxf(period, cycle)
	var cone := guards[0].get_node(^"SightCone") as SightCone
	var gaps: Array[float] = [0.0, 0.0]
	var unseen: Array[float] = [0.0, 0.0]
	var frames := ceili((period * 4.0 + delay) / STEP)
	for f: int in frames:
		var t := f * STEP
		for g: int in 2:
			if g == 1 and t < delay:
				continue
			var velocity := routes[g].step(positions[g], STEP, guards[g].patrol_speed)
			if velocity != Vector2.ZERO:
				facings[g] = velocity.normalized()
			positions[g] += velocity * STEP
		for g: int in 2:
			var other := 1 - g
			var local := (positions[other] - positions[g]).rotated(-facings[g].angle())
			var distance := local.length()
			var seen := distance <= GuardAwareness.PARTNER_NEAR
			if not seen and distance <= cone.range_px + SightCone.BODY_MARGIN:
				var widen := asin(minf(1.0, SightCone.BODY_MARGIN / maxf(distance, 0.001)))
				seen = absf(local.angle()) <= deg_to_rad(cone.half_angle_degrees) + widen
			unseen[g] = 0.0 if seen else unseen[g] + STEP
			gaps[g] = maxf(gaps[g], unseen[g])
	return gaps
