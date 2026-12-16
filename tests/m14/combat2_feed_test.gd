extends GdUnitTestSuite
## M14 Addendum 2, F4 (owner: feeding "not satisfying and takes too long"; agent B): one press commits to the feed
## (the grab, the bite, the drink), a hit still interrupts it with no gain, and the restoration shows in the world:
## crimson motes flick from the bite, are drawn into Adrian while he drinks, and converge into him when the drink
## finishes. Since §4C G4 (agent A2) the feed is a 0.85 s drink and a 0.25 s release (the owner: about 1.0-1.2 s,
## "slightly longer ... but not tedious"), and it restores Health only (G3: no Blood meter). Real player scene.
## The G4 additions (the gulps, the pallor, the release pose) are in ability3_feed_test.gd.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")

var _f: Fixtures


func before_test() -> void:
	_f = Fixtures.new(self)


func after_test() -> void:
	_f.clear()
	for child: Node in get_children():
		if child is FeedMotes:
			child.free()


## A feeding target at `at` with a figure (`Sprite`) to tint.
func _prey(at: Vector2) -> Feedable:
	var prey := _f.feedable(at)
	var figure := Sprite2D.new()
	figure.name = "Sprite"
	prey.get_parent().add_child(figure)
	return prey


static func _embrace(adrian: Player) -> FeedingEmbrace:
	return adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace


## M14 review: with Adrian's input held (the journal open) and nobody open to feeding, the status is "no target",
## what he finds on closing it; "busy" read as ready on the journal's card. With someone in reach it stays "busy".
func test_held_input_with_nobody_in_reach_reports_no_target_not_busy() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var feeding := adrian.get_node(^"Feeding") as FeedingAbility
	await _f.frames(2)
	adrian.block_input(&"test_journal")
	await _f.frames(FeedingAbility.STATUS_REFRESH_FRAMES + 1)
	assert_str(String(feeding.get_status().unavailable_reason)).is_equal(String(AbilityStatus.REASON_NO_TARGET))
	_prey(Vector2(112, 100))
	await _f.frames(FeedingAbility.STATUS_REFRESH_FRAMES + 1)
	assert_str(String(feeding.get_status().unavailable_reason)).is_equal(String(AbilityStatus.REASON_BUSY))
	adrian.unblock_input(&"test_journal")


func test_press_to_control_is_about_1_1_s_within_0_9_to_1_3_s() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	_prey(Vector2(112, 100))
	await _f.frames(2)
	Input.action_press(&"feed")
	var pressed: int = Engine.get_physics_frames()
	await _f.frames(2)
	Input.action_release(&"feed")  # a tap
	assert_int(adrian.get_state()).is_equal(Player.State.FEED)
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 150)
	# Control: the first frame movement input steers him again.
	Input.action_press(&"move_down")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.MOVE, 10)
	Input.action_release(&"move_down")
	var seconds: float = (Engine.get_physics_frames() - pressed) / float(Engine.physics_ticks_per_second)
	print("COMBAT2_FEED press-to-control %.3f s" % seconds)
	assert_float(seconds).override_failure_message("press to control %.3f s" % seconds).is_between(0.9, 1.3)


func test_a_tap_completes_and_restores_the_targets_health() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var prey := _prey(Vector2(112, 100))
	prey.health_gain = 30
	var gains: Array[int] = []
	(adrian.get_node(^"Feeding") as FeedingAbility).finished.connect(
			func(_t: Feedable, health: int) -> void: gains.append(health))
	adrian.get_health().take_damage(DamageInfo.make(50, Vector2.LEFT, 0.0, DamageInfo.ENEMY_MELEE))
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.IDLE, 30)
	await _f.tap(&"feed")
	await _f.until(func() -> bool: return prey.was_fed(), 60)
	assert_array(gains).is_equal([30])
	assert_int(adrian.get_health().current).is_equal(80)


## M14 QA (S4): F pressed during the last swing of a combo is kept and taken when the swing ends, not lost.
func test_a_feed_pressed_during_a_swing_starts_when_the_swing_ends() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	_prey(Vector2(112, 100))
	await _f.frames(2)
	await _f.tap(&"attack")
	assert_int(adrian.get_state()).is_equal(Player.State.ATTACK)
	await _f.tap(&"feed")
	assert_int(adrian.get_state()).is_equal(Player.State.ATTACK)
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.ATTACK, 60)
	await _f.frames(2)
	assert_int(adrian.get_state()).is_equal(Player.State.FEED)


