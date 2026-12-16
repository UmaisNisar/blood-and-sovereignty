extends GdUnitTestSuite
## Blood Veil with the real player scene and real physics (M14 plan E1; it replaced the M8 dash and Shadow Step,
## whose scene tests these carry on): on the `dash` action, about 72 px on whole pixels, invulnerable while mist,
## his sprite on A2's veil frames and mist puffs along the path; free since M14 F2 (owner, plan §4B: no Blood, a
## 2.5 s cooldown; it was 15 Blood and 1.6 s) and the AbilityStatus contract with its refusals; through enemies, never walls, never ending inside
## anything; its cooldown and buffer through the real input; a hit on the path; the ghosting after the reform.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")

var _f: Fixtures
var _veils: Array[Vector2] = []


func before_test() -> void:
	_f = Fixtures.new(self)
	_veils.clear()


func after_test() -> void:
	_f.clear()


func _player(at: Vector2 = Vector2(100, 100), facing: Vector2i = Vector2i.RIGHT) -> Player:
	var adrian := _f.player(at, facing)
	_veil(adrian).veiled.connect(func(_from: Vector2, to: Vector2) -> void: _veils.append(to))
	return adrian


func _veil(adrian: Player) -> BloodVeil:
	return adrian.get_node(^"BloodVeil") as BloodVeil


func _sprite(adrian: Player) -> CanvasItem:
	return adrian.get_node(^"Sprite") as CanvasItem


func _ended(adrian: Player) -> Callable:
	return func() -> bool: return adrian.get_state() != Player.State.DASH


func _overlaps(adrian: Player, mask: int) -> bool:
	return BodyQuery.overlaps(adrian, adrian.get_feet_shape(), Vector2.ZERO, mask)


func test_a_veil_dissolves_travels_72_px_invulnerable_and_reforms_on_a_whole_pixel() -> void:
	var adrian := _player(Vector2(100.4, 100.6))
	await _f.frames(2)
	await _f.tap(&"dash")
	assert_int(adrian.get_state()).is_equal(Player.State.DASH)
	assert_array(_veils).is_equal([Vector2(172, 101)])
	assert_bool(adrian.get_health().invulnerable_reasons().has(BloodVeil.INVULNERABILITY)).is_true()
	var sprite := _sprite(adrian) as AnimatedSprite2D
	assert_str(String(sprite.animation)).is_equal("veil_dissolve_right")
	var shown: Array[String] = []
	var frames: int = 0
	while adrian.get_state() == Player.State.DASH and frames < 30:
		shown.append("%s:%d" % [sprite.animation, sprite.frame])
		await _f.frames(1)
		frames += 1
	assert_bool(shown.has("veil_reform_right:4")).override_failure_message(str(shown)).is_true()
	var puffs := get_children().filter(func(child: Node) -> bool: return child is VeilMist)
	assert_int(puffs.size()).is_between(3, 4)  # the start and every 20 px of 72
	assert_vector((puffs[0] as Node2D).global_position).is_equal(Vector2(100, 95))
	assert_int(frames).is_between(14, 19)  # 0.3 s (G4), two of them already run during the tap
	assert_vector(adrian.global_position).is_equal(Vector2(172, 101))
	await _f.frames(1)
	assert_str(String(sprite.animation)).is_equal("idle_right")
	# A moment's grace after the reform, then hittable again.
	assert_bool(adrian.get_health().invulnerable_reasons().has(BloodVeil.INVULNERABILITY)).is_true()
	await _f.until(func() -> bool: return not adrian.get_health().is_invulnerable(), 10)
	assert_bool(adrian.get_health().is_invulnerable()).is_false()


func test_it_goes_the_held_direction_else_the_facing() -> void:
	var adrian := _player(Vector2(100, 100), Vector2i.DOWN)
	await _f.frames(2)
	Input.action_press(&"move_up")
	Input.action_press(&"move_right")
	await _f.tap(&"dash")
	Input.action_release(&"move_up")
	Input.action_release(&"move_right")
	assert_array(_veils).is_equal([Vector2(151, 49)])  # 72 px up and right, on whole pixels


