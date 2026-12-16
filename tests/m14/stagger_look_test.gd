extends GdUnitTestSuite
## M14 §4D H6 (agent E): a staggered enemy reads by its body. EnemyStaggerLook's timeline (knocked back along the blow,
## reeling off balance, recovering at the window's end, back to nothing) and its whole-pixel lean; then the real
## scenes: a staggering blow shows the stagger (standing, never the lying figure of a death or a finished feed), a light
## hit only flinches, the stagger holds still while he is fed on, and when it ends the normal pose returns exactly; its
## impact cue plays. Physics frames with caps, no fixed sleeps.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const KEEPER_FRAMES := "res://actors/enemies/sable_hold_keeper_frames.tres"
const S := EnemyBrain.State
const P := EnemyStaggerLook.Phase
const POST := Vector2(200, 200)
const BODY := Vector2(0, -14)

var _world: World


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()


## Height (px) of what the sprite shows: a standing figure is tall, the lying one short.
static func _shown_height(sprite: Sprite2D) -> int:
	var image: Image = sprite.texture.get_image()
	if sprite.region_enabled:
		image = image.get_region(Rect2i(sprite.region_rect))
	return image.get_used_rect().size.y


## A blow that leaves the enemy at its stagger threshold (50 Health, staggers at 15 or less).
func _stagger(enemy: Enemy) -> void:
	assert_bool(await _world.swing(_world.add_hitbox(POST + BODY, Vector2(12, 12)), 40)).is_true()


# --- The timeline ------------------------------------------------------------------------------------------

func test_the_timeline_knocks_back_reels_recovers_and_ends_at_rest() -> void:
	var total := 2.5
	var blow := Vector2.LEFT
	var impact := EnemyStaggerLook.pose(0.05, total - 0.05, blow, Vector2.RIGHT)
	assert_int(impact["phase"]).is_equal(P.IMPACT)
	assert_int(impact["lean"]).is_equal(-EnemyStaggerLook.LEAN_PIXELS)
	var leans: Dictionary = {}
	var knock_x := 0.0
	var t := EnemyStaggerLook.IMPACT_SECONDS
	while t < total - EnemyStaggerLook.RECOVER_SECONDS:
		var reel := EnemyStaggerLook.pose(t, total - t, blow, Vector2.RIGHT)
		assert_int(reel["phase"]).is_equal(P.REEL)
		leans[reel["lean"]] = true
		knock_x = (reel["offset"] as Vector2).x
		t += 0.05
	assert_float(knock_x).override_failure_message("not knocked back along the blow").is_equal(
			-float(EnemyStaggerLook.KNOCK_PIXELS))
	assert_bool(leans.keys().any(func(lean: int) -> bool: return lean > 0) and leans.keys().any(
			func(lean: int) -> bool: return lean < 0)).override_failure_message("no sway: %s" % [leans.keys()]).is_true()
	var recovering := EnemyStaggerLook.pose(total - 0.2, 0.2, blow, Vector2.RIGHT)
	assert_int(recovering["phase"]).is_equal(P.RECOVER)
	var rest := EnemyStaggerLook.pose(total, 0.0, blow, Vector2.RIGHT)
	assert_object(rest["offset"]).is_equal(Vector2.ZERO)
	assert_int(rest["lean"]).is_equal(0)


func test_the_lean_is_a_whole_pixel_shear_with_the_feet_in_place() -> void:
	var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y: int in range(4, 32):
		image.set_pixel(16, y, Color("#6B4636"))
	var leaned := EnemyStaggerLook.leaned(image, 3, 32)
	assert_object(leaned.get_pixel(16, 31)).override_failure_message("the feet moved").is_equal(Color("#6B4636"))
	assert_object(leaned.get_pixel(19, 4)).override_failure_message("the head did not lean 3 px").is_equal(
			Color("#6B4636"))
	var count := 0
	for y: int in 32:
		for x: int in 32:
			var pixel := leaned.get_pixel(x, y)
			if pixel.a > 0.0:
				count += 1
				assert_object(pixel).is_equal(Color("#6B4636"))  # no blended colours
	assert_int(count).is_equal(28)


# --- The scenes --------------------------------------------------------------------------------------------

