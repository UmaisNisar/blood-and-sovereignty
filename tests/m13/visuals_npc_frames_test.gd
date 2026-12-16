extends GdUnitTestSuite
## Optional sprite frames on NPCs (M13 plan H7): without `frames` the NPC keeps its greybox figure and gains no
## sprite; with frames a `Sprite` child shows the idle animation in the row of `start_facing` (left mirrored),
## animates, and plays walk while `walking`. Fixture frames: Adrian's sheets. No fixed sleeps.

const NPC_SCENE: PackedScene = preload("res://actors/npcs/npc.tscn")
const FRAMES: SpriteFrames = preload("res://tests/m13/fixtures/visuals_frames.tres")

var _world: Node2D


func before_test() -> void:
	_world = Node2D.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	_world.free()


func _npc(settings: Dictionary = {}) -> Npc:
	var npc := NPC_SCENE.instantiate() as Npc
	npc.character = CharacterData.new()
	npc.character.id = &"char_visuals_test"
	for key: String in settings:
		npc.set(key, settings[key])
	_world.add_child(npc)
	return npc


func _until(done: Callable, cap: int) -> void:
	var waited: int = 0
	while not bool(done.call()) and waited < cap:
		await get_tree().process_frame
		waited += 1


func test_without_frames_it_keeps_the_greybox_figure_and_no_sprite() -> void:
	var npc := _npc()
	await get_tree().process_frame
	assert_object(npc.frames).is_null()
	assert_object(npc.get_look()).is_null()
	assert_object(npc.get_sprite()).is_null()
	assert_object(npc.get_node_or_null(^"Sprite")).is_null()
	assert_bool(npc.is_processing()).override_failure_message("a greybox NPC must not process").is_false()
	assert_array(npc.get_children().map(func(child: Node) -> String: return String(child.name))) \
			.contains_exactly(["FeetShape", "NpcHook"])


func test_with_frames_it_idles_in_the_row_of_its_facing_and_animates() -> void:
	var npc := _npc({"frames": FRAMES, "start_facing": Vector2.LEFT})
	var sprite := npc.get_sprite()
	var look := npc.get_look()
	assert_object(sprite).is_not_null()
	assert_object(npc.get_node_or_null(^"Sprite")).is_same(sprite)
	assert_object(sprite.owner).override_failure_message("never saved in a scene").is_null()
	assert_str(String(look.animation)).is_equal("idle_right")
	assert_bool(sprite.flip_h).is_true()
	assert_object(sprite.texture).is_same(FRAMES.get_frame_texture(&"idle_right", 0))
	assert_object(sprite.get_rect().end).override_failure_message("feet on the origin").is_equal(Vector2(16, 0))
	await _until(func() -> bool: return look.frame != 0, 30)
	assert_int(look.frame).override_failure_message("the idle doesn't animate").is_not_equal(0)
	assert_object(sprite.texture).is_same(FRAMES.get_frame_texture(&"idle_right", look.frame))


func test_with_frames_it_walks_while_walking_and_faces_up_or_down() -> void:
	var npc := _npc({"frames": FRAMES, "start_facing": Vector2.UP})
	assert_str(String(npc.get_look().animation)).is_equal("idle_up")
	assert_bool(npc.get_sprite().flip_h).is_false()
	npc.walking = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(String(npc.get_look().animation)).is_equal("walk_up")
	npc.start_facing = Vector2.DOWN
	await get_tree().process_frame
	await get_tree().process_frame
	assert_str(String(npc.get_look().animation)).is_equal("walk_down")
	assert_object(npc.get_sprite().texture).is_same(
			FRAMES.get_frame_texture(&"walk_down", npc.get_look().frame))


func test_clearing_the_frames_brings_the_greybox_back() -> void:
	var npc := _npc({"frames": FRAMES})
	assert_object(npc.get_sprite()).is_not_null()
	npc.frames = null
	await get_tree().process_frame
	assert_object(npc.get_sprite()).is_null()
	assert_object(npc.get_look()).is_null()
	assert_object(npc.get_node_or_null(^"Sprite")).is_null()
