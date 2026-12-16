extends GdUnitTestSuite
## M14 world (plan E6; owner R10): StoryExit, a character's exit staged on screen when the story moves them during
## the visit, and simply applied when the location is entered with the story already moved on. Built on a small
## location in the tree (a walker with a hook, an aftermath and a chair), with the real GameState.

const FLAG := &"flag_slice_factor_deceived"
const PLAYER_SCENE := "res://actors/player/player.tscn"

var _talks: Array[Array] = []


func before_test() -> void:
	GameState.reset()
	_talks.clear()
	EventBus.npc_talk_requested.connect(_on_talk)


func after_test() -> void:
	EventBus.npc_talk_requested.disconnect(_on_talk)
	GameState.reset()


func test_entering_with_the_story_moved_on_applies_the_exit_at_once() -> void:
	GameState.set_flag(FLAG)
	var made := await _scene(StoryExit.Mode.FADE)
	var exit: StoryExit = made["exit"]
	assert_bool(exit.is_present()).is_false()
	assert_bool((made["walker"] as Node2D).visible).is_false()
	assert_bool((made["hook"] as Interactable).enabled).is_false()
	assert_bool((made["aftermath"] as Node2D).visible).is_true()
	assert_bool((made["look"] as Interactable).enabled).is_true()
	assert_bool((made["chair"] as Node2D).visible).is_false()
	assert_array(_talks).is_empty()  # no fade, no lines on a later visit
	_free(made)


func test_before_the_story_moves_the_aftermath_is_hidden() -> void:
	var made := await _scene(StoryExit.Mode.FADE)
	assert_bool((made["exit"] as StoryExit).is_present()).is_true()
	assert_bool((made["aftermath"] as Node2D).visible).is_false()
	assert_bool((made["look"] as Interactable).enabled).is_false()
	assert_bool((made["chair"] as Node2D).visible).is_true()
	_free(made)


func test_a_walk_out_waits_for_the_conversation_then_walks_to_the_stair() -> void:
	var made := await _scene(StoryExit.Mode.WALK)
	var exit: StoryExit = made["exit"]
	var walker: Node2D = made["walker"]
	EventBus.dialogue_started.emit(&"char_x")
	GameState.set_flag(FLAG)  # inside the conversation, as the dialogue's consequence does
	await _frames(10)
	assert_bool(exit.is_present()).is_true()
	assert_bool(walker.visible).is_true()
	assert_vector(walker.position).is_equal(Vector2(40, 40))  # nothing moves while the box is open
	EventBus.dialogue_ended.emit(&"char_x")
	await _frames(3)
	assert_bool(exit.is_playing()).is_true()
	assert_bool((made["hook"] as Interactable).enabled).is_false()  # no talking to a man on his way out
	assert_int((walker as CollisionObject2D).collision_layer).is_equal(0)  # never blocks Adrian on the way
	assert_bool(await _until(func() -> bool: return not exit.is_present(), 4000)).is_true()
	assert_vector(walker.position).is_equal(Vector2(40, 0))
	assert_bool(walker.visible).is_false()
	_free(made)


func test_a_fade_hides_him_shows_the_aftermath_and_plays_the_lines() -> void:
	var made := await _scene(StoryExit.Mode.FADE)
	var exit: StoryExit = made["exit"]
	EventBus.dialogue_started.emit(&"char_x")
	GameState.set_flag(FLAG)
	await _frames(10)
	assert_bool((made["aftermath"] as Node2D).visible).is_false()
	EventBus.dialogue_ended.emit(&"char_x")
	assert_bool(await _until(func() -> bool: return not _talks.is_empty(), 4000)).is_true()
	assert_bool(exit.is_present()).is_false()
	assert_bool((made["walker"] as Node2D).visible).is_false()
	assert_bool((made["aftermath"] as Node2D).visible).is_true()
	assert_bool((made["chair"] as Node2D).visible).is_false()
	assert_array(_talks).is_equal([[&"char_adrian", "after_title"]])
	_free(made)


## M14 review (soft-lock): the fade holds Adrian's input; if the location goes away mid-fade (a load from the pause
## menu frees it), the hold must go with it, or Adrian is stuck in the next place.
func test_freeing_the_location_mid_fade_gives_adrian_his_input_back() -> void:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	var made := await _scene(StoryExit.Mode.FADE)
	(made["exit"] as StoryExit).fade_seconds = 5.0
	GameState.set_flag(FLAG)
	assert_bool(await _until(func() -> bool: return not player.is_input_enabled(), 2000)).is_true()
	_free(made)  # mid-fade
	await _frames(2)
	assert_bool(player.is_input_enabled()).is_true()
	remove_child(player)
	player.free()


## The same when a transition starts mid-fade (the router takes the player elsewhere).
func test_a_transition_mid_fade_gives_adrian_his_input_back() -> void:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	add_child(player)
	var made := await _scene(StoryExit.Mode.FADE)
	(made["exit"] as StoryExit).fade_seconds = 5.0
	GameState.set_flag(FLAG)
	assert_bool(await _until(func() -> bool: return not player.is_input_enabled(), 2000)).is_true()
	SceneRouter.transition_started.emit()
	assert_bool(player.is_input_enabled()).is_true()
	_free(made)
	remove_child(player)
	player.free()


# --- Helpers --------------------------------------------------------------------------------------------

## A location with a walker (a body with a hook) at (40, 40), its StoryExit on FLAG, an aftermath (hidden until he
## goes, with a look) and a chair (gone with him).
func _scene(mode: StoryExit.Mode) -> Dictionary:
	var location := Location.new()
	location.location_id = &"loc_test_story_exit"
	var sorted := Node2D.new()
	sorted.name = "Sorted"
	location.add_child(sorted)
	var walker := CharacterBody2D.new()
	walker.name = "Walker"
	walker.position = Vector2(40, 40)
	walker.collision_layer = 4
	sorted.add_child(walker)
	var hook := NpcHook.new()
	hook.name = "NpcHook"
	walker.add_child(hook)
	var aftermath := Node2D.new()
	aftermath.name = "Aftermath"
	sorted.add_child(aftermath)
	var look := Inspectable.new()
	look.name = "Look"
	look.lines = PackedStringArray(["Ink."])
	aftermath.add_child(look)
	var chair := Node2D.new()
	chair.name = "Chair"
	sorted.add_child(chair)
	var exit := StoryExit.new()
	exit.name = "Exit"
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = FLAG
	condition.negate = true
	exit.conditions = [condition]
	exit.mode = mode
	exit.walk_path = PackedVector2Array([Vector2(40, 0)])
	exit.walk_speed = 200.0
	exit.vanish_seconds = 0.05
	exit.fade_seconds = 0.05
	exit.reveal = [NodePath("../../Aftermath")]
	exit.conceal = [NodePath("../../Chair")]
	exit.after_dialogue = load("res://content/dialogue/slice_warehouse.dialogue")
	exit.after_title = "after_title"
	walker.add_child(exit)
	add_child(location)
	await _frames(3)
	return {"location": location, "walker": walker, "hook": hook, "aftermath": aftermath, "look": look,
			"chair": chair, "exit": exit}


func _free(made: Dictionary) -> void:
	var location: Node = made["location"]
	remove_child(location)
	location.free()


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _until(done: Callable, limit_ms: int) -> bool:
	var deadline: int = Time.get_ticks_msec() + limit_ms
	while Time.get_ticks_msec() < deadline:
		if bool(done.call()):
			return true
		await get_tree().process_frame
	return bool(done.call())


func _on_talk(character_id: StringName, _dialogue: Resource, start: String) -> void:
	_talks.append([character_id, start])
