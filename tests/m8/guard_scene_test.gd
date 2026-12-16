extends GdUnitTestSuite
## The guard scene with real physics (M8 plan D3, D12, D13): it sees the player only inside its sight cone
## **and** with line of sight (a wall between, behind it, outside the angle or the range, or an untargetable
## player: not seen); inside, it becomes suspicious and then alarmed, or alarmed at once up close; out of
## sight it calms down; the alarm engages nearby enemies and makes it fight like the brawler; a hit alarms
## an unaware guard at once; an unaware guard can be fed on from behind; it patrols its points in the
## location's coordinates. No fixed sleeps: physics frames with caps.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const A := GuardAlert.Alert
const S := EnemyBrain.State
const POST := Vector2(200, 200)
const BODY := Vector2(0, -14)

var _world: World


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()


## A guard at POST that stands still facing right.
func _guard(settings: Dictionary = {}) -> Guard:
	var all := {"start_facing": Vector2.RIGHT}
	all.merge(settings, true)
	return _world.add_guard(POST, all)


func _alert_is(guard: Guard, alert: GuardAlert.Alert) -> Callable:
	return func() -> bool: return guard.get_alert() == alert


func _record(guard: Guard) -> Array[int]:
	var changes: Array[int] = []
	guard.alert_changed.connect(func(state: GuardAlert.Alert) -> void: changes.append(state))
	return changes


# --- The scene ------------------------------------------------------------------------------------------

func test_the_scene_has_a_cone_a_glyph_and_the_brawler_parts() -> void:
	var guard := _guard({"feed_consequence": &"csq_demo_test"})
	assert_bool(guard is Enemy).is_true()
	assert_int(guard.collision_layer).is_equal(CombatLayers.ENEMY)
	assert_bool(guard.is_in_group(Enemy.GROUP)).is_true()
	assert_int(guard.get_health().maximum).is_equal(50)
	assert_int(guard.get_hurtbox().hit_mask).is_equal(CombatLayers.PLAYER_HIT)
	assert_str(String(guard.get_feedable().consequence)).is_equal("csq_demo_test")
	var cone := guard.get_sight_cone()
	assert_int(cone.collision_layer).is_equal(CombatLayers.SIGHT)
	assert_int(cone.collision_mask).is_equal(CombatLayers.PLAYER)
	assert_float(cone.range_px).is_equal(72.0)
	assert_float(cone.half_angle_degrees).is_equal(35.0)
	var polygon := (cone.get_node(^"ConeShape") as CollisionPolygon2D).polygon
	assert_object(polygon[0]).is_equal(Vector2.ZERO)
	assert_float(rad_to_deg(polygon[1].angle())).is_equal_approx(-35.0, 0.01)
	assert_float(rad_to_deg(polygon[polygon.size() - 1].angle())).is_equal_approx(35.0, 0.01)
	assert_float(polygon[1].length()).is_equal_approx(72.0, 0.01)
	assert_int(guard.get_alert()).is_equal(A.UNAWARE)
	assert_str(guard.get_glyph().text).is_equal("")
	assert_float(cone.rotation).is_equal_approx(0.0, 0.001)
	assert_object(guard.patrol_points).is_equal(PackedVector2Array())


# --- Seeing ---------------------------------------------------------------------------------------------

func test_inside_the_cone_it_grows_suspicious_then_alarmed() -> void:
	var player := _world.add_player(POST + Vector2(50, 0))
	var guard := _guard()
	var changes := _record(guard)
	await _world.frames_until(_alert_is(guard, A.SUSPICIOUS), 10)
	assert_int(guard.get_alert()).is_equal(A.SUSPICIOUS)
	assert_str(guard.get_glyph().text).is_equal("?")
	assert_object(guard.get_sight_cone().get_colour()).is_equal(SightCone.COLOURS[A.SUSPICIOUS])
	assert_bool(guard.is_in_group(Enemy.ENGAGED_GROUP)).is_false()
	var waited := await _world.frames_until(_alert_is(guard, A.ALARMED), 90)
	assert_int(waited).override_failure_message("1 s of suspicion took %d frames" % waited).is_between(55, 65)
	assert_array(changes).is_equal([A.SUSPICIOUS, A.ALARMED])
	assert_str(guard.get_glyph().text).is_equal("!")
	assert_object(guard.get_glyph().get_theme_color(&"font_color")).is_equal(AlertGlyph.COLOURS[A.ALARMED])
	assert_object(guard.get_sight_cone().get_colour()).is_equal(SightCone.COLOURS[A.ALARMED])
	assert_bool(guard.is_in_group(Enemy.ENGAGED_GROUP)).is_true()
	assert_int(guard.get_state()).is_not_equal(S.IDLE)
	assert_object(player).is_not_null()


