extends GdUnitTestSuite
## The enemies' visual language (M14 plan E10, owner R19): the stance table (calm, suspicious, alert) shared by
## guards and hold keepers, its colours (the guard's cone colours), the framed postures (a stance's own
## animation when the frames have one, else the lean and the quicker gait on the M13 frames), the keepers'
## awareness ring (their real aggro reach, faded by distance, the "!" in the fight) and the guard's cone filling
## with suspicion. Nothing here changes what an enemy notices: the M8 guard and brawler suites cover that.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const S := EnemyBrain.State
const A := GuardAlert.Alert
const ST := EnemyStance.Stance
const POST := Vector2(200, 200)

var _world: World


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()


# --- The stance table -------------------------------------------------------------------------------------

func test_the_brain_state_and_the_alert_give_the_stance() -> void:
	assert_int(EnemyStance.for_state(S.IDLE)).is_equal(ST.CALM)
	assert_int(EnemyStance.for_state(S.IDLE, A.UNAWARE)).is_equal(ST.CALM)
	assert_int(EnemyStance.for_state(S.IDLE, A.SUSPICIOUS)).is_equal(ST.SUSPICIOUS)
	assert_int(EnemyStance.for_state(S.IDLE, A.ALARMED)).is_equal(ST.ALERT)
	assert_int(EnemyStance.for_state(S.RETURN)).is_equal(ST.SUSPICIOUS)
	assert_int(EnemyStance.for_state(S.RETURN, A.ALARMED)).is_equal(ST.ALERT)
	for fighting: S in [S.CHASE, S.WIND_UP, S.ATTACK, S.RECOVER, S.HURT, S.STAGGERED]:
		assert_int(EnemyStance.for_state(fighting)).override_failure_message(str(fighting)).is_equal(ST.ALERT)
	assert_int(EnemyStance.for_state(S.DEFEATED)).is_equal(ST.CALM)


func test_the_stance_colours_and_glyphs_are_the_guards() -> void:
	assert_object(EnemyStance.COLOURS[ST.CALM]).is_equal(SightCone.COLOURS[A.UNAWARE])
	assert_object(EnemyStance.COLOURS[ST.SUSPICIOUS]).is_equal(SightCone.COLOURS[A.SUSPICIOUS])
	assert_object(EnemyStance.COLOURS[ST.ALERT]).is_equal(SightCone.COLOURS[A.ALARMED])
	assert_str(AlertGlyph.GLYPHS[EnemyStance.GLYPHS[ST.SUSPICIOUS]]).is_equal("?")
	assert_str(AlertGlyph.GLYPHS[EnemyStance.GLYPHS[ST.ALERT]]).is_equal("!")


# --- Framed postures --------------------------------------------------------------------------------------

func test_a_suspicious_figure_leans_toward_its_facing_and_straightens_when_calm() -> void:
	var visuals := _visuals(_frames([&"idle_down", &"idle_right", &"walk_down"]))
	visuals.face(Vector2.DOWN)
	visuals.animate(0.01, false)
	var upright: Vector2 = visuals.sprite.offset
	visuals.set_stance(ST.SUSPICIOUS)
	visuals.animate(0.01, false)
	assert_vector(visuals.sprite.offset - upright).is_equal(Vector2(0, EnemyVisuals.LEAN))
	visuals.face(Vector2.LEFT)
	visuals.animate(0.01, false)
	assert_vector(visuals.sprite.offset - upright).is_equal(Vector2(-EnemyVisuals.LEAN, 0))
	visuals.set_stance(ST.CALM)
	visuals.animate(0.01, false)
	assert_vector(visuals.sprite.offset).is_equal(upright)


func test_an_alert_figure_walks_quicker_on_the_m13_frames() -> void:
	var calm := _visuals(_frames([&"idle_down", &"walk_down"], 2))
	var alert := _visuals(_frames([&"idle_down", &"walk_down"], 2))
	alert.set_stance(ST.ALERT)
	calm.animate(0.07, true)  # frames last 0.1 s
	alert.animate(0.07, true)
	assert_str(String(calm.get_frames().animation)).is_equal("walk_down")
	assert_int(calm.get_frames().frame).is_equal(0)
	assert_int(alert.get_frames().frame).override_failure_message("alert gait not quicker").is_equal(1)


func test_a_stance_uses_its_own_frames_when_the_art_has_them() -> void:
	var visuals := _visuals(_frames([&"idle_down", &"walk_down", &"look_down", &"patrol_down", &"alert_down",
			&"suspicious"]))
	visuals.animate(0.01, false)
	assert_str(String(visuals.get_frames().animation)).is_equal("look_down")
	visuals.animate(0.01, true)
	assert_str(String(visuals.get_frames().animation)).is_equal("patrol_down")
	visuals.set_stance(ST.ALERT)
	visuals.animate(0.01, false)
	assert_str(String(visuals.get_frames().animation)).is_equal("alert_down")
	visuals.animate(0.01, true)
	assert_str(String(visuals.get_frames().animation)).is_equal("walk_down")  # no run in these frames: the base
	visuals.set_stance(ST.SUSPICIOUS)
	var upright: Vector2 = -Vector2(EnemyLook.FEET)
	visuals.animate(0.01, false)
	assert_str(String(visuals.get_frames().animation)).is_equal("suspicious")
	assert_vector(visuals.sprite.offset).override_failure_message("its own frame needs no lean").is_equal(upright)


func test_a_pose_still_wins_over_the_stance() -> void:
	var visuals := _visuals(_frames([&"idle_down", &"walk_down", &"alert_down", &"wind_up"]))
	visuals.set_stance(ST.ALERT)
	visuals.show_pose(EnemyLook.WIND_UP)
	visuals.animate(0.01, false)
	assert_str(String(visuals.get_frames().animation)).is_equal("wind_up")


