extends GdUnitTestSuite
## Feeding as redesigned in M14 plan §4C G4 (agent A2; owner: "one button press initiates the action", about
## 1.0-1.2 s, "a satisfying bite, blood effect, sound and recovery feedback", "Adrian should feel vulnerable while
## feeding", "return control cleanly"), with the real player scene and physics, and G3 (Health only):
## - one press: a tap runs the whole feed, holding changes nothing;
## - press to control within 0.9-1.3 s: a 0.85 s drink and a 0.25 s release;
## - the drink has a pulse (gulp frames, the target jolting), the target drains (pallor), the release shows his
##   release pose (eyes lit) while his figure returns to his feet; control comes back on the release's end;
## - a hit in the drink: no gain, the target not fed; a hit in the release: the gain kept, control back as HURT;
## - Health restored by the target's own amount, never past the maximum; once per enemy;
## - no feed and no feed prompt on townsfolk: an NPC beside him is never a target.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")
const NPC_SCENE: PackedScene = preload("res://actors/npcs/npc.tscn")

var _f: Fixtures
var _gains: Array[int] = []
var _refused: Array[StringName] = []


func before_test() -> void:
	_f = Fixtures.new(self)
	_gains.clear()
	_refused.clear()


func after_test() -> void:
	_f.clear()
	for child: Node in get_children():
		if child is FeedMotes:
			child.free()


func _player() -> Player:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var feeding := _feeding(adrian)
	feeding.finished.connect(func(_t: Feedable, health: int) -> void: _gains.append(health))
	feeding.use_refused.connect(func(reason: StringName) -> void: _refused.append(reason))
	return adrian


## A feeding target at `at` with a figure (`Sprite`) to tint and jolt.
func _prey(at: Vector2) -> Feedable:
	var prey := _f.feedable(at)
	var figure := Sprite2D.new()
	figure.name = "Sprite"
	prey.get_parent().add_child(figure)
	return prey


static func _feeding(adrian: Player) -> FeedingAbility:
	return adrian.get_node(^"Feeding") as FeedingAbility


static func _embrace(adrian: Player) -> FeedingEmbrace:
	return adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace


static func _seconds_since(frame: int) -> float:
	return (Engine.get_physics_frames() - frame) / float(Engine.physics_ticks_per_second)


func test_one_tap_runs_the_whole_feed_and_control_returns_within_0_9_to_1_3_s() -> void:
	var adrian := _player()
	var prey := _prey(Vector2(112, 100))
	assert_float(_feeding(adrian).total_seconds()).is_between(0.9, 1.3)
	await _f.frames(2)
	var pressed: int = Engine.get_physics_frames()
	await _f.tap(&"feed")
	assert_int(adrian.get_state()).is_equal(Player.State.FEED)
	await _f.until(func() -> bool: return prey.was_fed(), 90)
	var drink: float = _seconds_since(pressed)
	assert_int(adrian.get_state()).override_failure_message("the release").is_equal(Player.State.FEED)
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 40)
	var control: float = _seconds_since(pressed)
	print("ABILITY3_FEED drink %.3f s, control %.3f s" % [drink, control])
	assert_float(control).override_failure_message("press to control %.3f s" % control).is_between(0.9, 1.3)
	assert_float(control - drink).is_between(0.2, 0.32)
	# Control is clean: the very next frame of movement input moves him.
	Input.action_press(&"move_down")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.MOVE, 3)
	Input.action_release(&"move_down")
	assert_int(adrian.get_state()).is_equal(Player.State.MOVE)
	assert_vector((adrian.get_node(^"Sprite") as Node2D).position).is_equal(Vector2.ZERO)


