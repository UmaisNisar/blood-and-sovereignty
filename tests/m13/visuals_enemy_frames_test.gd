extends GdUnitTestSuite
## Optional sprite frames on enemies and guards (M13 plan H7): without `frames` the greybox look is exactly the
## M8 one; with frames the figure plays idle or walk in the row of its facing (left mirrored), the strike
## telegraph, the guard's cone and glyph still work, and the Enhanced Senses tell registers on the frame
## showing and clears as before. Fixture frames: Adrian's sheets (`fixtures/visuals_frames.tres`). Real physics,
## no fixed sleeps: physics frames with caps.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const FRAMES: SpriteFrames = preload("res://tests/m13/fixtures/visuals_frames.tres")
const S := EnemyBrain.State
const A := GuardAlert.Alert
const HOME := Vector2(200, 200)
const BODY := Vector2(0, -14)

var _world: World
var _senses: EnhancedSenses = null


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()
	if is_instance_valid(_senses):
		_senses.free()
	_senses = null


func _state_is(enemy: Enemy, state: EnemyBrain.State) -> Callable:
	return func() -> bool: return enemy.get_state() == state


## The texture of `animation`'s frame `index` in the fixture.
static func _frame(animation: StringName, index: int = 0) -> Texture2D:
	return FRAMES.get_frame_texture(animation, index)


static func _is_greybox(enemy: Enemy, texture: Texture2D) -> bool:
	var looks := EnemyLook.textures(enemy.head_colour, enemy.body_colour, enemy.hand_colour)
	return looks.values().has(texture)


# --- Without frames: unchanged ----------------------------------------------------------------------------

func test_without_frames_the_greybox_poses_and_flip_are_unchanged() -> void:
	var player := _world.add_player(HOME + Vector2(300, 0))
	player.targetable = false
	var enemy := _world.add_brawler(HOME)
	await _world.frames(15)
	var visuals := enemy.get_visuals()
	var looks := EnemyLook.textures(enemy.head_colour, enemy.body_colour, enemy.hand_colour)
	assert_bool(visuals.has_frames()).is_false()
	assert_object(enemy.frames).is_null()
	assert_object(enemy.get_sprite().texture).is_same(looks[EnemyLook.IDLE])
	assert_object(enemy.get_sprite().offset).is_equal(Vector2(-16, -32))
	assert_bool(enemy.get_sprite().region_enabled).is_false()
	visuals.face(Vector2.LEFT)
	assert_bool(enemy.get_sprite().flip_h).is_true()
	visuals.face(Vector2.DOWN)
	assert_bool(enemy.get_sprite().flip_h).override_failure_message("up or down keeps the last flip").is_true()
	for pose: StringName in EnemyLook.POSES:
		visuals.show_pose(pose)
		if pose == EnemyLook.STAGGERED:
			# M14 §4D H6: the stagger is the hunched look leaned and knocked back (EnemyStaggerLook), still standing.
			assert_int(enemy.get_sprite().texture.get_image().get_used_rect().size.y).is_greater(20)
			continue
		assert_object(enemy.get_sprite().texture).override_failure_message(String(pose)).is_same(looks[pose])


# --- With frames: idle and walk by facing ----------------------------------------------------------------

func test_with_frames_it_idles_in_its_facing_row_and_animates() -> void:
	var player := _world.add_player(HOME + Vector2(300, 0))
	player.targetable = false
	var enemy := _world.add_brawler(HOME, {"frames": FRAMES})
	await _world.frames(2)
	var look := enemy.get_visuals().get_frames()
	assert_object(look).is_not_null()
	assert_str(String(look.animation)).is_equal("idle_down")
	assert_object(enemy.get_sprite().texture).is_same(_frame(&"idle_down", look.frame))
	assert_bool(_is_greybox(enemy, enemy.get_sprite().texture)).is_false()
	var first := look.frame
	await _world.frames_until(func() -> bool: return look.frame != first, 20)  # idle at 6 fps: 10 frames
	assert_int(look.frame).override_failure_message("the idle doesn't animate").is_not_equal(first)
	assert_object(enemy.get_sprite().texture).is_same(_frame(&"idle_down", look.frame))


func test_with_frames_it_walks_in_the_row_of_its_chase_mirrored_for_the_left() -> void:
	# [player offset, walk animation, flipped]
	var rows: Array = [
		[Vector2(80, 0), "walk_right", false],
		[Vector2(-80, 0), "walk_right", true],
		[Vector2(0, -80), "walk_up", false],
		[Vector2(0, 80), "walk_down", false],
	]
	for row: Array in rows:
		var player := _world.add_player(HOME + row[0])
		var enemy := _world.add_brawler(HOME, {"frames": FRAMES})
		await _world.frames_until(_state_is(enemy, S.CHASE), 10)
		await _world.frames(3)
		var look := enemy.get_visuals().get_frames()
		var message := "row %s: %s flip %s" % [str(row), look.animation, enemy.get_sprite().flip_h]
		assert_str(String(look.animation)).override_failure_message(message).is_equal(row[1])
		assert_bool(enemy.get_sprite().flip_h).override_failure_message(message).is_equal(row[2])
		assert_object(enemy.get_sprite().texture).is_same(_frame(look.animation, look.frame))
		player.free()
		enemy.free()
		await _world.frames(2)


func test_the_row_does_not_flicker_near_a_diagonal() -> void:
	var look := ActorFrames.new(FRAMES)
	look.face(Vector2.RIGHT)
	look.face(Vector2(1.0, 1.05))
	assert_str(String(look.row)).override_failure_message("just past 45°: stays on the side row").is_equal("right")
	look.face(Vector2(1.0, 2.0))
	assert_str(String(look.row)).is_equal("down")
	look.face(Vector2(1.05, 1.0))
	assert_str(String(look.row)).override_failure_message("just past 45°: stays down").is_equal("down")
	look.face(Vector2(-2.0, 1.0))
	assert_str(String(look.row)).is_equal("right")
	assert_bool(look.flip).is_true()


# --- With frames: the telegraph and the Senses tell --------------------------------------------------------

func test_a_framed_wind_up_keeps_the_telegraph_and_the_tell_registers_and_clears() -> void:
	_senses = EnhancedSenses.new()
	get_tree().root.add_child(_senses)
	var player := _world.add_player(HOME + Vector2(16, 0))
	var enemy := _world.add_brawler(HOME, {"frames": FRAMES, "stagger_seconds": 0.3})
	await _world.frames(2)
	assert_array(_senses.get_rims(enemy)).override_failure_message("rim while idle").is_empty()
	await _world.frames_until(_state_is(enemy, S.WIND_UP), 10)
	assert_int(enemy.get_state()).is_equal(S.WIND_UP)
	assert_bool(enemy.get_telegraph().visible).is_true()
	assert_object(enemy.get_telegraph().area).is_equal(enemy.get_strike_area())
	var sprite := enemy.get_sprite()
	assert_object(sprite.texture).override_failure_message("the wind-up shows the side row's idle frame") \
			.is_same(_frame(&"idle_right", 0))
	assert_object(sprite.offset).override_failure_message("the fallback wind-up rears up") \
			.is_equal(Vector2(-16, -32 - EnemyVisuals.FALLBACK_RISE))
	var rims := _senses.get_rims(enemy)
	assert_int(rims.size()).is_equal(1)
	var used := _frame(&"idle_right", 0).get_image().get_used_rect()
	assert_object(rims[0].drawn_rect).override_failure_message("the rim must read the frame showing") \
			.is_equal(Rect2(sprite.get_rect().position + Vector2(used.position), Vector2(used.size)))
	await _world.frames_until(_state_is(enemy, S.ATTACK), 60)
	# M14 §4G F1: the strike's contact shows on the telegraph as its slash; the outline itself is gone.
	assert_bool(enemy.get_telegraph().visible).is_true()
	assert_bool(enemy.get_telegraph().slash).override_failure_message("the strike shows its slash").is_true()
	assert_array(_senses.get_rims(enemy)).override_failure_message("rim left after the wind-up").is_empty()
	player.targetable = false
	var hitbox := _world.add_hitbox(HOME + BODY)
	await _world.swing(hitbox, 40)
	assert_int(enemy.get_state()).is_equal(S.STAGGERED)
	assert_int(_senses.get_rims(enemy).size()).is_equal(1)
	# M14 §4D H6: the stagger sinks by the figure's offset (EnemyStaggerLook), no longer by cropping its feet.
	assert_float(sprite.offset.y).override_failure_message("the fallback stagger sinks").is_greater(-32.0)
	await _world.frames_until(_state_is(enemy, S.CHASE), 40)
	assert_array(_senses.get_rims(enemy)).override_failure_message("rim left after the stagger").is_empty()
	assert_bool(sprite.region_enabled).is_false()
	assert_float(sprite.offset.y).is_equal(-32.0)