func test_a_veil_passes_through_an_enemy_that_stops_walking() -> void:
	var adrian := _player()
	_f.enemy_body(Rect2(110, 90, 8, 16))
	await _f.frames(2)
	Input.action_press(&"move_right")
	await _f.frames(40)
	Input.action_release(&"move_right")
	assert_float(adrian.position.x).is_less(110.0)  # blocked by the enemy's body
	adrian.place_at(Vector2(100, 100), Vector2i.RIGHT)
	await _f.frames(2)
	await _f.tap(&"dash")
	await _f.until(_ended(adrian), 30)
	assert_vector(adrian.global_position).is_equal(Vector2(172, 100))
	await _f.frames(2)
	assert_int(adrian.collision_mask).is_equal(CombatLayers.PLAYER_BODY_MASK)


func test_it_stops_short_of_a_wall_and_never_ends_inside_it() -> void:
	var adrian := _player()
	_f.wall(Rect2(130, 80, 16, 40))
	await _f.frames(2)
	await _f.tap(&"dash")
	await _f.until(_ended(adrian), 30)
	assert_float(adrian.global_position.x).is_between(123.0, 125.0)
	assert_bool(_overlaps(adrian, CombatLayers.WORLD)).is_false()


func test_a_veil_ending_on_an_enemy_steps_back_to_free_floor() -> void:
	var adrian := _player()
	_f.enemy_body(Rect2(164, 90, 16, 16))
	await _f.frames(2)
	await _f.tap(&"dash")
	await _f.until(_ended(adrian), 30)
	assert_float(adrian.global_position.x).is_between(155.0, 159.0)
	assert_bool(_overlaps(adrian, CombatLayers.ENEMY)).is_false()


func test_no_veil_and_no_cooldown_without_free_floor() -> void:
	var adrian := _player()
	_f.wall(Rect2(106, 80, 16, 40))
	await _f.frames(2)
	await _f.tap(&"dash")
	assert_vector(adrian.global_position).is_equal(Vector2(100, 100))
	assert_int(adrian.get_state()).is_not_equal(Player.State.DASH)
	assert_bool(_veil(adrian).is_ready()).is_true()
	assert_array(_veils).is_empty()


func test_one_veil_per_cooldown_however_often_it_is_pressed_and_an_early_press_still_counts() -> void:
	var adrian := _player(Vector2(100, 100), Vector2i.RIGHT)
	await _f.frames(2)
	# Three seconds of pressing every 6 frames (10 a second): the first veil, then one more as the 2.5 s
	# cooldown ends (a press kept by the buffer), and no others.
	for i: int in 30:
		await _f.tap(&"dash")  # (the second veil has open floor ahead too)
		await _f.frames(4)
	assert_int(_veils.size()).is_equal(2)
	# Long after the last press, nothing more: no press is kept past the buffer.
	await _f.until(func() -> bool: return _veil(adrian).is_ready(), 200)
	await _f.frames(20)
	assert_int(_veils.size()).is_equal(2)


func test_an_enemy_hit_on_the_path_misses_the_mist_and_lands_after_the_grace() -> void:
	var adrian := _player()
	await _f.frames(2)
	await _f.tap(&"dash")
	var hit := _f.enemy_hit(Rect2(90, 70, 100, 40))
	var mist_frames: int = 0
	while adrian.get_state() == Player.State.DASH and mist_frames < 30:
		assert_int(adrian.get_health().current).is_equal(100)
		await _f.frames(1)
		mist_frames += 1
	assert_int(mist_frames).is_greater(5)
	assert_int(adrian.get_health().current).is_equal(100)
	# Still inside the strike once he reforms: it lands after the grace, so the invulnerability stopped it.
	await _f.until(func() -> bool: return adrian.get_health().current < 100, 20)
	assert_int(adrian.get_health().current).is_equal(85)
	hit.deactivate()


func test_reforming_inside_an_enemy_that_stepped_there_keeps_passing_until_clear() -> void:
	var adrian := _player()
	await _f.frames(2)
	await _f.tap(&"dash")
	_f.enemy_body(Rect2(166, 90, 12, 16))  # on the destination after the veil chose it
	await _f.until(_ended(adrian), 30)
	await _f.frames(2)
	assert_int(adrian.collision_mask).is_equal(BloodVeil.MIST_MASK)
	Input.action_press(&"move_right")
	await _f.until(func() -> bool: return adrian.collision_mask == CombatLayers.PLAYER_BODY_MASK, 60)
	Input.action_release(&"move_right")
	assert_int(adrian.collision_mask).is_equal(CombatLayers.PLAYER_BODY_MASK)
	assert_float(adrian.position.x).is_greater(180.0)


