extends GdUnitTestSuite
## Blood Veil as redesigned in M14 plan §4C G4 (agent A2; owner: "elegant transformation into flowing crimson-black
## mist", "smooth directional movement and reformation", "responsive activation", "useful defensive timing and
## meaningful cooldown"), with the real player scene and physics:
## - responsive: the press dissolves him in the same step; the cooldown (2.5 s) refuses a veil until it ends;
## - the invulnerability window: a hit on the path does nothing while mist and in the arrival grace, then hurts;
## - travel: 0.3 s, eased, never going back nor jumping more than a few px a step, ending on a whole pixel;
## - the flowing mist and the reform: the VeilTrail streams black-and-crimson motes behind him, gathers them into
##   the reform, and frees itself; the reform frames end on his feet;
## - never through a wall, even with free floor beyond it.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")

var _f: Fixtures
var _refused: Array[StringName] = []
var _reformed: Array[Vector2] = []


func before_test() -> void:
	_f = Fixtures.new(self)
	_refused.clear()
	_reformed.clear()


func after_test() -> void:
	_f.clear()
	for child: Node in get_children():
		if child is VeilTrail or child is VeilMist:
			child.free()


func _player(at: Vector2 = Vector2(100, 100)) -> Player:
	var adrian := _f.player(at, Vector2i.RIGHT)
	var veil := _veil(adrian)
	veil.use_refused.connect(func(reason: StringName) -> void: _refused.append(reason))
	veil.reformed.connect(func(at_feet: Vector2) -> void: _reformed.append(at_feet))
	return adrian


static func _veil(adrian: Player) -> BloodVeil:
	return adrian.get_node(^"BloodVeil") as BloodVeil


func _until_reformed(adrian: Player) -> void:
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.DASH, 40)


func test_the_cooldown_is_2_5_s_from_the_reform_and_refuses_until_it_ends() -> void:
	var adrian := _player()
	await _f.frames(2)
	await _f.tap(&"dash")
	await _until_reformed(adrian)
	var reformed_at: int = Engine.get_physics_frames()
	assert_float(_veil(adrian).get_status().cooldown_total).is_equal(2.5)
	await _f.tap(&"dash")
	assert_array(_refused).is_equal([AbilityStatus.REASON_COOLDOWN])
	assert_int(_reformed.size()).is_equal(1)
	await _f.until(func() -> bool: return _veil(adrian).is_ready(), 200)
	var waited: float = (Engine.get_physics_frames() - reformed_at) / float(Engine.physics_ticks_per_second)
	assert_float(waited).override_failure_message("cooldown %.2f s" % waited).is_between(2.4, 2.6)
	await _f.tap(&"dash")
	assert_int(adrian.get_state()).override_failure_message("ready again").is_equal(Player.State.DASH)


func test_the_press_dissolves_him_at_once_responsive() -> void:
	var adrian := _player()
	await _f.frames(2)
	Input.action_press(&"dash")
	await _f.frames(2)  # the nodes have run exactly one physics step with the press (Fixtures.frames)
	Input.action_release(&"dash")
	assert_int(adrian.get_state()).override_failure_message("not in the press's step").is_equal(Player.State.DASH)
	var sprite := adrian.get_node(^"Sprite") as AnimatedSprite2D
	assert_str(String(sprite.animation)).is_equal("veil_dissolve_right")


func test_invulnerable_while_mist_and_the_grace_then_vulnerable() -> void:
	var adrian := _player()
	var health := adrian.get_health()
	await _f.frames(2)
	await _f.tap(&"dash")
	# A hit that sweeps the path while he is mist: nothing.
	_f.enemy_hit(Rect2(100, 80, 80, 40), 20)
	await _f.frames(2)
	assert_int(health.current).override_failure_message("hurt while mist").is_equal(100)
	await _until_reformed(adrian)
	assert_bool(health.invulnerable_reasons().has(BloodVeil.INVULNERABILITY)) \
			.override_failure_message("no arrival grace").is_true()
	await _f.until(func() -> bool: return not health.invulnerable_reasons().has(BloodVeil.INVULNERABILITY), 20)
	_f.enemy_hit(Rect2(160, 80, 30, 40), 20)
	await _f.until(func() -> bool: return health.current < 100, 10)
	assert_int(health.current).override_failure_message("still invulnerable after the window").is_equal(80)


func test_the_travel_is_smooth_whole_pixels_and_takes_0_3_s() -> void:
	var adrian := _player(Vector2(100, 100))
	await _f.frames(2)
	await _f.tap(&"dash")
	var path: Array[Vector2] = [adrian.global_position]
	var frames: int = 0
	while adrian.get_state() == Player.State.DASH and frames < 40:
		await _f.frames(1)
		frames += 1
		path.append(adrian.global_position)
	assert_int(frames).is_between(14, 19)  # 0.3 s, two steps already run during the tap
	assert_vector(path.back()).is_equal(Vector2(172, 100))
	for i: int in range(1, path.size()):
		var step: Vector2 = path[i] - path[i - 1]
		assert_float(step.x).override_failure_message("went back at %d" % i).is_greater_equal(0.0)
		assert_float(step.length()).override_failure_message("a jump of %s at %d" % [step, i]).is_less_equal(12.0)


func test_the_mist_flows_behind_him_gathers_into_the_reform_and_clears() -> void:
	var adrian := _player()
	var veil := _veil(adrian)
	await _f.frames(2)
	await _f.tap(&"dash")
	var trail := veil.get_trail()
	assert_object(trail).override_failure_message("no mist").is_not_null()
	var colours: Dictionary[int, bool] = {}
	var most: int = 0
	while adrian.get_state() == Player.State.DASH:
		for c: int in trail.live_colours():
			colours[c] = true
		most = maxi(most, trail.live_count())
		for at: Vector2 in trail.drawn_positions():
			assert_object(at).is_equal(at.floor())
		await _f.frames(1)
	assert_int(most).override_failure_message("a thin trail: %d motes" % most).is_greater_equal(30)
	assert_bool(colours.has(0) or colours.has(1)).override_failure_message("no black mist").is_true()
	assert_bool(colours.has(2)).override_failure_message("no crimson vein").is_true()
	# The reform: the gathered motes converge on his chest, his reform frames end, then the trail frees itself.
	assert_array(_reformed).is_equal([Vector2(172, 100)])
	var chest: Vector2 = Vector2(172, 100) + VeilTrail.CHEST
	var closest: float = INF
	for at: Vector2 in trail.drawn_positions():
		closest = minf(closest, at.distance_to(chest))
	assert_float(closest).override_failure_message("nothing gathered into him").is_less(4.0)
	var trail_id: int = trail.get_instance_id()
	await _f.until(func() -> bool: return not is_instance_id_valid(trail_id), 40)
	assert_bool(is_instance_id_valid(trail_id)).override_failure_message("the mist stayed").is_false()
	assert_object(veil.get_trail()).is_null()


func test_never_through_a_wall_even_with_floor_beyond() -> void:
	var adrian := _player(Vector2(100, 100))
	_f.wall(Rect2(140, 60, 8, 80))  # across the path, free floor from 148 on
	await _f.frames(2)
	await _f.tap(&"dash")
	await _until_reformed(adrian)
	assert_float(adrian.global_position.x).override_failure_message("passed the wall").is_less(140.0)
	assert_float(adrian.global_position.x).is_greater(110.0)
	assert_int(_reformed.size()).is_equal(1)
