extends GdUnitTestSuite
## Feeding (M8 plan D7): the pure target rule, and with the real player scene and a real Feedable: since M14 F4
## one press of `feed` near an available target commits to the feed (it was a 0.8 s hold; since M14 §4C G4 a 0.85 s
## drink that finishes it and restores its Health (G3: no Blood meter), then a 0.25 s release in FEED); releasing
## no longer cancels it; a hit, an input block, the target becoming
## unavailable or moving out of reach does; nothing happens without a target.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")

var _f: Fixtures
var _events: Array[String] = []


func before_test() -> void:
	_f = Fixtures.new(self)
	_events.clear()


func after_test() -> void:
	_f.clear()


# --- The target rule ---------------------------------------------------------------------------------------

func test_the_nearest_candidate_within_reach_wins() -> void:
	var feet := Vector2(100, 100)
	var candidates := PackedVector2Array([Vector2(115, 100), Vector2(92, 104), Vector2(100, 130)])
	assert_int(FeedTargeting.pick(feet, candidates)).is_equal(1)


func test_reach_is_20_px_inclusive() -> void:
	var feet := Vector2(0, 0)
	assert_int(FeedTargeting.pick(feet, PackedVector2Array([Vector2(20, 0)]))).is_equal(0)
	assert_int(FeedTargeting.pick(feet, PackedVector2Array([Vector2(20.01, 0)]))).is_equal(-1)
	assert_int(FeedTargeting.pick(feet, PackedVector2Array())).is_equal(-1)


func test_ties_go_to_the_smaller_y_then_the_smaller_x() -> void:
	var feet := Vector2(0, 0)
	assert_int(FeedTargeting.pick(feet, PackedVector2Array([Vector2(0, 10), Vector2(0, -10)]))).is_equal(1)
	assert_int(FeedTargeting.pick(feet, PackedVector2Array([Vector2(10, 0), Vector2(-10, 0)]))).is_equal(1)


# --- Feeding in the scene ----------------------------------------------------------------------------------

func test_a_press_of_feed_finishes_the_drink_after_0_85_s_and_restores_health() -> void:
	var adrian := _f.player()
	var prey := _f.feedable(Vector2(112, 100))
	_watch(prey)
	adrian.get_health().take_damage(DamageInfo.make(40, Vector2.LEFT, 0.0, DamageInfo.ENEMY_MELEE))
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.IDLE, 20)
	Input.action_press(&"move_left")  # Adrian stays still while feeding
	await _f.tap(&"feed")  # a press, not a hold (M14 F4)
	assert_int(adrian.get_state()).is_equal(Player.State.FEED)
	var start := adrian.position
	var frames: int = 0
	while not _events.has("fed") and frames < 120:
		await _f.frames(1)
		frames += 1
	assert_array(_events).is_equal(["started", "fed"])
	assert_int(frames).is_between(48, 53)  # 0.85 s at 60 fps, two of them already run during the tap
	assert_vector(adrian.position).is_equal(start)
	assert_int(adrian.get_health().current).is_equal(85)
	assert_bool(prey.is_in_group(Feedable.GROUP)).is_false()
	assert_int(adrian.get_state()).override_failure_message("the release follows the drink").is_equal(Player.State.FEED)
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 20)
	assert_int(adrian.get_state()).is_not_equal(Player.State.FEED)


func test_releasing_feed_no_longer_cancels_it() -> void:
	var adrian := _f.player()
	var prey := _f.feedable(Vector2(112, 100))
	_watch(prey)
	Input.action_press(&"feed")
	await _f.frames(10)
	Input.action_release(&"feed")
	await _f.until(func() -> bool: return _events.has("fed"), 60)
	assert_array(_events).is_equal(["started", "fed"])
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 20)
	assert_int(adrian.get_state()).is_not_equal(Player.State.FEED)
	assert_bool(prey.can_feed()).is_false()


func test_an_input_block_cancels_feeding_unnoticed_and_a_hit_noticed() -> void:
	# M8 review W1: a menu (any input block) interrupting the hold must not read as the target noticing Adrian;
	# a hit does.
	var adrian := _f.player()
	var prey := _f.feedable(Vector2(112, 100))
	_watch(prey)
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 5)
	adrian.block_input(&"menu_pause")
	assert_array(_events).is_equal(["started", "cancelled"])
	assert_bool(prey.last_cancel_noticed()).is_false()
	adrian.unblock_input(&"menu_pause")
	Input.action_release(&"feed")
	await _f.frames(2)
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 5)
	_f.enemy_hit(Rect2(94, 80, 12, 24), 15, Vector2.LEFT)
	await _f.until(func() -> bool: return _events.size() >= 4, 10)
	assert_array(_events).is_equal(["started", "cancelled", "started", "cancelled"])
	assert_bool(prey.last_cancel_noticed()).is_true()


func test_a_hit_cancels_feeding() -> void:
	var adrian := _f.player()
	var prey := _f.feedable(Vector2(112, 100))
	_watch(prey)
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 5)
	_f.enemy_hit(Rect2(94, 80, 12, 24), 15, Vector2.LEFT)
	await _f.until(func() -> bool: return _events.has("cancelled"), 10)
	assert_array(_events).is_equal(["started", "cancelled"])
	assert_int(adrian.get_state()).is_equal(Player.State.HURT)
	await _f.frames(60)
	assert_array(_events).is_equal(["started", "cancelled"])  # no restart while still held
	assert_int(adrian.get_health().current).override_failure_message("no gain on a cancel").is_equal(85)


func test_the_target_becoming_unavailable_or_out_of_reach_cancels_feeding() -> void:
	var adrian := _f.player()
	for change: String in ["unavailable", "out_of_reach"]:
		var prey := _f.feedable(Vector2(112, 100))
		_events.clear()
		_watch(prey)
		Input.action_press(&"feed")
		await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 5)
		if change == "unavailable":
			prey.available = false
		else:
			(prey.get_parent() as Node2D).position = Vector2(125, 100)
		await _f.frames(2)
		assert_array(_events).override_failure_message(change).is_equal(["started", "cancelled"])
		assert_int(adrian.get_state()).override_failure_message(change).is_not_equal(Player.State.FEED)
		Input.action_release(&"feed")
		prey.get_parent().free()
		await _f.frames(2)


func test_feeding_with_no_available_target_does_nothing() -> void:
	var adrian := _f.player()
	var resting := _f.feedable(Vector2(112, 100), false)
	var far := _f.feedable(Vector2(130, 100))
	_watch(resting)
	_watch(far)
	await _f.tap(&"feed")
	await _f.frames(2)
	assert_array(_events).is_empty()
	assert_int(adrian.get_state()).is_not_equal(Player.State.FEED)


func test_the_nearest_target_is_the_one_fed_on() -> void:
	var adrian := _f.player()
	var near := _f.feedable(Vector2(106, 100))
	var farther := _f.feedable(Vector2(116, 100))
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 5)
	assert_bool(near.is_being_fed()).is_true()
	assert_bool(farther.is_being_fed()).is_false()
	assert_object((adrian.get_node(^"Feeding") as FeedingAbility).get_target()).is_same(near)


func _watch(prey: Feedable) -> void:
	prey.feeding_started.connect(func(_feeder: Node2D) -> void: _events.append("started"))
	prey.feeding_cancelled.connect(func(_feeder: Node2D) -> void: _events.append("cancelled"))
	prey.fed.connect(func(_feeder: Node2D) -> void: _events.append("fed"))
