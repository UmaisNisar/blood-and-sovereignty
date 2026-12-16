extends GdUnitTestSuite
## M14 addendum 4 (H4, H2; agent L): routines and reactions.
## - Npc actions: `gesture_<facing>` / `startle_<facing>` play once when the frames have them; otherwise the figure hops
##   a few whole pixels; either way `action_finished` follows.
## - NpcRoutine: walks its stops in order (deterministic), faces each stop's way, gestures where told; holds while
##   Adrian stands close (turning to him) and while its conversation is open.
## - NpcWitness: a blow landing in hearing range with a clear line of sight sets `flag_seen_fight_<id>`, a body in view
##   `flag_seen_body_<id>` (registered flags only), and the Npc startles and turns to it; a wall in between, or range,
##   and nothing happens (never omniscient). Bars it can see through are left out of the ray. A plain figure (the
##   hold's Bram) sets its `character_id`'s flag.

const NPC_SCENE := "res://actors/npcs/npc.tscn"
const WHO := &"char_living_witness"
const FIGHT_FLAG := &"flag_seen_fight_char_living_witness"
const BODY_FLAG := &"flag_seen_body_char_living_witness"

var _root: Node2D = null


func before_test() -> void:
	GameState.reset()
	_root = Node2D.new()
	add_child(_root)


func after_test() -> void:
	_root.free()
	GameState.reset()


func test_an_action_plays_its_animation_or_falls_back_to_a_hop() -> void:
	var framed := _npc(Vector2(40, 40))
	framed.frames = _sprite_frames(true)
	var finished: Array[int] = [0]
	framed.action_finished.connect(func() -> void: finished[0] += 1)
	var seconds: float = framed.play_action(Npc.GESTURE)
	assert_str(String(framed.get_action())).is_equal("gesture_down")
	assert_float(seconds).is_equal_approx(0.4, 0.001)  # 2 frames at 5 fps
	assert_int(framed.get_hop_offset()).is_equal(0)
	assert_bool(await _until(func() -> bool: return finished[0] == 1)).is_true()
	assert_str(String(framed.get_action())).is_empty()
	var plain := _npc(Vector2(80, 40))
	plain.frames = _sprite_frames(false)  # V hasn't drawn its startle yet
	plain.play_action(Npc.STARTLE)
	assert_str(String(plain.get_action())).is_empty()
	await get_tree().process_frame
	assert_int(plain.get_hop_offset()).is_equal(Npc.STARTLE_HOP_PIXELS)
	assert_bool(await _until(func() -> bool: return not plain.is_acting())).is_true()
	assert_int(plain.get_hop_offset()).is_equal(0)


func test_a_routine_walks_its_stops_faces_and_gestures() -> void:
	var npc := _npc(Vector2(40, 40))
	var routine := _routine(npc, [Vector2(40, 40), Vector2(80, 40)], [0.05, 0.05], [Vector2.UP, Vector2.DOWN], [1])
	var gestured: Array[int] = [0]
	npc.action_finished.connect(func() -> void: gestured[0] += 1)
	var at_second := func() -> bool: return routine.current_stop() == 1 and npc.position == Vector2(80, 40)
	assert_bool(await _until(at_second)).is_true()
	await get_tree().process_frame  # the arrival is handled on the routine's next frame
	assert_object(npc.start_facing).is_equal(Vector2.DOWN)
	assert_bool(await _until(func() -> bool: return gestured[0] >= 1)).is_true()
	var back_home := func() -> bool: return routine.current_stop() == 0 and npc.position == Vector2(40, 40)
	assert_bool(await _until(back_home)).is_true()
	await get_tree().process_frame
	assert_object(npc.start_facing).is_equal(Vector2.UP)


func test_a_routine_holds_while_adrian_is_close_and_while_it_talks() -> void:
	var npc := _npc(Vector2(40, 40))
	var routine := _routine(npc, [Vector2(40, 40), Vector2(140, 40)], [0.05, 0.05], [], [])
	var adrian := Node2D.new()
	adrian.add_to_group(&"player")
	adrian.position = Vector2(40, 70)
	_root.add_child(adrian)
	await _frames(20)
	assert_object(npc.position).override_failure_message("walked off while approached").is_equal(Vector2(40, 40))
	assert_bool(routine.is_held()).is_true()
	assert_object(npc.start_facing).is_equal(Vector2.DOWN)  # turned to him
	adrian.position = Vector2(400, 400)
	assert_bool(await _until(func() -> bool: return npc.position != Vector2(40, 40))).is_true()
	routine.hold(NpcRoutine.TALK)
	var stopped_at: Vector2 = npc.position
	await _frames(10)
	assert_object(npc.position).is_equal(stopped_at)
	adrian.free()


func test_a_blow_in_sight_and_earshot_is_witnessed() -> void:
	var npc := _npc(Vector2(40, 40))
	var witness := _witness(npc)
	var startled: Array[int] = [0]
	npc.action_finished.connect(func() -> void: startled[0] += 1)
	await _physics()
	_blow(Vector2(140, 40))
	assert_bool(GameState.has_flag(FIGHT_FLAG)).is_true()
	assert_bool(GameState.has_flag(BODY_FLAG)).is_false()
	assert_bool(witness.is_reacting()).is_true()
	assert_object(npc.start_facing).is_equal(Vector2.RIGHT)
	assert_bool(await _until(func() -> bool: return startled[0] == 1)).is_true()


func test_out_of_earshot_or_behind_a_wall_nothing_is_known() -> void:
	var npc := _npc(Vector2(40, 40))
	var witness := _witness(npc)
	var wall := _wall(Rect2(90, 20, 8, 60))
	await _physics()
	_blow(Vector2(40, 40 + witness.hearing_radius + 10.0))
	_blow(Vector2(140, 40))  # in range, but the wall is between
	assert_bool(GameState.has_flag(FIGHT_FLAG)).is_false()
	assert_bool(witness.is_reacting()).is_false()
	# Bars it can see through (the hold's pen): left out of the ray.
	var paths: Array[NodePath] = [witness.get_path_to(wall)]
	witness.see_through = paths
	_blow(Vector2(140, 40))
	assert_bool(GameState.has_flag(FIGHT_FLAG)).is_true()


func test_a_body_in_view_is_seen_once_and_only_registered_flags_are_set() -> void:
	var npc := _npc(Vector2(40, 40))
	var witness := _witness(npc)
	var seen: Array[StringName] = []
	witness.witnessed.connect(func(kind: StringName, _point: Vector2) -> void: seen.append(kind))
	var body := Node2D.new()
	body.position = Vector2(100, 60)
	body.add_to_group(Enemy.BODY_GROUP)
	_root.add_child(body)
	assert_bool(await _until(func() -> bool: return GameState.has_flag(BODY_FLAG))).is_true()
	await _frames(30)
	assert_array(seen).contains_exactly([NpcWitness.BODY])
	# Another character whose flag isn't registered: it still reacts, but writes no state nobody can read.
	var other := _npc(Vector2(200, 200))
	(other.character as CharacterData).id = &"char_living_unregistered"
	var other_witness := _witness(other)
	await _physics()
	_blow(Vector2(220, 200))
	assert_bool(other_witness.is_reacting()).is_true()
	assert_bool(GameState.has_flag(&"flag_seen_fight_char_living_unregistered")).is_false()


func test_a_plain_figure_sets_its_characters_flag() -> void:
	var figure := AnimatedSprite2D.new()
	figure.position = Vector2(40, 40)
	var witness := NpcWitness.new()
	witness.character_id = WHO
	witness.flag_registry = _registry()
	figure.add_child(witness)
	_root.add_child(figure)
	await _physics()
	_blow(Vector2(100, 40))
	assert_bool(GameState.has_flag(FIGHT_FLAG)).is_true()
	assert_bool(witness.is_reacting()).is_false()  # nothing to play on a figure


func _npc(at: Vector2) -> Npc:
	var npc := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	var character := CharacterData.new()
	character.id = WHO
	npc.character = character
	npc.dialogue = Resource.new()
	npc.walk_speed = 400.0
	npc.position = at
	_root.add_child(npc)
	return npc


func _routine(npc: Npc, stops: Array[Vector2], waits: Array[float], facings: Array[Vector2], gestures: Array[int])\
		-> NpcRoutine:
	var routine := NpcRoutine.new()
	routine.stops = PackedVector2Array(stops)
	routine.waits = PackedFloat32Array(waits)
	routine.facings = PackedVector2Array(facings)
	routine.gestures = PackedInt32Array(gestures)
	routine.resume_seconds = 0.05
	npc.add_child(routine)
	return routine


func _witness(npc: Npc) -> NpcWitness:
	var witness := NpcWitness.new()
	witness.flag_registry = _registry()
	witness.stare_seconds = 0.2
	npc.add_child(witness)
	return witness


func _registry() -> IdRegistry:
	var registry := IdRegistry.new()
	var ids: Array[StringName] = [FIGHT_FLAG, BODY_FLAG]
	registry.ids = ids
	return registry


func _wall(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = CombatLayers.WORLD
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	body.add_child(shape)
	_root.add_child(body)
	return body


## A blow landing at `at` (feet): the signal every Hurtbox sends.
func _blow(at: Vector2) -> void:
	var target := Node2D.new()
	target.position = at
	target.add_child(Health.new())
	(target.get_child(0) as Node).name = "Health"
	var hurtbox := Hurtbox.new()
	target.add_child(hurtbox)
	_root.add_child(target)
	EventBus.hit_landed.emit(DamageInfo.new(), hurtbox)
	target.free()


func _sprite_frames(with_idle_gesture: bool) -> SpriteFrames:
	var frames := SpriteFrames.new()
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var texture := ImageTexture.create_from_image(image)
	frames.add_animation(&"idle_down")
	frames.add_frame(&"idle_down", texture)
	if with_idle_gesture:
		frames.add_animation(&"gesture_down")
		frames.set_animation_loop(&"gesture_down", false)
		frames.set_animation_speed(&"gesture_down", 5.0)
		frames.add_frame(&"gesture_down", texture)
		frames.add_frame(&"gesture_down", texture)
	return frames


func _physics() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame


func _until(check: Callable, frames: int = 300) -> bool:
	for i: int in frames:
		if check.call():
			return true
		await get_tree().process_frame
	return bool(check.call())


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame
