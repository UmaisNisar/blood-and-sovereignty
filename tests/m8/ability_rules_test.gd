extends GdUnitTestSuite
## The abilities' pure rules (M8 plan D6): cooldowns, the destination rule with walls, enemies and edges (Shadow
## Step's in M8, Blood Veil's since M14: BloodVeilRules, unchanged), and Enhanced Senses' Blood drain
## arithmetic. No nodes.

const EPS := 0.0001


# --- Cooldown ----------------------------------------------------------------------------------------------

func test_a_cooldown_is_ready_until_started_and_again_once_its_time_is_up() -> void:
	var cooldown := AbilityCooldown.new(0.4)
	assert_bool(cooldown.is_ready()).is_true()
	cooldown.start()
	assert_bool(cooldown.is_ready()).is_false()
	cooldown.tick(0.39)
	assert_bool(cooldown.is_ready()).is_false()
	assert_float(cooldown.remaining()).is_equal_approx(0.01, EPS)
	cooldown.tick(0.02)
	assert_bool(cooldown.is_ready()).is_true()
	assert_float(cooldown.remaining()).is_equal(0.0)


func test_clearing_a_cooldown_makes_it_ready() -> void:
	var cooldown := AbilityCooldown.new(1.0)
	cooldown.start()
	cooldown.clear()
	assert_bool(cooldown.is_ready()).is_true()


# --- Blood Veil destination (M8: Shadow Step) --------------------------------------------------------------

func test_open_floor_steps_the_full_distance() -> void:
	var spot := BloodVeilRules.destination(Vector2(10, 10), Vector2.RIGHT, 48.0, 4.0, _free_everywhere)
	assert_vector(spot).is_equal(Vector2(58, 10))


func test_a_wall_shortens_the_step_to_the_free_floor() -> void:
	# The cast against walls says 20.6 px are free: the step ends on the last whole pixel before it.
	var spot := BloodVeilRules.destination(Vector2(10, 10), Vector2.RIGHT, 20.6, 4.0, _free_everywhere)
	assert_vector(spot).is_equal(Vector2(30, 10))


func test_an_enemy_at_the_end_steps_back_to_the_nearest_free_spot() -> void:
	# An enemy body covers x 50 to 60 at the end of the path: the nearest free spot short of it is x 49.
	var is_free := func(spot: Vector2) -> bool: return spot.x < 50.0 or spot.x > 60.0
	var spot := BloodVeilRules.destination(Vector2(10, 10), Vector2.RIGHT, 48.0, 4.0, is_free)
	assert_vector(spot).is_equal(Vector2(49, 10))


func test_an_enemy_on_the_path_is_passed_through() -> void:
	# Something covers x 20 to 40 halfway along: the step goes through it to the end.
	var is_free := func(spot: Vector2) -> bool: return spot.x < 20.0 or spot.x > 40.0
	var spot := BloodVeilRules.destination(Vector2(10, 10), Vector2.RIGHT, 48.0, 4.0, is_free)
	assert_vector(spot).is_equal(Vector2(58, 10))


func test_no_free_spot_beyond_the_minimum_means_no_step() -> void:
	var is_free := func(spot: Vector2) -> bool: return spot.x < 13.0
	var spot := BloodVeilRules.destination(Vector2(10, 10), Vector2.RIGHT, 48.0, 4.0, is_free)
	assert_bool(BloodVeilRules.has_destination(spot)).is_false()


func test_a_wall_closer_than_the_minimum_means_no_step() -> void:
	var spot := BloodVeilRules.destination(Vector2(10, 10), Vector2.UP, 3.5, 4.0, _free_everywhere)
	assert_bool(BloodVeilRules.has_destination(spot)).is_false()
	assert_bool(BloodVeilRules.has_destination(Vector2(1, 2))).is_true()


func test_the_destination_is_on_whole_pixels_from_a_fractional_start() -> void:
	var diagonal := Vector2(1, -1).normalized()
	var spot := BloodVeilRules.destination(Vector2(10.3, 20.6), diagonal, 48.0, 4.0, _free_everywhere)
	assert_vector(spot).is_equal(spot.floor())
	assert_float(spot.distance_to(Vector2(10.3, 20.6))).is_between(46.5, 48.8)


func test_whole_pixels_rounds_halves_up_like_the_camera() -> void:
	assert_vector(BloodVeilRules.whole_pixels(Vector2(2.5, -2.5))).is_equal(Vector2(3, -2))
	assert_vector(BloodVeilRules.whole_pixels(Vector2(2.49, -2.51))).is_equal(Vector2(2, -3))


func test_no_aim_means_no_step() -> void:
	var spot := BloodVeilRules.destination(Vector2.ZERO, Vector2.ZERO, 48.0, 4.0, _free_everywhere)
	assert_bool(BloodVeilRules.has_destination(spot)).is_false()


# --- Senses drain ------------------------------------------------------------------------------------------

func _free_everywhere(_spot: Vector2) -> bool:
	return true
