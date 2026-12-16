extends GdUnitTestSuite
## Blood Veil's pure rules (M14 plan E1): the travel's time and easing, the cooldown from the reform, the input
## buffer that keeps a press only briefly (so it can't be spammed or fire late), cancelling, and which veil frame
## shows when. No nodes. The
## destination rule (through enemies, never walls) is tests/m8/ability_rules_test.gd's, unchanged from M8.

const STEP := 1.0 / 60.0
const EPS := 0.0001
const FROM := Vector2(100, 100)
const TO := Vector2(172, 100)


func _rules() -> BloodVeilRules:
	return BloodVeilRules.new()


## Steps a started travel at `delta` until it ends: [the last position, the steps taken].
func _travel(rules: BloodVeilRules, delta: float) -> Array:
	var at := FROM
	var steps: int = 0
	while rules.is_travelling() and steps < 1000:
		at = rules.step(delta)
		steps += 1
	return [at, steps]


func test_the_defaults_are_the_plans_starting_values() -> void:
	var rules := _rules()
	assert_float(rules.duration).is_equal(0.3)  # M14 §4C G4: mist that glides and re-forms (it was 0.22)
	assert_float(rules.cooldown.seconds).is_equal(2.5)
	assert_float(rules.buffer_seconds).is_equal(0.15)
	var veil := BloodVeil.new()
	assert_float(veil.distance).is_equal(72.0)
	assert_float(veil.cooldown_seconds).is_equal(2.5)  # M14 F2 (it was 1.6)
	veil.free()


func test_a_full_veil_takes_its_duration_and_ends_exactly_on_the_destination() -> void:
	var rules := _rules()
	rules.press()
	assert_bool(rules.start(FROM, TO, 72.0)).is_true()
	assert_bool(rules.is_pressed()).override_failure_message("the press is used up").is_false()
	var result := _travel(rules, STEP)
	assert_vector(result[0] as Vector2).is_equal(TO)
	assert_int(result[1] as int).is_equal(18)  # 0.3 s at 60 fps
	assert_bool(rules.is_travelling()).is_false()


func test_it_is_frame_rate_independent() -> void:
	var rules := _rules()
	rules.start(FROM, TO, 72.0)
	var result := _travel(rules, STEP / 4.0)
	assert_vector(result[0] as Vector2).is_equal(TO)
	assert_int(result[1] as int).is_equal(72)  # 0.3 s at 240 fps


func test_it_eases_out_most_of_the_way_early() -> void:
	var rules := _rules()
	rules.start(FROM, TO, 72.0)
	var at := FROM
	for i: int in 6:  # 0.1 s, a third of the time
		at = rules.step(STEP)
	assert_float(at.x - FROM.x).override_failure_message("covered %s px" % (at.x - FROM.x)).is_greater(36.0)
	assert_float(BloodVeilRules.ease_out(0.0)).is_equal(0.0)
	assert_float(BloodVeilRules.ease_out(1.0)).is_equal(1.0)
	assert_float(BloodVeilRules.ease_out(0.5)).is_equal_approx(0.75, EPS)


func test_a_shorter_veil_is_quicker_but_never_under_the_minimum() -> void:
	var rules := _rules()
	rules.start(FROM, FROM + Vector2(36, 0), 72.0)
	assert_float(rules.travel_seconds()).is_equal_approx(0.15, EPS)
	rules.cancel()
	rules.cooldown.clear()
	rules.start(FROM, FROM + Vector2(8, 0), 72.0)
	assert_float(rules.travel_seconds()).is_equal_approx(0.1, EPS)


func test_the_cooldown_starts_at_the_reform_and_blocks_a_new_veil_until_it_ends() -> void:
	var rules := _rules()
	rules.start(FROM, TO, 72.0)
	assert_bool(rules.start(FROM, TO, 72.0)).override_failure_message("already travelling").is_false()
	rules.tick(5.0)  # no countdown while travelling
	assert_bool(rules.cooldown.is_ready()).is_true()
	_travel(rules, STEP)
	assert_float(rules.cooldown.remaining()).is_equal_approx(2.5, EPS)
	rules.tick(2.49)
	assert_bool(rules.start(TO, FROM, 72.0)).is_false()
	rules.tick(0.02)
	assert_bool(rules.start(TO, FROM, 72.0)).is_true()


func test_a_press_is_kept_only_for_the_buffer() -> void:
	var rules := _rules()
	rules.press()
	rules.tick(0.14)
	assert_bool(rules.is_pressed()).is_true()
	rules.tick(0.02)
	assert_bool(rules.is_pressed()).override_failure_message("a press kept past the buffer").is_false()


func test_a_press_just_before_the_cooldown_ends_still_veils_and_mashing_does_not_queue() -> void:
	var rules := _rules()
	rules.start(FROM, TO, 72.0)
	_travel(rules, STEP)
	var veils: int = 0
	var t: float = 0.0
	# Pressing every 4 frames for 3 s after a veil: one more veil, the frame the cooldown ends.
	while t < 3.0:
		if roundi(t / STEP) % 4 == 0:
			rules.press()
		if rules.is_pressed() and rules.start(TO, FROM, 72.0):
			veils += 1
			assert_float(t).override_failure_message("veiled %.3f s into the cooldown" % t).is_between(2.49, 2.52)
			_travel(rules, STEP)
		rules.tick(STEP)
		t += STEP
	assert_int(veils).is_equal(1)


func test_cancelling_stops_the_travel_and_starts_the_cooldown() -> void:
	var rules := _rules()
	rules.press()
	rules.start(FROM, TO, 72.0)
	rules.step(STEP)
	rules.press()
	rules.cancel()
	assert_bool(rules.is_travelling()).is_false()
	assert_bool(rules.is_pressed()).override_failure_message("a cancel keeps no press").is_false()
	assert_float(rules.cooldown.remaining()).is_equal_approx(2.5, EPS)


func test_no_destination_or_no_distance_means_no_veil() -> void:
	var rules := _rules()
	assert_bool(rules.start(FROM, BloodVeilRules.NONE, 72.0)).is_false()
	assert_bool(rules.start(FROM, FROM, 72.0)).is_false()
	assert_bool(rules.cooldown.is_ready()).override_failure_message("a refused veil starts no cooldown").is_true()


func test_the_figure_dissolves_boils_as_a_cloud_and_reforms_whole_by_the_end() -> void:
	assert_array(BloodVeil.figure_frame(0.0, 0.0)).is_equal(["d", 0])
	assert_array(BloodVeil.figure_frame(0.15, 0.0)).is_equal(["d", 2])
	assert_array(BloodVeil.figure_frame(0.4, 0.0)).is_equal(["d", 4])  # the cloud...
	assert_array(BloodVeil.figure_frame(0.4, 1.0 / BloodVeil.CLOUD_FPS)).is_equal(["r", 0])  # ...boiling
	assert_array(BloodVeil.figure_frame(0.6, 0.0)).is_equal(["r", 1])
	assert_array(BloodVeil.figure_frame(0.95, 0.0)).is_equal(["r", 4])
	assert_array(BloodVeil.figure_frame(1.0, 0.0)).is_equal(["r", 4])