func test_a_staggering_blow_shows_the_stagger_standing_and_never_the_lying_figure() -> void:
	var frames := load(KEEPER_FRAMES) as SpriteFrames
	var keeper := _world.add_brawler(POST, {"frames": frames, "stagger_seconds": 1.2})
	await _world.frames(2)
	var standing := _shown_height(keeper.get_sprite())
	await _stagger(keeper)
	assert_int(keeper.get_state()).is_equal(S.STAGGERED)
	assert_str(String(keeper.get_visuals().get_pose())).is_equal("staggered")
	var offsets: Dictionary = {}
	var textures: Dictionary = {}
	var phases: Dictionary = {}
	while keeper.get_state() == S.STAGGERED:
		var sprite := keeper.get_sprite()
		assert_int(_shown_height(sprite)).override_failure_message("lying down while staggered").is_greater(20)
		offsets[sprite.offset] = true
		textures[sprite.texture] = true
		phases[keeper.get_visuals().get_stagger_pose()["phase"]] = true
		await _world.frames(1)
	assert_array(phases.keys()).contains([P.IMPACT, P.REEL, P.RECOVER])
	assert_int(textures.size()).override_failure_message("the body never swayed").is_greater(2)
	assert_int(offsets.size()).override_failure_message("never knocked back").is_greater(2)
	# Recovered: the normal figure, exactly as before.
	var sprite := keeper.get_sprite()
	assert_object(sprite.offset).is_equal(-Vector2(EnemyLook.FEET))
	assert_bool(sprite.region_enabled).is_false()
	assert_int(_shown_height(sprite)).is_equal(standing)
	assert_bool(keeper.get_visuals().get_stagger_pose().is_empty()).is_true()


func test_a_light_hit_only_flinches_and_a_death_lies_down() -> void:
	var frames := load(KEEPER_FRAMES) as SpriteFrames
	var keeper := _world.add_brawler(POST, {"frames": frames})
	await _world.frames(2)
	assert_bool(await _world.swing(_world.add_hitbox(POST + BODY, Vector2(12, 12)), 5)).is_true()
	assert_int(keeper.get_state()).is_not_equal(S.STAGGERED)
	assert_bool(keeper.get_visuals().is_flinching()).is_true()
	assert_bool(keeper.get_visuals().get_stagger_pose().is_empty()).is_true()
	keeper.get_health().take_damage(_killing_blow(keeper))
	assert_bool(keeper.is_defeated()).is_true()
	# M14 §4G F1: a death falls first (EnemyFallLook DEATH), then lies.
	await _world.frames_until(func() -> bool: return not keeper.get_visuals().is_falling(), 60)
	assert_int(_shown_height(keeper.get_sprite())).override_failure_message("death is not lying").is_less(12)


func test_the_stagger_holds_still_while_fed_on_and_a_greybox_enemy_staggers_too() -> void:
	var grey := _world.add_brawler(POST, {"stagger_seconds": 1.0})
	await _world.frames(2)
	await _stagger(grey)
	assert_int(grey.get_state()).is_equal(S.STAGGERED)
	assert_int(_shown_height(grey.get_sprite())).is_greater(20)
	await _world.frames(15)
	var feeder := _world.add_player(POST + Vector2(-14, 0))
	feeder.targetable = false
	assert_bool(grey.get_feedable().begin(feeder)).is_true()
	var held := grey.get_visuals().get_stagger_pose()
	var shown := grey.get_sprite().texture
	await _world.frames(40)
	assert_object(grey.get_visuals().get_stagger_pose()).override_failure_message("recovered mid-feed").is_equal(held)
	assert_object(grey.get_sprite().texture).is_same(shown)
	assert_bool(grey.get_feedable().finish()).is_true()
	# M14 §4G F1: a finished feed sags first (EnemyFallLook DRAIN), then lies down.
	await _world.frames_until(func() -> bool: return not grey.get_visuals().is_falling(), 60)
	assert_int(_shown_height(grey.get_sprite())).override_failure_message("a finished feed lies down").is_less(12)


func test_the_stagger_plays_its_impact_cue() -> void:
	var played: Array[StringName] = []
	var cues := AudioActorCues.new()
	cues.play = func(id: StringName, _position: Variant) -> void: played.append(id)
	var keeper := _world.add_brawler(POST)
	cues.attach(keeper)
	await _world.frames(2)
	await _stagger(keeper)
	assert_array(played).contains([AudioIds.ENEMY_STAGGER])
	var content := load(AudioContent.PATH) as AudioContent
	assert_bool(content.sounds.any(func(sound: SoundData) -> bool:
			return sound.id == AudioIds.ENEMY_STAGGER and not sound.streams.is_empty())).is_true()


func _killing_blow(enemy: Enemy) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = enemy.get_health().current
	return info
