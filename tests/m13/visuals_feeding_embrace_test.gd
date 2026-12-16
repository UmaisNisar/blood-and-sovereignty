extends GdUnitTestSuite
## How feeding looks (M13 plan H6, owner decision Q-37): with the real player scene and a real Feedable, the
## embrace starts with the feeding (Adrian's sprite draws in toward the target in whole pixels; his body stays
## put), the target's figure flashes Crimson 5 briefly once he is close, and everything is back as it was the
## moment the feeding finishes or is cancelled (cut off mid-flash; since M14 F4 a release no longer cancels it, a hit
## does). A fed enemy lies down with no new nodes (no blood pool). Feeding's timing and gains are feed_test's (M8;
## M14 F4 made it a 0.6 s press; §4C G4 a 0.85 s drink and a 0.25 s release) and the F4 grab, motes and timing are tests/m14/combat2_feed_test's. No fixed sleeps.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")
const BRAWLER: PackedScene = preload("res://actors/enemies/brawler.tscn")

var _f: Fixtures


func before_test() -> void:
	_f = Fixtures.new(self)


func after_test() -> void:
	_f.clear()


## A feeding target at `at` with a figure (`Sprite`) to tint.
func _prey(at: Vector2) -> Feedable:
	var prey := _f.feedable(at)
	var figure := Sprite2D.new()
	figure.name = "Sprite"
	prey.get_parent().add_child(figure)
	return prey


static func _embrace(adrian: Player) -> FeedingEmbrace:
	return adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace


static func _sprite(adrian: Player) -> Node2D:
	return adrian.get_node(^"Sprite") as Node2D


func test_the_embrace_and_flash_start_with_the_feed_and_end_when_it_finishes() -> void:
	var adrian := _f.player()
	var prey := _prey(Vector2(116, 100))
	var figure := prey.get_parent().get_node(^"Sprite") as Sprite2D
	var embrace := _embrace(adrian)
	assert_bool(embrace.is_embracing()).is_false()
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 5)
	assert_bool(embrace.is_embracing()).override_failure_message("the embrace starts with the feed").is_true()
	var flashed: Array[bool] = [false]
	var tints: Array[Color] = []
	while prey.is_being_fed():
		await get_tree().physics_frame
		if embrace.is_flashing():
			flashed[0] = true
			tints.append(figure.self_modulate)
		if embrace.is_embracing():
			var drawn := _sprite(adrian).position
			assert_object(drawn).override_failure_message("whole pixels: %s" % drawn) \
					.is_equal(Vector2(floorf(drawn.x), floorf(drawn.y)))
			assert_float(drawn.y).is_equal(0.0)
			assert_float(drawn.x).is_between(0.0, 10.0)
	assert_bool(flashed[0]).override_failure_message("no blood flash").is_true()
	assert_object(tints[0]).is_equal(FeedingEmbrace.FLASH_TINT)
	assert_int(tints.size()).override_failure_message("a brief flash, %d frames" % tints.size()).is_between(5, 7)  # 0.1 s at 60 fps
	assert_bool(prey.was_fed()).override_failure_message("the feed finished").is_true()
	assert_object(figure.self_modulate).override_failure_message("the target's look is back").is_equal(Color.WHITE)
	# G4: the release (he lets go, back onto his feet), then the embrace ends with the feed.
	assert_bool(embrace.is_releasing()).is_true()
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 30)
	assert_bool(embrace.is_embracing()).override_failure_message("the embrace ends with the feed").is_false()
	assert_object(_sprite(adrian).position).is_equal(Vector2.ZERO)
	assert_object(figure.self_modulate).is_equal(Color.WHITE)
	assert_object(adrian.position).override_failure_message("his body never moves").is_equal(Vector2(100, 100))


func test_mid_feed_the_figure_stands_close_to_the_target() -> void:
	var adrian := _f.player()
	_prey(Vector2(116, 100))
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 5)
	await _f.frames(20)
	var sprite_feet: Vector2 = _sprite(adrian).global_position
	assert_float(sprite_feet.distance_to(Vector2(116, 100))).is_equal_approx(FeedingEmbrace.EMBRACE_GAP, 0.51)
	assert_object(adrian.position).is_equal(Vector2(100, 100))