func test_not_seen_through_a_wall_behind_outside_the_angle_or_range_or_untargetable() -> void:
	# [player offset, wall between, targetable, seen]
	var rows: Array = [
		[Vector2(40, 10), false, true, true],
		[Vector2(50, 0), true, true, false],
		[Vector2(-40, 0), false, true, false],
		[Vector2(30, 40), false, true, false],
		[Vector2(80, 0), false, true, false],
		[Vector2(40, 0), false, false, false],
	]
	for row: Array in rows:
		var wall: StaticBody2D = _world.add_wall(Rect2(POST + Vector2(25, -20), Vector2(10, 40))) if row[1] else null
		var player := _world.add_player(POST + row[0])
		player.targetable = row[2]
		var guard := _guard()
		await _world.frames(30)
		var seen := guard.get_alert() != A.UNAWARE
		assert_bool(seen).override_failure_message("row %s: seen %s" % [str(row), seen]).is_equal(row[3])
		for node: Node in [wall, player, guard]:
			if node != null:
				node.free()
		await _world.frames(2)


func test_the_wedge_check_follows_the_cone_geometry() -> void:
	var guard := _guard()
	var cone := guard.get_sight_cone()
	var apex := guard.global_position + Enemy.FEET_CENTRE
	# [offset from the apex, inside]
	var rows: Array = [
		[Vector2(40, 0), true], [Vector2(76, 0), true], [Vector2(78, 0), false], [Vector2(-10, 0), false],
		[Vector2(3, 0), true], [Vector2(40, 0).rotated(deg_to_rad(40)), true],
		[Vector2(40, 0).rotated(deg_to_rad(-48)), false], [Vector2(0, 40), false],
	]
	for row: Array in rows:
		assert_bool(cone.covers(apex + row[0])).override_failure_message(str(row)).is_equal(row[1])


func test_a_player_teleported_from_the_cone_to_its_back_is_not_seen() -> void:
	# The cone's overlap list lags one physics step: a teleport (Shadow Step) out of it must not count as seen,
	# least of all up close, where it would alarm at once.
	var player := _world.add_player(POST + Vector2(60, 0))
	var guard := _guard({"suspicion_seconds": 5.0})
	await _world.frames_until(_alert_is(guard, A.SUSPICIOUS), 10)
	assert_int(guard.get_alert()).is_equal(A.SUSPICIOUS)
	player.position = POST + Vector2(-12, 0)
	await _world.frames(10)
	assert_int(guard.get_alert()).override_failure_message("alarmed by a stale overlap").is_equal(A.SUSPICIOUS)


func test_seen_up_close_it_is_alarmed_at_once() -> void:
	_world.add_player(POST + Vector2(20, 0))
	var guard := _guard()
	var changes := _record(guard)
	var waited := await _world.frames_until(_alert_is(guard, A.ALARMED), 30)
	assert_int(waited).override_failure_message("took %d frames" % waited).is_less_equal(4)
	assert_array(changes).is_equal([A.ALARMED])


