extends GdUnitTestSuite
## The player's Interactor in M5 (M5 plan D9): the `dialogue` input block between dialogue_started and
## dialogue_ended, which neither releases nor is released by the inspect and transition blocks; a talk
## round trip through a stand-in dialogue box; and an absent NPC (PresenceCondition) is never a target.

const PLAYER_SCENE := "res://actors/player/player.tscn"
const NPC_SCENE := "res://actors/npcs/npc.tscn"
const FEET := Vector2(100, 100)
const MAX_FRAMES := 20
const FLAG := &"flag_test_present"

var _added_action: bool = false
var _world: Node2D
var _player: Player
var _interactor: Interactor
var _prompts: PackedStringArray = []
var _talks: int = 0


func before() -> void:
	if not InputMap.has_action(&"interact"):
		InputMap.add_action(&"interact")
		_added_action = true


func after() -> void:
	if _added_action:
		InputMap.erase_action(&"interact")


func before_test() -> void:
	GameState.reset()
	_prompts = []
	_talks = 0
	EventBus.interaction_prompt_changed.connect(_on_prompt)
	_world = Node2D.new()
	get_tree().root.add_child(_world)
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_world.add_child(_player)
	_player.place_at(FEET, Vector2i.DOWN)
	_interactor = _player.get_node(^"Interactor") as Interactor


func after_test() -> void:
	EventBus.interaction_prompt_changed.disconnect(_on_prompt)
	if EventBus.npc_talk_requested.is_connected(_stand_in_box):
		EventBus.npc_talk_requested.disconnect(_stand_in_box)
	_world.free()
	GameState.reset()


func _on_prompt(verb: String) -> void:
	_prompts.append(verb)


## What the DialogueBox does on a talk request (M5 plan D9), without the box.
func _stand_in_box(character_id: StringName, _dialogue: Resource, _start: String) -> void:
	_talks += 1
	EventBus.dialogue_started.emit(character_id)


## An NPC from the real scene at `offset` from the feet, optionally with a PresenceCondition on FLAG.
func _npc(offset: Vector2, conditional: bool) -> Npc:
	var npc := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	var character := CharacterData.new()
	character.id = &"char_test"
	npc.character = character
	npc.dialogue = Resource.new()
	npc.position = FEET + offset
	if conditional:
		var condition := ConditionData.new()
		condition.type = ConditionData.Type.FLAG_SET
		condition.subject = FLAG
		var presence := PresenceCondition.new()
		presence.conditions = [condition]
		npc.add_child(presence)
	_world.add_child(npc)
	return npc


func _await_until(condition: Callable) -> bool:
	for i: int in MAX_FRAMES:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _press_interact() -> void:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	get_tree().root.push_input(event)


func test_a_conversation_blocks_the_player_until_it_ends() -> void:
	EventBus.dialogue_started.emit(&"char_test")
	assert_bool(_player.is_input_enabled()).is_false()
	assert_int(_player.get_state()).is_equal(Player.State.INTERACTING)
	EventBus.dialogue_ended.emit(&"char_test")
	assert_bool(_player.is_input_enabled()).is_true()


func test_ending_a_conversation_does_not_release_a_transition_or_an_inspect() -> void:
	_player.block_input(&"transition")
	EventBus.dialogue_started.emit(&"char_test")
	EventBus.dialogue_ended.emit(&"char_test")
	assert_bool(_player.is_input_enabled()).is_false()
	_player.unblock_input(&"transition")
	assert_bool(_player.is_input_enabled()).is_true()

	EventBus.inspect_requested.emit(PackedStringArray(["One."]))
	EventBus.dialogue_started.emit(&"char_test")
	EventBus.dialogue_ended.emit(&"char_test")
	assert_bool(_player.is_input_enabled()).is_false()
	EventBus.inspect_closed.emit()
	assert_bool(_player.is_input_enabled()).is_true()


func test_closing_an_inspect_or_a_transition_does_not_end_the_conversation_block() -> void:
	EventBus.dialogue_started.emit(&"char_test")
	EventBus.inspect_closed.emit()
	_player.unblock_input(&"transition")
	assert_bool(_player.is_input_enabled()).is_false()
	EventBus.dialogue_ended.emit(&"char_test")
	assert_bool(_player.is_input_enabled()).is_true()


func test_talking_hides_the_prompt_and_ignores_presses_until_the_conversation_ends() -> void:
	EventBus.npc_talk_requested.connect(_stand_in_box)
	var npc := _npc(Vector2(0, 10), false)
	assert_bool(await _await_until(func() -> bool: return _interactor.target == npc.get_hook())).is_true()
	assert_str(_prompts[_prompts.size() - 1]).is_equal("Talk")
	_press_interact()
	assert_int(_talks).is_equal(1)
	assert_bool(_player.is_input_enabled()).is_false()
	assert_str(_prompts[_prompts.size() - 1]).is_equal("")
	_press_interact()  # the box owns the presses now
	assert_int(_talks).is_equal(1)
	EventBus.dialogue_ended.emit(&"char_test")
	assert_bool(_player.is_input_enabled()).is_true()
	assert_bool(await _await_until(func() -> bool: return _prompts[_prompts.size() - 1] == "Talk")).is_true()


## The NPC enters the tree in the same frame as the player, as on a location swap: an absence that
## zeroed the hook's layer then was never seen again by the Interactor (presence_condition.gd).
func test_an_absent_npc_is_not_a_target_until_it_appears() -> void:
	EventBus.npc_talk_requested.connect(_stand_in_box)
	var npc := _npc(Vector2(0, 10), true)
	for i: int in 5:
		await get_tree().physics_frame
	assert_object(_interactor.target).is_null()
	_press_interact()
	assert_int(_talks).is_equal(0)
	assert_array(Array(_prompts)).is_empty()
	# And the player walks through where it stands.
	assert_bool(_player.test_move(_player.global_transform, Vector2(0, 20))).is_false()

	GameState.set_flag(FLAG)
	assert_bool(await _await_until(func() -> bool: return _interactor.target == npc.get_hook())).is_true()
	assert_bool(_player.test_move(_player.global_transform, Vector2(0, 20))).is_true()

	GameState.clear_flag(FLAG)
	assert_bool(await _await_until(func() -> bool: return _interactor.target == null)).is_true()
	_press_interact()
	assert_int(_talks).is_equal(0)
	assert_array(Array(_prompts)).contains_exactly(["Talk", ""])