func test_a_cancelled_feed_ends_the_embrace_even_mid_flash() -> void:
	var adrian := _f.player()
	var prey := _prey(Vector2(116, 100))
	var figure := prey.get_parent().get_node(^"Sprite") as Sprite2D
	var embrace := _embrace(adrian)
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return embrace.is_flashing(), 30)
	assert_bool(embrace.is_flashing()).is_true()
	assert_object(figure.self_modulate).is_equal(FeedingEmbrace.FLASH_TINT)
	_f.enemy_hit(Rect2(94, 80, 12, 24), 15, Vector2.LEFT)  # M14 F4: a hit cancels it (a release no longer does)
	await _f.until(func() -> bool: return not prey.is_being_fed(), 5)
	assert_bool(prey.is_being_fed()).is_false()
	assert_bool(embrace.is_embracing()).is_false()
	assert_bool(embrace.is_flashing()).is_false()
	assert_object(figure.self_modulate).is_equal(Color.WHITE)
	assert_object(_sprite(adrian).position).is_equal(Vector2.ZERO)
	assert_bool(prey.was_fed()).override_failure_message("no gain on a cancel").is_false()


func test_a_hit_cancelling_the_feed_ends_the_embrace() -> void:
	var adrian := _f.player()
	_prey(Vector2(116, 100))
	var embrace := _embrace(adrian)
	Input.action_press(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.FEED, 5)
	await _f.frames(5)
	_f.enemy_hit(Rect2(94, 80, 12, 24), 15, Vector2.LEFT)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	assert_bool(embrace.is_embracing()).is_false()
	assert_object(_sprite(adrian).position).is_equal(Vector2.ZERO)


func test_a_fed_enemy_lies_down_with_no_new_nodes() -> void:
	var adrian := _f.player(Vector2(100, 100))
	var enemy := BRAWLER.instantiate() as Enemy
	enemy.position = Vector2(400, 100)  # out of aggro range: unaware, so feedable
	add_child(enemy)
	var children_before: int = enemy.get_child_count()
	var feedable := enemy.get_feedable()
	await _f.until(func() -> bool: return feedable.available, 10)
	assert_bool(feedable.begin(adrian)).is_true()
	var embrace := _embrace(adrian)
	embrace.begin(_sprite(adrian), feedable)
	await _f.until(func() -> bool: return embrace.is_flashing(), 30)
	assert_object(enemy.get_sprite().self_modulate).override_failure_message("the enemy's figure flashes") 			.is_equal(FeedingEmbrace.FLASH_TINT)
	assert_bool(feedable.finish()).is_true()
	assert_bool(enemy.is_defeated()).is_true()
	# M14 §4G F1: a feed's victim sags where it stood, then lies (EnemyFallLook DRAIN).
	await _f.until(func() -> bool: return not enemy.get_visuals().is_falling(), 60)
	var looks := EnemyLook.textures(enemy.head_colour, enemy.body_colour, enemy.hand_colour)
	# QA S3: the lying figure in the pale drained palette (EnemyFallLook.drained_image).
	assert_bool(enemy.get_visuals().is_drained_look()).is_true()
	assert_object(enemy.get_sprite().texture.get_image().get_data()).is_equal(
			EnemyFallLook.drained_image(looks[EnemyLook.DEFEATED].get_image()).get_data())
	assert_object(enemy.get_sprite().self_modulate).override_failure_message("the flash is gone").is_equal(Color.WHITE)
	assert_int(enemy.get_child_count()).override_failure_message("nothing added: no blood pool").is_equal(children_before)
	await _f.until(func() -> bool: return not embrace.is_embracing(), 30)  # G4: the release, then it ends
	assert_bool(embrace.is_embracing()).is_false()
	assert_object(_sprite(adrian).position).is_equal(Vector2.ZERO)
	enemy.free()