func test_out_of_sight_it_stops_faces_the_sighting_and_calms_down() -> void:
	var player := _world.add_player(POST + Vector2(50, 20))
	var guard := _world.add_guard(POST, {"start_facing": Vector2.RIGHT, "suspicion_seconds": 5.0,
			"calm_seconds": 0.3, "patrol_points": PackedVector2Array([POST + Vector2(100, 0), POST]),
			"patrol_speed": 40.0})
	await _world.frames_until(_alert_is(guard, A.SUSPICIOUS), 20)
	assert_int(guard.get_alert()).is_equal(A.SUSPICIOUS)
	var stood := guard.global_position
	await _world.frames(10)
	assert_object(guard.global_position).override_failure_message("walked on while suspicious").is_equal(stood)
	var to_player := (player.global_position - guard.global_position).normalized()
	assert_float(guard.facing.dot(to_player)).is_greater(0.999)
	assert_float(guard.get_sight_cone().rotation).is_equal_approx(to_player.angle(), 0.001)
	player.position = POST + Vector2(-300, 0)
	await _world.frames_until(_alert_is(guard, A.UNAWARE), 40)
	assert_int(guard.get_alert()).is_equal(A.UNAWARE)
	assert_str(guard.get_glyph().text).is_equal("")
	await _world.frames(10)
	assert_bool(guard.global_position != stood).override_failure_message("patrol did not resume").is_true()


# --- The alarm ------------------------------------------------------------------------------------------

func test_a_hit_alarms_it_at_once_and_engages_enemies_within_160_px() -> void:
	var guard := _guard()
	var near := _world.add_brawler(POST + Vector2(0, 150))
	var far := _world.add_brawler(POST + Vector2(0, 170))
	var hitbox := _world.add_hitbox(POST + BODY)
	await _world.frames(2)
	assert_bool(await _world.swing(hitbox, 5)).is_true()
	assert_int(guard.get_alert()).override_failure_message("a hit while unaware").is_equal(A.ALARMED)
	assert_bool(guard.is_in_group(Enemy.ENGAGED_GROUP)).is_true()
	assert_int(near.get_state()).is_equal(S.CHASE)
	assert_bool(near.is_in_group(Enemy.ENGAGED_GROUP)).is_true()
	assert_int(far.get_state()).override_failure_message("engaged at 170 px").is_equal(S.IDLE)
	assert_bool(far.is_in_group(Enemy.ENGAGED_GROUP)).is_false()


func test_an_alarm_from_sight_engages_a_nearby_guard_too() -> void:
	_world.add_player(POST + Vector2(20, 0))
	var guard := _guard()
	var other := _world.add_guard(POST + Vector2(0, 100), {"start_facing": Vector2.DOWN})
	await _world.frames_until(_alert_is(guard, A.ALARMED), 10)
	assert_int(other.get_alert()).is_equal(A.ALARMED)
	assert_bool(other.is_in_group(Enemy.ENGAGED_GROUP)).is_true()


func test_alarmed_it_fights_like_the_brawler() -> void:
	var player := _world.add_player(POST + Vector2(16, 0))
	var guard := _guard()
	await _world.frames_until(func() -> bool: return player.hits.size() == 1, 90)
	assert_int(guard.get_alert()).is_equal(A.ALARMED)
	assert_int(player.hits.size()).is_equal(1)
	assert_int(player.hits[0].amount).is_equal(15)


func test_back_home_after_the_fight_it_calms_and_patrols_again() -> void:
	var player := _world.add_player(POST + Vector2(20, 0))
	var guard := _guard({"leash_range": 20.0, "calm_seconds": 0.2})
	await _world.frames_until(_alert_is(guard, A.ALARMED), 10)
	var home := guard.get_home()
	assert_object(home).is_equal(POST)
	player.position = POST + Vector2(400, 0)
	await _world.frames_until(func() -> bool: return guard.get_state() == S.IDLE and not guard.is_engaged(), 300)
	assert_bool(guard.is_in_group(Enemy.ENGAGED_GROUP)).is_false()
	assert_int(guard.get_alert()).is_not_equal(A.ALARMED)
	await _world.frames_until(_alert_is(guard, A.UNAWARE), 30)
	assert_int(guard.get_alert()).is_equal(A.UNAWARE)
	assert_bool(guard.get_feedable().available).override_failure_message("fought: no takedown").is_false()


# --- The stealth takedown -------------------------------------------------------------------------------

func test_an_unaware_guard_is_feedable_from_behind_only() -> void:
	var player := _world.add_player(POST + Vector2(12, 0))
	player.targetable = false
	var guard := _guard()
	await _world.frames(3)
	assert_bool(guard.get_feedable().available).override_failure_message("feedable from the front").is_false()
	player.position = POST + Vector2(-12, 0)
	player.targetable = true
	await _world.frames(3)
	assert_int(guard.get_alert()).is_equal(A.UNAWARE)
	assert_bool(guard.get_feedable().available).override_failure_message("not feedable from behind").is_true()
	var sent: Array[int] = [0]
	guard.defeated.connect(func() -> void: sent[0] += 1)
	assert_bool(guard.get_feedable().begin(player)).is_true()
	await _world.frames(5)
	assert_bool(guard.get_feedable().available).is_true()
	assert_bool(guard.get_feedable().finish()).is_true()
	assert_bool(guard.is_defeated()).is_true()
	assert_int(sent[0]).is_equal(1)
	assert_bool(guard.is_in_group(Enemy.GROUP)).is_false()
	assert_bool(guard.get_sight_cone().visible).is_false()
	assert_bool(guard.get_glyph().visible).is_false()
	await _world.frames(2)
	assert_bool(guard.get_sight_cone().monitoring).is_false()


func test_a_cancelled_takedown_alarms_it() -> void:
	var player := _world.add_player(POST + Vector2(-12, 0))
	var guard := _guard()
	await _world.frames(3)
	assert_bool(guard.get_feedable().begin(player)).is_true()
	guard.get_feedable().cancel()
	assert_int(guard.get_alert()).is_equal(A.ALARMED)
	assert_bool(guard.is_in_group(Enemy.ENGAGED_GROUP)).is_true()


func test_a_takedown_interrupted_by_a_menu_does_not_alarm_it() -> void:
	# M8 review W1: the player's input block (a menu opening) cancels the hold without the guard noticing.
	var player := _world.add_player(POST + Vector2(-12, 0))
	var guard := _guard()
	await _world.frames(3)
	assert_bool(guard.get_feedable().begin(player)).is_true()
	guard.get_feedable().cancel(false)
	await _world.frames(2)
	assert_int(guard.get_alert()).is_equal(A.UNAWARE)
	assert_bool(guard.is_in_group(Enemy.ENGAGED_GROUP)).is_false()
	assert_bool(guard.get_feedable().can_feed()).is_true()


# --- Patrol ---------------------------------------------------------------------------------------------

func test_it_patrols_its_points_in_the_location_coordinates() -> void:
	var location := Location.new()
	location.position = Vector2(100, 50)
	_world.add_child(location)
	var sorted := Node2D.new()
	sorted.position = Vector2(10, 10)
	location.add_child(sorted)
	# Location coordinates; the guard starts at the location's (10, 10).
	var points := PackedVector2Array([Vector2(50, 10), Vector2(50, 40), Vector2(10, 10)])
	var guard := _world.add_guard(Vector2.ZERO, {"patrol_points": points, "patrol_speed": 60.0,
			"patrol_pause": 0.05}, sorted)
	assert_object(guard.get_route().points[0]).is_equal(Vector2(150, 60))
	var reached: Array[Vector2] = []
	for i: int in 4:
		var target: Vector2 = location.to_global(points[i % points.size()])
		var waited := await _world.frames_until(func() -> bool:
			return guard.global_position.distance_to(target) <= 1.0, 120)
		assert_int(waited).override_failure_message("never reached %s" % target).is_less(120)
		reached.append(target)
		if i == 0:
			await _world.frames(2)
		if i == 1:
			assert_float(guard.facing.dot(Vector2.DOWN)).is_greater(0.99)
			assert_float(guard.get_sight_cone().rotation).is_equal_approx(PI / 2.0, 0.01)
		await _world.frames_until(func() -> bool: return guard.global_position.distance_to(target) > 1.0, 60)
	assert_array(reached).is_equal([Vector2(150, 60), Vector2(150, 90), Vector2(110, 60), Vector2(150, 60)])