func test_he_is_exposed_and_a_hit_interrupts_with_no_gain_and_stops_the_motes() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var prey := _prey(Vector2(112, 100))
	var embrace := _embrace(adrian)
	await _f.frames(2)
	await _f.tap(&"feed")
	await _f.until(func() -> bool: return embrace.get_motes() != null and embrace.get_motes().is_streaming(), 20)
	var motes := embrace.get_motes()
	assert_bool(adrian.get_health().is_invulnerable()).override_failure_message("exposed while feeding").is_false()
	_f.enemy_hit(Rect2(94, 80, 12, 24), 15, Vector2.LEFT)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	assert_bool(prey.is_being_fed()).is_false()
	assert_bool(prey.was_fed()).is_false()
	assert_int(adrian.get_health().current).override_failure_message("no gain: only the hit").is_equal(100 - 15)
	assert_bool(embrace.is_embracing()).is_false()
	assert_bool(motes.is_streaming()).override_failure_message("the stream outlived the feed").is_false()
	var sent: int = motes.emitted()
	var motes_id: int = motes.get_instance_id()
	await _f.frames(5)
	if is_instance_id_valid(motes_id):
		assert_int(motes.emitted()).is_equal(sent)
	await _f.until(func() -> bool: return not is_instance_id_valid(motes_id), 30)
	assert_bool(is_instance_id_valid(motes_id)).override_failure_message("the motes never cleared").is_false()


func test_the_bite_the_drink_and_the_gain_show_as_crimson_motes_drawn_into_adrian() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var prey := _prey(Vector2(116, 100))
	var embrace := _embrace(adrian)
	await _f.frames(2)
	await _f.tap(&"feed")
	var motes := embrace.get_motes()
	assert_object(motes).is_not_null()
	assert_int(motes.live_count()).override_failure_message("motes before the bite").is_equal(0)
	await _f.until(func() -> bool: return embrace.is_flashing(), 10)
	await _f.frames(1)
	assert_int(motes.live_count()).override_failure_message("no bite flecks").is_greater_equal(FeedMotes.BITE_FLECKS)
	# The drink: each mote travels from the neck toward Adrian's chest; whole pixels, palette colours.
	var chest: Vector2 = (adrian.get_node(^"Sprite") as Node2D).global_position + FeedMotes.CHEST
	var neck: Vector2 = prey.global_position + FeedMotes.NECK
	var closest: float = INF
	while prey.is_being_fed():
		for at: Vector2 in motes.drawn_positions():
			assert_object(at).is_equal(at.floor())
			closest = minf(closest, at.distance_to(chest))
		await _f.frames(1)
	assert_int(motes.emitted()).override_failure_message("no drink stream").is_greater_equal(6)
	assert_float(closest).override_failure_message("motes never reached his chest").is_less(3.0)
	assert_float(closest).is_less(neck.distance_to(chest))
	# The gain: a ring converges into his chest after the drink, during the release (G4).
	assert_bool(motes.is_streaming()).is_false()
	await _f.frames(1)
	assert_int(motes.live_count()).override_failure_message("no gain ring").is_greater_equal(FeedMotes.GATHER_COUNT)
	assert_bool(embrace.is_releasing()).is_true()
	var motes_id: int = motes.get_instance_id()
	await _f.until(func() -> bool: return not is_instance_id_valid(motes_id), 40)
	assert_bool(is_instance_id_valid(motes_id)).override_failure_message("motes left behind").is_false()


func test_the_grab_is_a_snap_and_the_pose_frame_rule() -> void:
	assert_float(FeedingEmbrace.DRAW_IN_SECONDS).is_less_equal(0.1)
	assert_int(FeedingEmbrace.pose_frame(0.0, 3)).is_equal(FeedingEmbrace.GRAB_FRAME)
	assert_int(FeedingEmbrace.pose_frame(0.06, 3)).is_equal(FeedingEmbrace.LEAN_FRAME)
	assert_int(FeedingEmbrace.pose_frame(0.08, 3)).is_equal(FeedingEmbrace.BITE_FRAME)
	assert_int(FeedingEmbrace.pose_frame(0.0, 2)).override_failure_message("a sheet without the grab leans") \
			.is_equal(FeedingEmbrace.LEAN_FRAME)
	var frames := load("res://actors/player/adrian_frames.tres") as SpriteFrames
	for row: String in ["down", "up", "right"]:
		assert_int(frames.get_frame_count(StringName("feed_" + row))).is_equal(5)  # G4: the gulp and the release
