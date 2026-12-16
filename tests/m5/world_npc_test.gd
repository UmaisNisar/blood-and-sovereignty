extends GdUnitTestSuite
## Npc (TDD §9; M5 plan D8, D12): the scene's body and hook, the hook set up from the NPC's exports, the
## three-argument talk request, missing content, the greybox figure, and the player colliding with an NPC.

const NPC_SCENE := "res://actors/npcs/npc.tscn"
const PLAYER_SCENE := "res://actors/player/player.tscn"
const NPC_LAYER := 1 << 2
const WORLD_LAYER := 1
## Art Bible §3.1 core ramps: Night, Stone, Crimson, Candle, Wood, Moss, Bone.
const PALETTE: Array[String] = [
	"0b0e1a", "141b2d", "1e2a44", "2b3b5c", "3d5278", "5a7096", "8397b8",
	"2a2c33", "3f424c", "5c606b", "858a94", "b4b8bf",
	"3a0a12", "5e0f1c", "8c1a2b", "b8293d", "e04a5a",
	"4a2a14", "8a4a1c", "c9741f", "f0a033", "ffd27a", "fff1c9",
	"2e1e1a", "4a3026", "6b4636", "8e6248",
	"1f3a33", "2f5a4a", "5e8c6a",
	"b9ae98", "e8dcc4", "f6f0e2",
]

var _world: Node2D
## One entry per talk request: [character_id, dialogue, start].
var _talked: Array[Array] = []


func before_test() -> void:
	GameState.reset()
	_talked = []
	EventBus.npc_talk_requested.connect(_on_talk)
	_world = Node2D.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	EventBus.npc_talk_requested.disconnect(_on_talk)
	_world.free()
	GameState.reset()


func _on_talk(character_id: StringName, dialogue: Resource, start: String) -> void:
	_talked.append([character_id, dialogue, start])


## An NPC from the real scene, not yet in the tree. An empty `character_id` leaves `character` null.
func _npc(character_id: StringName, dialogue: Resource, start: String) -> Npc:
	var npc := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	if character_id != &"":
		var character := CharacterData.new()
		character.id = character_id
		npc.character = character
	npc.dialogue = dialogue
	npc.dialogue_start = start
	return npc


func test_scene_is_a_feet_body_on_the_npc_layer_with_a_talk_hook() -> void:
	var npc := _npc(&"char_test", Resource.new(), "")
	_world.add_child(npc)
	assert_int(npc.collision_layer).is_equal(NPC_LAYER)
	assert_int(npc.collision_mask).is_equal(WORLD_LAYER)
	assert_int(npc.motion_mode).is_equal(CharacterBody2D.MOTION_MODE_FLOATING)
	assert_int(npc.behaviour).is_equal(Npc.Behaviour.IDLE)
	# The same 10×6 px feet capsule as the player, standing on the origin.
	var feet := npc.get_node(^"FeetShape") as CollisionShape2D
	var capsule := feet.shape as CapsuleShape2D
	assert_float(capsule.radius).is_equal(3.0)
	assert_float(capsule.height).is_equal(10.0)
	assert_vector(feet.position).is_equal(Vector2(0, -3))
	assert_float(feet.rotation).is_equal_approx(PI / 2.0, 0.0001)
	var hook := npc.get_hook()
	assert_object(hook).is_not_null()
	assert_str(hook.verb).is_equal("Talk")
	assert_int(hook.collision_layer).is_equal(Interactable.INTERACT_LAYER_BIT)
	assert_vector(hook.position).is_equal(Vector2.ZERO)  # its point of use is the NPC's feet
	var talk_shape := hook.get_node(^"TalkShape") as CollisionShape2D
	var covered := Rect2(talk_shape.position - (talk_shape.shape as RectangleShape2D).size / 2.0,
			(talk_shape.shape as RectangleShape2D).size)
	assert_bool(covered.has_point(Vector2.ZERO)).is_true()


func test_ready_sets_the_hook_from_the_exports() -> void:
	var conversation := Resource.new()
	var npc := _npc(&"char_test", conversation, "intro")
	_world.add_child(npc)
	var hook := npc.get_hook()
	assert_str(String(hook.character_id)).is_equal("char_test")
	assert_object(hook.dialogue).is_same(conversation)
	assert_str(hook.dialogue_start).is_equal("intro")


func test_using_the_hook_sends_the_three_argument_talk_request() -> void:
	var conversation := Resource.new()
	var npc := _npc(&"char_test", conversation, "intro")
	_world.add_child(npc)
	var actor := auto_free(Node2D.new()) as Node2D
	npc.get_hook().interact(actor)
	assert_int(_talked.size()).is_equal(1)
	assert_str(String(_talked[0][0])).is_equal("char_test")
	assert_object(_talked[0][1]).is_same(conversation)
	assert_str(_talked[0][2]).is_equal("intro")


func test_without_a_dialogue_the_hook_warns_and_sends_nothing() -> void:
	var npc := _npc(&"char_test", null, "intro")
	_world.add_child(npc)
	var actor := auto_free(Node2D.new()) as Node2D
	await assert_error(func() -> void: npc.get_hook().interact(actor)) \
			.is_push_warning("NpcHook 'NpcHook' (char_test) has no dialogue.")
	assert_array(_talked).is_empty()


func test_without_a_character_the_npc_warns_and_its_hook_sends_nothing() -> void:
	var npc := _npc(&"", Resource.new(), "intro")
	await assert_error(func() -> void: _world.add_child(npc)) \
			.is_push_warning("Npc 'Npc' has no character.")
	var actor := auto_free(Node2D.new()) as Node2D
	await assert_error(func() -> void: npc.get_hook().interact(actor)) \
			.is_push_warning("NpcHook 'NpcHook' has no character_id.")
	assert_array(_talked).is_empty()


## M5 plan D12: whole-pixel rects, 12×32 px standing on the origin, a darker head over a lighter body,
## every colour from the palette.
func test_the_greybox_figure_is_adrians_size_in_palette_colours() -> void:
	var figure := Npc.HEAD_OUTLINE.merge(Npc.BODY_OUTLINE)
	assert_that(figure).is_equal(Rect2i(-6, -32, 12, 32))
	assert_bool(Npc.HEAD_OUTLINE.encloses(Npc.HEAD_FILL)).is_true()
	assert_bool(Npc.BODY_OUTLINE.encloses(Npc.BODY_FILL)).is_true()
	assert_int(Npc.HEAD_OUTLINE.end.y).is_less_equal(Npc.BODY_OUTLINE.position.y + 1)
	var npc := auto_free(_npc(&"char_test", null, "")) as Npc
	assert_float(npc.head_colour.get_luminance()).is_less(npc.body_colour.get_luminance())
	for colour: Color in [npc.head_colour, npc.body_colour, Npc.OUTLINE_COLOUR]:
		assert_array(PALETTE).contains([colour.to_html(false)])


func test_the_player_collides_with_an_npc() -> void:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_world.add_child(player)
	player.place_at(Vector2(100, 100), Vector2i.UP)
	var npc := _npc(&"char_test", Resource.new(), "")
	npc.position = Vector2(100, 88)
	_world.add_child(npc)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_bool(player.test_move(player.global_transform, Vector2(0, -20))).is_true()
	assert_bool(player.test_move(player.global_transform, Vector2(0, 20))).is_false()
