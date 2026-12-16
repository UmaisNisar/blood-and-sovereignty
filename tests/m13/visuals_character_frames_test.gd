extends GdUnitTestSuite
## The slice characters' SpriteFrames (M13 plan H7): each has Adrian's layout (idle 4 frames and walk 6 frames
## in the rows down, up and right, 32×32 cells of its own sheets, feet on the bottom row); the two enemies also
## carry their react sheet's `staggered`, `defeated` and `wind_up` (art notes:
## `art_source/characters/SLICE_CHARACTER_NOTES.md`), which a framed enemy shows instead of the fallback poses,
## mirrored by its last left or right facing; the Senses tell reads the wind-up's own frame.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const S := EnemyBrain.State
const HOME := Vector2(200, 200)
const BODY := Vector2(0, -14)
## name → folder under actors/.
const CHARACTERS: Dictionary[String, String] = {
	"sable_quay_guard": "enemies", "sable_hold_keeper": "enemies", "ida": "npcs", "factor": "npcs",
	"hanne": "npcs", "bram": "npcs", "captive_seamstress": "npcs", "captive_dockhand_a": "npcs",
	"captive_dockhand_b": "npcs", "captive_sailor": "npcs", "captive_older_man": "npcs",
}
const ENEMIES: Array[String] = ["sable_quay_guard", "sable_hold_keeper"]
## The react sheet's rows, top to bottom.
const REACT_POSES: Array[StringName] = [&"staggered", &"defeated", &"wind_up"]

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


static func _frames(character: String) -> SpriteFrames:
	return load("res://actors/%s/%s_frames.tres" % [CHARACTERS[character], character]) as SpriteFrames


func test_every_character_has_adrians_layout_from_its_own_sheets() -> void:
	for character: String in CHARACTERS:
		var frames := _frames(character)
		assert_object(frames).override_failure_message(character).is_not_null()
		for row: String in ["down", "up", "right"]:
			for kind: Array in [["idle", 4, 6.0], ["walk", 6, 10.0]]:
				var animation := StringName("%s_%s" % [kind[0], row])
				var where := "%s %s" % [character, animation]
				assert_int(frames.get_frame_count(animation)).override_failure_message(where).is_equal(kind[1])
				assert_float(frames.get_animation_speed(animation)).override_failure_message(where).is_equal(kind[2])
				assert_bool(frames.get_animation_loop(animation)).override_failure_message(where).is_true()
				for i: int in frames.get_frame_count(animation):
					var texture := frames.get_frame_texture(animation, i) as AtlasTexture
					assert_str(texture.atlas.resource_path).override_failure_message(where) \
							.is_equal("res://assets/characters/%s/%s_%s.png" % [character, character, kind[0]])
					var image := texture.get_image()
					assert_object(image.get_size()).override_failure_message(where).is_equal(Vector2i(32, 32))
					assert_int(image.get_used_rect().end.y).override_failure_message(where + ": feet on row 31") \
							.is_equal(32)
		for row: int in REACT_POSES.size():
			var pose: StringName = REACT_POSES[row]
			var where := "%s %s" % [character, pose]
			assert_bool(frames.has_animation(pose)).override_failure_message(where).is_equal(character in ENEMIES)
			if frames.has_animation(pose):
				var texture := frames.get_frame_texture(pose, 0) as AtlasTexture
				assert_str(texture.atlas.resource_path).override_failure_message(where) 						.is_equal("res://assets/characters/%s/%s_react.png" % [character, character])
				assert_object(texture.region).override_failure_message(where).is_equal(Rect2(0, row * 32, 32, 32))


func test_a_framed_hold_keeper_staggers_and_falls_in_its_own_react_art() -> void:
	var frames := _frames("sable_hold_keeper")
	var player := _world.add_player(HOME + Vector2(-300, 0))
	player.targetable = false
	var enemy := _world.add_brawler(HOME, {"frames": frames, "stagger_seconds": 0.5})
	enemy.get_visuals().face(Vector2.LEFT)
	enemy.get_visuals().face(Vector2.DOWN)
	var hitbox := _world.add_hitbox(HOME + BODY)
	await _world.frames(2)
	await _world.swing(hitbox, 35)
	assert_int(enemy.get_state()).is_equal(S.STAGGERED)
	var sprite := enemy.get_sprite()
	# M14 §4D H6: the stagger shows its own "staggered" frame leaned by whole-pixel rows (a texture made from it, so
	# not the frame object itself), never the lying pose.
	assert_str(String(enemy.get_visuals().get_pose())).is_equal(String(EnemyLook.STAGGERED))
	assert_dict(enemy.get_visuals().get_stagger_pose()).is_not_empty()
	assert_object(sprite.texture).is_not_same(frames.get_frame_texture(&"defeated", 0))
	assert_vector(Vector2(sprite.texture.get_size())).is_equal(Vector2(frames.get_frame_texture(&"staggered", 0).get_size()))
	assert_bool(sprite.flip_h).override_failure_message("mirrored by the last left facing").is_true()
	assert_bool(sprite.region_enabled).override_failure_message("its own pose, not the fallback").is_false()
	await _world.swing(hitbox, 35)
	assert_bool(enemy.is_defeated()).is_true()
	# M14 §4G F1: the death's fall, then its own defeated art, moved only by the fall's slide along the blow.
	await _world.frames_until(func() -> bool: return not enemy.get_visuals().is_falling(), 60)
	assert_object(sprite.texture).is_same(frames.get_frame_texture(&"defeated", 0))
	assert_object(sprite.offset).is_equal(Vector2(-16, -32) + (enemy.get_visuals().get_fall_pose()["offset"] as Vector2))


func test_a_framed_quay_guard_winds_up_in_its_own_art_with_the_telegraph_and_the_tell() -> void:
	_senses = EnhancedSenses.new()
	get_tree().root.add_child(_senses)
	var frames := _frames("sable_quay_guard")
	_world.add_player(HOME + Vector2(-16, 0))
	var guard := _world.add_guard(HOME, {"frames": frames, "start_facing": Vector2.LEFT,
			"close_alarm_range": 40.0})
	await _world.frames_until(func() -> bool: return guard.get_state() == S.WIND_UP, 30)
	assert_int(guard.get_state()).is_equal(S.WIND_UP)
	var sprite := guard.get_sprite()
	# M14: A2's four-way wind-up (`wind_up_<row>`) wins over the row-less react pose; its right row is that pose
	# pixel for pixel (art_source/characters/M14_FRAME_NOTES.md).
	var wind_up := frames.get_frame_texture(&"wind_up_right", 0)
	assert_object(sprite.texture).override_failure_message("its own wind-up frame").is_same(wind_up)
	assert_bool(sprite.flip_h).override_failure_message("striking left: mirrored").is_true()
	assert_object(sprite.offset).is_equal(Vector2(-16, -32))
	assert_bool(guard.get_telegraph().visible).is_true()
	var rims := _senses.get_rims(guard)
	assert_int(rims.size()).is_equal(1)
	var used := wind_up.get_image().get_used_rect()
	assert_object(rims[0].drawn_rect.size).override_failure_message("the rim reads the wind-up frame") 			.is_equal(Vector2(used.size))
	await _world.frames_until(func() -> bool: return guard.get_state() == S.ATTACK, 60)
	assert_array(_senses.get_rims(guard)).override_failure_message("rim left after the wind-up").is_empty()
