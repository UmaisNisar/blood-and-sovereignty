extends GdUnitTestSuite
## Feeding's M14 improvements (plan §4A, E12) with the real player and real physics: what it gives is the target's
## own (per enemy type; since §4C G3 Health only, there is no Blood meter), it pays once (a fed target can never be fed again, whatever its owner sets), Adrian is
## vulnerable through the feed (a hit hurts and cancels it), the feeding pose (since M14 F4: grab, lean, bite), and its
## AbilityStatus (available only while an enemy is open; refused `no_target`, or `busy` while hurt).

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")

var _f: Fixtures
var _refused: Array[StringName] = []
var _gains: Array[int] = []


func before_test() -> void:
	_f = Fixtures.new(self)
	_refused.clear()
	_gains.clear()


func after_test() -> void:
	_f.clear()


func test_what_it_gives_is_the_targets_own() -> void:
	var adrian := _player()
	var prey := _f.feedable(Vector2(112, 100))
	prey.health_gain = 20
	adrian.get_health().debug_set_current(60)
	await _f.frames(2)
	await _hold_feed(adrian)
	assert_array(_gains).is_equal([20])
	assert_int(adrian.get_health().current).is_equal(80)


func test_it_pays_once_even_if_the_owner_offers_the_target_again() -> void:
	var adrian := _player()
	var prey := _f.feedable(Vector2(112, 100))
	adrian.get_health().debug_set_current(10)
	await _f.frames(2)
	await _hold_feed(adrian)
	assert_bool(prey.was_fed()).is_true()
	prey.available = true  # a careless owner, or a grasp staggering it again
	assert_bool(prey.can_feed()).is_false()
	assert_bool(prey.begin(adrian)).is_false()
	await _f.frames(2)
	await _hold_feed(adrian)
	assert_array(_gains).is_equal([25])  # the default health_gain, once
	assert_int(adrian.get_health().current).is_equal(35)
	assert_array(_refused).is_equal([AbilityStatus.REASON_NO_TARGET])


func test_he_is_vulnerable_while_feeding_a_hit_hurts_and_cancels_it() -> void:
	var adrian := _player()
	var prey := _f.feedable(Vector2(112, 100))
	await _f.frames(2)
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 10)
	assert_bool(adrian.get_health().is_invulnerable()).is_false()
	await _f.frames(10)
	_f.enemy_hit(Rect2(90, 80, 20, 24), 15)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	Input.action_release(&"feed")
	assert_int(adrian.get_health().current).is_equal(85)
	assert_bool(prey.is_being_fed()).is_false()
	assert_bool(prey.was_fed()).is_false()
	assert_array(_gains).is_empty()


func test_the_feeding_pose_grabs_leans_in_then_bites() -> void:
	var adrian := _player()
	_f.feedable(Vector2(112, 100))
	await _f.frames(2)
	var sprite := adrian.get_node(^"Sprite") as AnimatedSprite2D
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 10)
	await _f.frames(1)
	assert_str(String(sprite.animation)).is_equal("feed_right")
	var shown: Array[int] = [sprite.frame]
	for i: int in 12:
		await _f.frames(1)
		if sprite.frame != shown.back():
			shown.append(sprite.frame)
	assert_array(shown).is_equal([FeedingEmbrace.GRAB_FRAME, FeedingEmbrace.LEAN_FRAME, FeedingEmbrace.BITE_FRAME])
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 90)
	Input.action_release(&"feed")
	await _f.frames(1)
	assert_str(String(sprite.animation)).is_equal("idle_right")


func test_its_status_is_available_only_while_an_enemy_is_open() -> void:
	var adrian := _player()
	var feeding := adrian.get_node(^"Feeding") as FeedingAbility
	await _f.frames(2)
	assert_int(feeding.hud_order).is_equal(0)
	assert_str(String(feeding.get_status().unavailable_reason)).is_equal(String(AbilityStatus.REASON_NO_TARGET))
	assert_str(feeding.get_status().summary).contains("open enemy")
	var prey := _f.feedable(Vector2(112, 100), false)
	await _f.frames(1)
	assert_str(String(feeding.get_status().unavailable_reason)).is_equal(String(AbilityStatus.REASON_NO_TARGET))
	prey.available = true
	await _f.frames(7)  # the status rescans at 10 Hz
	assert_str(String(feeding.get_status().unavailable_reason)).is_equal(String(AbilityStatus.REASON_NONE))
	adrian.block_input(&"test")
	assert_str(String(feeding.get_status().unavailable_reason)).is_equal(String(AbilityStatus.REASON_BUSY))
	adrian.unblock_input(&"test")
	# A press while hurt: busy.
	_f.enemy_hit(Rect2(90, 80, 20, 24), 5)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	await _f.tap(&"feed")
	assert_array(_refused).is_equal([AbilityStatus.REASON_BUSY])


# --- Helpers ----------------------------------------------------------------------------------------------

func _player() -> Player:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var feeding := adrian.get_node(^"Feeding") as FeedingAbility
	feeding.use_refused.connect(func(reason: StringName) -> void: _refused.append(reason))
	feeding.finished.connect(func(_t: Feedable, health: int) -> void: _gains.append(health))
	return adrian


## Holds `feed` until the hold ends (finished or refused), then lets go.
func _hold_feed(adrian: Player) -> void:
	Input.action_press(&"feed")
	await _f.frames(3)
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 90)
	Input.action_release(&"feed")
	await _f.frames(2)