func test_the_drink_pulses_drains_the_target_and_the_release_shows_his_lit_eyes() -> void:
	var adrian := _player()
	var prey := _prey(Vector2(116, 100))
	var figure := prey.get_parent().get_node(^"Sprite") as Sprite2D
	var sprite := adrian.get_node(^"Sprite") as AnimatedSprite2D
	var embrace := _embrace(adrian)
	await _f.frames(2)
	await _f.tap(&"feed")
	var frames_seen: Dictionary[int, bool] = {}
	var jolted: bool = false
	var drained: bool = false
	while prey.is_being_fed():
		frames_seen[sprite.frame] = true
		jolted = jolted or figure.position == Vector2(1, 0)
		drained = drained or figure.self_modulate == FeedingEmbrace.PALLOR_TINT
		await _f.frames(1)
	assert_bool(frames_seen.has(FeedingEmbrace.BITE_FRAME)).is_true()
	assert_bool(frames_seen.has(FeedingEmbrace.GULP_FRAME)).override_failure_message("no gulp").is_true()
	assert_bool(jolted).override_failure_message("the target never jolted").is_true()
	assert_bool(drained).override_failure_message("the target never drained").is_true()
	assert_object(figure.self_modulate).override_failure_message("the target's look is back").is_equal(Color.WHITE)
	assert_vector(figure.position).is_equal(Vector2.ZERO)
	await _f.frames(1)
	assert_bool(embrace.is_releasing()).is_true()
	assert_int(sprite.frame).is_equal(FeedingEmbrace.RELEASE_FRAME)
	var start_x: float = (sprite as Node2D).position.x
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 40)
	assert_float(start_x).override_failure_message("he didn't draw back").is_greater(0.0)
	assert_bool(embrace.is_embracing()).is_false()
	assert_vector((sprite as Node2D).position).is_equal(Vector2.ZERO)
	# The release frame's eyes are lit: Crimson 4 where the idle frame has Night 2.
	var image := (sprite.sprite_frames.get_frame_texture(&"feed_down", FeedingEmbrace.RELEASE_FRAME)).get_image()
	var lit: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).to_html(false) == "b8293d":
				lit += 1
	assert_int(lit).override_failure_message("no lit eyes").is_greater_equal(2)


func test_a_hit_in_the_drink_gains_nothing_and_a_hit_in_the_release_keeps_the_gain() -> void:
	var adrian := _player()
	var prey := _prey(Vector2(112, 100))
	adrian.get_health().debug_set_current(50)
	await _f.frames(2)
	await _f.tap(&"feed")
	await _f.frames(20)
	var first_hit := _f.enemy_hit(Rect2(90, 80, 12, 24), 10, Vector2.LEFT)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	assert_bool(prey.was_fed()).is_false()
	assert_array(_gains).is_empty()
	assert_int(adrian.get_health().current).is_equal(40)
	first_hit.free()
	# Again, hit in the release this time: the gain is his, the release cut short.
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.IDLE, 30)
	await _f.until(func() -> bool: return prey.can_feed(), 30)
	await _f.tap(&"feed")
	await _f.until(func() -> bool: return prey.was_fed(), 90)
	assert_array(_gains).is_equal([25])
	_f.enemy_hit(Rect2(90, 80, 12, 24), 10, Vector2.LEFT)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	assert_bool(_feeding(adrian).is_busy()).is_false()
	assert_bool(_embrace(adrian).is_embracing()).is_false()
	assert_int(adrian.get_health().current).is_equal(40 + 25 - 10)


func test_health_restored_by_the_targets_amount_capped_and_once_per_enemy() -> void:
	var adrian := _player()
	var prey := _prey(Vector2(112, 100))
	prey.health_gain = 30
	adrian.get_health().debug_set_current(90)
	await _f.frames(2)
	await _f.tap(&"feed")
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.FEED, 120)
	assert_array(_gains).is_equal([10])  # capped at the maximum
	assert_int(adrian.get_health().current).is_equal(100)
	prey.available = true  # its owner offers it again: never
	await _f.frames(8)
	await _f.tap(&"feed")
	assert_array(_refused).is_equal([AbilityStatus.REASON_NO_TARGET])
	assert_int(adrian.get_state()).is_not_equal(Player.State.FEED)
	assert_array(_gains).is_equal([10])


func test_no_feed_and_no_prompt_on_townsfolk() -> void:
	var adrian := _player()
	var npc := NPC_SCENE.instantiate() as Node2D
	npc.position = Vector2(110, 100)
	add_child(npc)
	await _f.frames(2)
	assert_int(npc.find_children("*", "Feedable", true, false).size()) \
			.override_failure_message("a townsperson is feedable").is_equal(0)
	assert_object(_feeding(adrian).find_target(adrian.global_position)).is_null()
	var cue := adrian.get_node(^"TakedownCue") as TakedownCue
	await _f.frames(4)
	assert_object(cue.get_target()).is_null()
	assert_bool(cue.get_prompt() != null and cue.get_prompt().is_visible_in_tree()) \
			.override_failure_message("a feed prompt on a townsperson").is_false()
	await _f.tap(&"feed")
	assert_array(_refused).is_equal([AbilityStatus.REASON_NO_TARGET])
	assert_int(adrian.get_state()).is_not_equal(Player.State.FEED)
	npc.free()
	# Only enemies carry a Feedable: no other scene in the project attaches one.
	for path: String in ["res://actors/npcs/npc.tscn", "res://actors/player/player.tscn"]:
		assert_str(FileAccess.get_file_as_string(path)).not_contains("feedable.gd")
