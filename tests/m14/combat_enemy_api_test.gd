extends GdUnitTestSuite
## The enemy's hit reaction (M14 F9) with agent A2's frames. §4C G2 removed Blood Bolt and Predatory Grasp, and with
## them the enemy API they used (`interrupt`, `pull_toward`, `grasp_resistance`) and that API's tests (agent E, at the
## lead's request); what stays is the flinch every surviving hit shows: a framed keeper plays its `interrupted_*`
## frames over the figure (no 2 px jolt), then its stance again.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const POST := Vector2(200, 200)

var _world: World


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()


func test_the_removed_ability_api_is_gone() -> void:
	var keeper := _world.add_brawler(POST)
	for member: StringName in [&"interrupt", &"pull_toward", &"is_being_pulled"]:
		assert_bool(keeper.has_method(member)).override_failure_message("%s is still there" % member).is_false()
	assert_bool(&"grasp_resistance" in keeper).is_false()
	assert_bool(keeper.get_brain().has_method(&"on_grasped")).is_false()


func test_a_framed_keeper_shows_a2s_interrupted_frames_on_a_hit_then_its_stance_again() -> void:
	var frames := load("res://actors/enemies/sable_hold_keeper_frames.tres") as SpriteFrames
	var keeper := _world.add_brawler(POST, {"frames": frames})
	await _world.frames(2)
	assert_bool(await _world.swing(_world.add_hitbox(POST + Vector2(0, -14), Vector2(12, 12)), 5)).is_true()
	var flinch := String(keeper.get_visuals().flinch_animation())
	assert_bool(flinch.begins_with("interrupted_")).override_failure_message("flinch: '%s'" % flinch).is_true()
	assert_object(keeper.get_sprite().texture).is_same(frames.get_frame_texture(StringName(flinch), 0))
	# M14 §4G F1: the frames carry the jolt, and the figure also recoils FLINCH_FRAMED_PIXELS along the blow (away
	# from the attacker; the swing goes right). Before F1 the framed flinch had no direction.
	assert_vector(keeper.get_sprite().position).override_failure_message("a 1 px recoil along the blow").is_equal(
			Vector2.RIGHT * EnemyVisuals.FLINCH_FRAMED_PIXELS)
	await _world.frames(25)
	assert_str(String(keeper.get_visuals().flinch_animation())).is_empty()
	assert_vector(keeper.get_sprite().position).override_failure_message("back in place after the flinch") \
			.is_equal(Vector2.ZERO)