func test_the_sable_frames_carry_every_stance_and_change_gait_without_a_hitch() -> void:
	for path: String in ["res://actors/enemies/sable_quay_guard_frames.tres",
			"res://actors/enemies/sable_hold_keeper_frames.tres"]:
		var visuals := _visuals(load(path) as SpriteFrames)
		var expect := {[ST.CALM, false]: "look_down", [ST.CALM, true]: "patrol_down",
				[ST.SUSPICIOUS, false]: "suspicious_down", [ST.SUSPICIOUS, true]: "patrol_down",
				[ST.ALERT, false]: "alert_down", [ST.ALERT, true]: "run_down"}
		for key: Array in expect:
			visuals.set_stance(key[0] as ST)
			visuals.animate(0.01, key[1] as bool)
			assert_str(String(visuals.get_frames().animation)).override_failure_message("%s %s" % [path, key]) \
					.is_equal(expect[key])
		visuals.show_pose(EnemyLook.WIND_UP)
		assert_str(String(visuals.get_frames().animation)).is_equal("wind_up_down")
		# Patrol into run keeps the stride's frame.
		visuals.show_pose(EnemyLook.IDLE)
		visuals.set_stance(ST.CALM)
		visuals.animate(0.01, true)
		visuals.animate(0.3, true)  # 8 fps: two frames on
		var stride: int = visuals.get_frames().frame
		assert_int(stride).is_greater(0)
		visuals.set_stance(ST.ALERT)
		visuals.animate(0.0, true)
		assert_str(String(visuals.get_frames().animation)).is_equal("run_down")
		assert_int(visuals.get_frames().frame).is_equal(stride)


# --- The keepers' awareness ring and the guard's cone ------------------------------------------------------

func test_a_brawler_shows_its_real_reach_and_a_guard_its_cone_instead() -> void:
	var keeper := _world.add_brawler(POST)
	var guard := _world.add_guard(POST + Vector2(0, 120))
	await _world.frames(2)
	var ring := keeper.get_awareness()
	assert_object(ring).is_not_null()
	assert_float(ring.radius).is_equal(keeper.aggro_range)
	assert_object(guard.get_awareness()).is_null()
	assert_object(guard.get_node_or_null(^"Awareness")).is_null()
	assert_int(keeper.get_stance()).is_equal(ST.CALM)


func test_the_ring_fades_in_as_adrian_nears_and_gives_way_to_the_glyph_in_the_fight() -> void:
	var keeper := _world.add_brawler(POST)
	var adrian := _world.add_player(POST + Vector2(0, 260))
	await _world.frames(3)
	var ring := keeper.get_awareness()
	assert_float(ring.strength).override_failure_message("shown from across the room").is_equal(0.0)
	adrian.position = POST + Vector2(0, 150)
	await _world.frames(2)
	assert_float(ring.strength).is_between(0.3, 0.9)
	adrian.position = POST + Vector2(0, 110)  # outside its 96 px reach: still unaware
	await _world.frames(2)
	assert_float(ring.strength).is_equal(1.0)
	assert_int(ring.stance).is_equal(ST.CALM)
	assert_str(ring.get_glyph().text).is_empty()
	adrian.position = POST + Vector2(0, 60)  # inside, in plain sight: it notices him
	await _world.frames_until(func() -> bool: return keeper.get_state() == S.CHASE, 10)
	await _world.frames(1)
	assert_int(keeper.get_stance()).is_equal(ST.ALERT)
	assert_float(ring.strength).is_equal(0.0)
	assert_str(ring.get_glyph().text).is_equal("!")


func test_the_guard_cone_fills_with_its_suspicion() -> void:
	var guard := _world.add_guard(POST, {"start_facing": Vector2.RIGHT})
	var adrian := _world.add_player(POST + Vector2(60, 0))
	await _world.frames_until(func() -> bool: return guard.get_alert() == A.SUSPICIOUS, 10)
	await _world.frames(6)
	var cone := guard.get_sight_cone()
	var early: float = cone.get_suspicion()
	assert_float(early).is_greater(0.0)
	await _world.frames(6)
	assert_float(cone.get_suspicion()).is_greater(early)
	assert_int(guard.get_stance()).is_equal(ST.SUSPICIOUS)
	var high: float = cone.get_suspicion()
	adrian.targetable = false
	await _world.frames(3)
	assert_float(cone.get_suspicion()).override_failure_message("it drains out of sight").is_less(high)
	assert_float(cone.get_suspicion()).is_equal_approx(guard.get_alert_rules().get_suspicion(), 0.002)


# --- Helpers ----------------------------------------------------------------------------------------------

## SpriteFrames with each of `names` holding `count` 32×32 frames at 10 fps, each frame a different colour.
func _frames(names: Array[StringName], count: int = 1) -> SpriteFrames:
	var made := SpriteFrames.new()
	made.remove_animation(&"default")
	for animation: StringName in names:
		made.add_animation(animation)
		made.set_animation_speed(animation, 10.0)
		for i: int in count:
			var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
			image.fill_rect(Rect2i(10, 4 + i, 12, 28 - i), Color8(60 + i * 40, 66, 76))
			made.add_frame(animation, ImageTexture.create_from_image(image))
	return made


func _visuals(frames: SpriteFrames) -> EnemyVisuals:
	var holder := Node2D.new()
	var figure := Sprite2D.new()
	var telegraph := StrikeTelegraph.new()
	holder.add_child(figure)
	holder.add_child(telegraph)
	_world.add_child(holder)
	return EnemyVisuals.new(holder, figure, telegraph, Color.WHITE, Color.GRAY, Color.WHITE, frames)