func test_the_cooldown_ring_fills_then_pulses_once_ready() -> void:
	var adrian := _player()
	var veil := _veil(adrian)
	await _f.frames(2)
	await _f.tap(&"dash")
	await _f.until(_ended(adrian), 30)
	assert_bool(veil.is_ready()).is_false()
	assert_int(veil.ring_points()).is_less(2)
	await _f.until(func() -> bool: return veil.rules.cooldown.remaining() < 1.25, 200)
	assert_int(veil.ring_points()).is_between(7, 9)  # about half of BloodVeil.RING_POINTS
	await _f.until(veil.is_ready, 200)
	await _f.frames(1)
	assert_int(veil.ring_points()).is_equal(BloodVeil.RING_POINTS)
	assert_object(veil.ring_colour()).is_equal(BloodVeil.PULSE_COLOUR)
	await _f.frames(20)
	assert_int(veil.ring_points()).override_failure_message("the pulse stays").is_equal(0)


## Since §4C G3 there is no Blood meter: nothing but the cooldown, a wall or a busy moment refuses a veil.
func test_it_is_free_nothing_but_its_cooldown_limits_it() -> void:
	var adrian := _player()
	var refused: Array[StringName] = []
	_veil(adrian).use_refused.connect(func(reason: StringName) -> void: refused.append(reason))
	await _f.frames(2)
	assert_bool(_veil(adrian).get_status().is_available()).is_true()
	await _f.tap(&"dash")
	assert_int(_veils.size()).is_equal(1)
	assert_array(refused).is_empty()


func test_refusals_say_why_a_wall_a_long_cooldown_or_a_busy_moment() -> void:
	var adrian := _player()
	var refused: Array[StringName] = []
	_veil(adrian).use_refused.connect(func(reason: StringName) -> void: refused.append(reason))
	_f.wall(Rect2(106, 80, 16, 40))
	await _f.frames(2)
	await _f.tap(&"dash")
	assert_array(refused).is_equal([AbilityStatus.REASON_BLOCKED])
	adrian.place_at(Vector2(200, 200), Vector2i.RIGHT)
	await _f.tap(&"dash")
	await _f.until(_ended(adrian), 30)
	await _f.tap(&"dash")  # 2.5 s left: refused at once, not kept
	assert_array(refused).is_equal([AbilityStatus.REASON_BLOCKED, AbilityStatus.REASON_COOLDOWN])
	assert_bool(_veil(adrian).is_pressed()).is_false()
	# Ready again, but pressed while hurt (0.2 s, longer than the buffer): kept, then refused as busy.
	await _f.until(_veil(adrian).is_ready, 200)
	var at: Vector2 = adrian.global_position
	_f.enemy_hit(Rect2(at.x - 10, at.y - 30, 20, 40), 5)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	await _f.tap(&"dash")
	await _f.frames(12)
	assert_int(_veils.size()).is_equal(1)
	assert_array(refused).is_equal([AbilityStatus.REASON_BLOCKED, AbilityStatus.REASON_COOLDOWN,
			AbilityStatus.REASON_BUSY])


func test_it_reports_its_status_to_the_ability_bar() -> void:
	var adrian := _player()
	var veil := _veil(adrian)
	await _f.frames(1)
	assert_bool(veil.is_in_group(AbilityStatus.GROUP)).is_true()
	assert_int(veil.hud_order).is_equal(2)
	var status := veil.get_status()
	assert_str(String(status.id)).is_equal("blood_veil")
	assert_str(String(status.action)).is_equal("dash")
	assert_float(status.cooldown_total).is_equal(2.5)
	assert_bool(status.is_available()).is_true()
	await _f.tap(&"dash")
	assert_bool(veil.get_status().active).is_true()
	await _f.until(_ended(adrian), 30)
	status = veil.get_status()
	assert_str(String(status.unavailable_reason)).is_equal(String(AbilityStatus.REASON_COOLDOWN))
	assert_float(status.cooldown_left).is_greater(2.4)