func test_an_animated_wind_up_registers_the_tell_again_on_each_new_frame() -> void:
	_senses = EnhancedSenses.new()
	get_tree().root.add_child(_senses)
	var frames: SpriteFrames = FRAMES.duplicate()
	frames.add_animation(&"wind_up_right")
	frames.set_animation_speed(&"wind_up_right", 10.0)
	frames.set_animation_loop(&"wind_up_right", false)
	frames.add_frame(&"wind_up_right", FRAMES.get_frame_texture(&"walk_right", 0))
	frames.add_frame(&"wind_up_right", FRAMES.get_frame_texture(&"walk_right", 2))
	_world.add_player(HOME + Vector2(16, 0))
	var enemy := _world.add_brawler(HOME, {"frames": frames})
	await _world.frames_until(_state_is(enemy, S.WIND_UP), 10)
	assert_object(enemy.get_sprite().texture).is_same(frames.get_frame_texture(&"wind_up_right", 0))
	var first: SensesRim = _senses.get_rims(enemy)[0]
	var phase := first.phase
	await _world.frames_until(func() -> bool:
		return enemy.get_sprite().texture == frames.get_frame_texture(&"wind_up_right", 1), 20)
	assert_object(enemy.get_sprite().texture).is_same(frames.get_frame_texture(&"wind_up_right", 1))
	var rims := _senses.get_rims(enemy)
	assert_int(rims.size()).is_equal(1)
	assert_object(rims[0]).override_failure_message("the rim must follow the new frame").is_not_same(first)
	assert_float(rims[0].phase).override_failure_message("the pulse must not jump").is_equal(phase)


func test_a_framed_enemy_defeated_lies_down_with_no_tell() -> void:
	_senses = EnhancedSenses.new()
	get_tree().root.add_child(_senses)
	var player := _world.add_player(HOME + Vector2(300, 0))
	player.targetable = false
	var enemy := _world.add_brawler(HOME, {"frames": FRAMES})
	var hitbox := _world.add_hitbox(HOME + BODY)
	await _world.frames(2)
	await _world.swing(hitbox, 60)
	assert_bool(enemy.is_defeated()).is_true()
	# M14 §4G F1: a death falls first (thrown along the blow), then lies; the fall's slide moves the lying figure.
	await _world.frames_until(func() -> bool: return not enemy.get_visuals().is_falling(), 60)
	var sprite := enemy.get_sprite()
	var used := sprite.texture.get_image().get_used_rect()
	var slide: Vector2 = enemy.get_visuals().get_fall_pose()["offset"]
	assert_int(used.size.x).override_failure_message("lying: wider than tall").is_greater(used.size.y)
	assert_float(sprite.offset.y + used.end.y).override_failure_message("lying on the feet row").is_equal(slide.y)
	assert_array(_senses.get_rims(enemy)).is_empty()


# --- Guards with frames ------------------------------------------------------------------------------------

func test_a_framed_guard_faces_its_start_and_its_cone_and_glyph_still_work() -> void:
	var player := _world.add_player(HOME + Vector2(-50, 0))
	var guard := _world.add_guard(HOME, {"frames": FRAMES, "start_facing": Vector2.LEFT})
	await _world.frames(1)
	assert_str(String(guard.get_visuals().get_frames().animation)).is_equal("idle_right")
	assert_bool(guard.get_sprite().flip_h).is_true()
	await _world.frames_until(func() -> bool: return guard.get_alert() == A.SUSPICIOUS, 10)
	assert_int(guard.get_alert()).is_equal(A.SUSPICIOUS)
	assert_str(guard.get_glyph().text).is_equal("?")
	assert_object(guard.get_sight_cone().get_colour()).is_equal(SightCone.COLOURS[A.SUSPICIOUS])
	assert_object(player).is_not_null()
