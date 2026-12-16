extends GdUnitTestSuite
## M14 addendum 4 (H1; agent L; owner: "Hanne vanished when the talk ended"): a PresenceCondition with a `leave_path`
## walks its Npc out when the story moves it during the visit: it waits for the conversation to close, walks to the
## door, the door opens, it fades in the doorway, is absent, and the door closes. On arrival (a load, a location
## entered) it stays instant; without a path it is the old instant change; with an `arrive_path` it walks in. A change
## back mid-walk settles at once. Built on a small room in the tree with the real GameState.

const NPC_SCENE := "res://actors/npcs/npc.tscn"
const FLAG := &"flag_living_here"
const HOME := Vector2(100, 100)
const LEAVE: Array[Vector2] = [Vector2(60, 100), Vector2(60, 60)]
const ARRIVE: Array[Vector2] = [Vector2(60, 60), Vector2(60, 100), Vector2(100, 100)]


func before_test() -> void:
	GameState.reset()


func after_test() -> void:
	GameState.reset()


func test_entering_with_the_story_moved_on_is_instant() -> void:
	var room := _room(LEAVE, [])
	var npc: Npc = room["npc"]
	assert_bool(npc.visible).is_false()
	assert_bool((room["presence"] as PresenceCondition).is_staging()).is_false()
	assert_bool(Door.is_shown_open(room["prop"] as Node2D)).is_false()
	(room["root"] as Node).free()


func test_leaving_during_the_visit_waits_for_the_talk_then_walks_out_through_the_door() -> void:
	GameState.set_flag(FLAG)
	var room := _room(LEAVE, [])
	var npc: Npc = room["npc"]
	var presence: PresenceCondition = room["presence"]
	var door: Door = room["door"]
	var prop: Node2D = room["prop"]
	var opened: Array[int] = [0, 0]
	door.npc_opened.connect(func() -> void: opened[0] += 1)
	door.npc_closed.connect(func() -> void: opened[1] += 1)
	assert_bool(npc.visible).is_true()
	# The story moves her inside her own conversation (a consequence), as Hanne's briefing does.
	EventBus.dialogue_started.emit(&"char_living")
	GameState.clear_flag(FLAG)
	assert_bool(presence.is_present()).is_false()
	assert_bool(npc.visible).override_failure_message("she vanished at once").is_true()
	assert_bool(npc.get_hook().enabled).is_false()
	assert_int(npc.collision_layer).is_equal(0)
	await _frames(5)
	assert_object(npc.position).override_failure_message("she walked while the box was open").is_equal(HOME)
	EventBus.dialogue_ended.emit(&"char_living")
	assert_bool(await _until(func() -> bool: return Door.is_shown_open(prop))).is_true()
	assert_object(npc.position).is_equal(LEAVE[LEAVE.size() - 1])
	assert_bool(npc.visible).override_failure_message("gone before reaching the door").is_true()
	assert_int(opened[0]).is_equal(1)
	assert_bool(await _until(func() -> bool: return not npc.visible)).is_true()
	assert_bool(await _until(func() -> bool: return not presence.is_staging())).is_true()
	assert_bool(Door.is_shown_open(prop)).override_failure_message("the door stayed open").is_false()
	assert_int(opened[1]).is_equal(1)
	assert_float(npc.modulate.a).is_equal(1.0)
	# Back (the debug menu): at home, solid and talkable again, at once.
	GameState.set_flag(FLAG)
	assert_bool(npc.visible).is_true()
	assert_object(npc.position).is_equal(HOME)
	assert_int(npc.collision_layer).is_not_equal(0)
	assert_bool(npc.get_hook().enabled).is_true()
	(room["root"] as Node).free()


func test_without_a_path_it_is_the_old_instant_change() -> void:
	GameState.set_flag(FLAG)
	var room := _room([], [])
	var npc: Npc = room["npc"]
	GameState.clear_flag(FLAG)
	assert_bool(npc.visible).is_false()
	assert_bool((room["presence"] as PresenceCondition).is_staging()).is_false()
	(room["root"] as Node).free()


func test_arriving_during_the_visit_walks_in_from_the_door() -> void:
	var room := _room(LEAVE, ARRIVE)
	var npc: Npc = room["npc"]
	var prop: Node2D = room["prop"]
	assert_bool(npc.visible).is_false()
	GameState.set_flag(FLAG)
	assert_bool(npc.visible).is_true()
	assert_object(npc.position).is_equal(ARRIVE[0])
	assert_bool(Door.is_shown_open(prop)).is_true()
	assert_bool(npc.get_hook().enabled).override_failure_message("talkable before it got there").is_false()
	assert_bool(await _until(func() -> bool: return not (room["presence"] as PresenceCondition).is_staging())).is_true()
	assert_object(npc.position).is_equal(HOME)
	assert_bool(Door.is_shown_open(prop)).is_false()
	assert_bool(npc.get_hook().enabled).is_true()
	assert_int(npc.collision_layer).is_not_equal(0)
	(room["root"] as Node).free()


func test_a_change_back_mid_walk_settles_at_once() -> void:
	GameState.set_flag(FLAG)
	var room := _room(LEAVE, [])
	var npc: Npc = room["npc"]
	var prop: Node2D = room["prop"]
	GameState.clear_flag(FLAG)
	await _frames(2)
	GameState.set_flag(FLAG)
	assert_bool((room["presence"] as PresenceCondition).is_staging()).is_false()
	assert_bool(npc.visible).is_true()
	assert_bool(npc.get_hook().enabled).is_true()
	assert_int(npc.collision_layer).is_not_equal(0)
	assert_bool(Door.is_shown_open(prop)).is_false()
	await _frames(10)
	assert_bool(npc.visible).is_true()  # nothing left playing
	(room["root"] as Node).free()


## A room: the Npc at HOME with a PresenceCondition (present while FLAG is set) walking `leave` and `arrive`, and a
## Door with its prop at the paths' door end.
func _room(leave: Array[Vector2], arrive: Array[Vector2]) -> Dictionary:
	var root := Node2D.new()
	add_child(root)
	var prop := Node2D.new()
	prop.position = Vector2(60, 56)
	root.add_child(prop)
	var door := Door.new()
	root.add_child(door)
	door.visual = door.get_path_to(prop)
	var npc := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	var character := CharacterData.new()
	character.id = &"char_living"
	npc.character = character
	npc.dialogue = Resource.new()
	npc.walk_speed = 600.0
	npc.position = HOME
	var presence := PresenceCondition.new()
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = FLAG
	var conditions: Array[ConditionData] = [condition]
	presence.conditions = conditions
	presence.leave_path = PackedVector2Array(leave)
	presence.arrive_path = PackedVector2Array(arrive)
	presence.doorway_seconds = 0.1
	npc.add_child(presence)
	root.add_child(npc)
	presence.exit_door = presence.get_path_to(door)
	return {"root": root, "npc": npc, "presence": presence, "door": door, "prop": prop}


func _until(check: Callable, frames: int = 300) -> bool:
	for i: int in frames:
		if check.call():
			return true
		await get_tree().process_frame
	return bool(check.call())


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame
