extends GdUnitTestSuite
## Adrian's pure combat rules (M8 plan D5): the 8-way aim, the 3-hit combo's timing, buffering and reset,
## and (M8) the dash's distance, duration and cooldown, which moved with Blood Veil to tests/m14 in M14. No nodes.

const STEP := 1.0 / 60.0
const EPS := 0.0001


# --- Aim --------------------------------------------------------------------------------------------------

func test_aim_without_input_is_the_facing() -> void:
	assert_vector(PlayerAim.aim_for(Vector2.ZERO, Vector2i.LEFT)).is_equal(Vector2.LEFT)
	assert_vector(PlayerAim.aim_for(Vector2.ZERO, Vector2i.UP)).is_equal(Vector2.UP)


func test_aim_snaps_held_input_to_eight_exact_directions() -> void:
	var diagonal := Vector2(1, 1).normalized()
	assert_vector(PlayerAim.aim_for(Vector2(0.9, 0.1), Vector2i.DOWN)).is_equal(Vector2.RIGHT)
	assert_vector(PlayerAim.aim_for(Vector2(0.5, 0.45), Vector2i.DOWN)).is_equal_approx(diagonal, Vector2(EPS, EPS))
	assert_vector(PlayerAim.aim_for(Vector2(-0.3, -0.3), Vector2i.DOWN)).is_equal_approx(-diagonal, Vector2(EPS, EPS))
	assert_vector(PlayerAim.aim_for(Vector2(0.05, -0.6), Vector2i.DOWN)).is_equal(Vector2.UP)
	# Short input counts as a direction too: the length doesn't matter, only the angle.
	assert_vector(PlayerAim.aim_for(Vector2(-0.01, 0.0), Vector2i.RIGHT)).is_equal(Vector2.LEFT)


func test_every_aim_is_a_unit_vector_in_one_of_eight_directions() -> void:
	for degrees: int in range(0, 360, 5):
		var aim := PlayerAim.aim_for(Vector2.from_angle(deg_to_rad(degrees)), Vector2i.DOWN)
		assert_float(aim.length()).is_equal_approx(1.0, EPS)
		var octant: float = aim.angle() / (PI / 4.0)
		assert_float(absf(octant - roundf(octant))).is_less(EPS)


# --- Combo -------------------------------------------------------------------------------------------------

func test_the_combo_is_three_steps_of_ten_ten_and_a_heavy_twenty() -> void:
	var combo := MeleeCombo.new()
	var damages: Array[int] = []
	var heavy: Array[bool] = []
	for i: int in 3:
		assert_bool(combo.press()).is_true()
		damages.append(combo.damage())
		heavy.append(combo.is_heavy())
		_run(combo, MeleeCombo.swing_seconds(combo.step) + 0.01)
	assert_array(damages).is_equal([10, 10, 20])
	assert_array(heavy).is_equal([false, false, true])


func test_a_press_after_the_third_starts_a_new_chain() -> void:
	var combo := MeleeCombo.new()
	for i: int in 3:
		combo.press()
		_run(combo, MeleeCombo.swing_seconds(combo.step) + 0.01)
	combo.press()
	assert_int(combo.step).is_equal(1)


func test_the_chain_resets_after_point_four_seconds_without_a_press() -> void:
	var combo := MeleeCombo.new()
	combo.press()
	_run(combo, MeleeCombo.swing_seconds(1) + 0.38)
	combo.press()
	assert_int(combo.step).is_equal(2)
	_run(combo, MeleeCombo.swing_seconds(2) + 0.42)
	assert_int(combo.step).is_equal(0)
	combo.press()
	assert_int(combo.step).is_equal(1)


func test_a_press_during_a_swing_is_buffered_and_starts_the_next_at_once() -> void:
	var combo := MeleeCombo.new()
	combo.press()
	_run(combo, MeleeCombo.swing_seconds(1) - 0.1)
	assert_bool(combo.press()).is_false()  # buffered, not started
	assert_int(combo.step).is_equal(1)
	var started := _run(combo, 0.12)
	assert_bool(started).is_true()
	assert_int(combo.step).is_equal(2)
	assert_bool(combo.is_swinging()).is_true()


func test_a_buffered_press_expires_after_a_quarter_second() -> void:
	var combo := MeleeCombo.new()
	combo.press()
	_run(combo, 0.01)
	combo.press()  # more than 0.25 s before the swing ends (it lasts 0.28 s)
	_run(combo, MeleeCombo.swing_seconds(1))
	assert_bool(combo.is_swinging()).is_false()
	assert_int(combo.step).is_equal(1)


func test_the_hit_is_active_only_in_its_window() -> void:
	var combo := MeleeCombo.new()
	combo.press()
	var active_frames: int = 0
	var first_active: int = -1
	for frame: int in 30:
		combo.tick(STEP)
		if combo.is_hit_active():
			active_frames += 1
			first_active = frame if first_active < 0 else first_active
	# 0.05 s of startup, then 0.1 s active, at 60 fps (a frame either way for float rounding at the edges).
	assert_int(first_active).is_between(2, 3)
	assert_int(active_frames).is_between(5, 7)


func test_cancel_stops_the_swing_and_resets_the_chain() -> void:
	var combo := MeleeCombo.new()
	combo.press()
	combo.tick(0.07)
	combo.cancel()
	assert_bool(combo.is_swinging()).is_false()
	assert_bool(combo.is_hit_active()).is_false()
	combo.press()
	assert_int(combo.step).is_equal(1)


func test_each_swing_gets_a_new_number() -> void:
	var combo := MeleeCombo.new()
	combo.press()
	var first := combo.swings
	_run(combo, MeleeCombo.swing_seconds(1) + 0.01)
	combo.press()
	assert_int(combo.swings).is_equal(first + 1)


# The M8 dash's rules (DashRules) were replaced by Blood Veil's in M14 (plan E1):
# tests/m14/combat_veil_rules_test.gd.


## Ticks `combo` in 1/60 s steps for `seconds`. True when a buffered press started a swing on the way.
func _run(combo: MeleeCombo, seconds: float) -> bool:
	var started: bool = false
	var left: float = seconds
	while left > 0.0:
		var delta: float = minf(STEP, left)
		started = combo.tick(delta) or started
		left -= delta
	return started
