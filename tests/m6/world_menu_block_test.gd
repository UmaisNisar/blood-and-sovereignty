extends GdUnitTestSuite
## The Interactor's menu blocks (M6 plan D7, §4 shared facts): `EventBus.menu_opened(id)` blocks the player
## with `&"menu_<id>"` and hides the prompt; `menu_closed(id)` releases only that block. Menus open at the
## same time don't release each other, and none of them releases (or is released by) the inspect, dialogue
## or transition blocks.

const PLAYER_SCENE := "res://actors/player/player.tscn"
const FEET := Vector2(100, 100)
const MAX_FRAMES := 20

var _world: Node2D
var _player: Player
var _prompts: PackedStringArray = []


func before_test() -> void:
	GameState.reset()
	_prompts = PackedStringArray()
	EventBus.interaction_prompt_changed.connect(_on_prompt)
	_world = Node2D.new()
	get_tree().root.add_child(_world)
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_world.add_child(_player)
	_player.place_at(FEET, Vector2i.DOWN)


func after_test() -> void:
	EventBus.interaction_prompt_changed.disconnect(_on_prompt)
	_world.free()
	GameState.reset()


func _on_prompt(verb: String) -> void:
	_prompts.append(verb)


func test_the_block_reason_is_menu_and_the_id() -> void:
	assert_str(String(Interactor.menu_block(&"pause"))).is_equal("menu_pause")
	assert_str(String(Interactor.menu_block(&"debug"))).is_equal("menu_debug")


func test_a_menu_blocks_the_player_until_it_closes() -> void:
	EventBus.menu_opened.emit(&"pause")
	assert_bool(_player.is_input_enabled()).is_false()
	EventBus.menu_closed.emit(&"pause")
	assert_bool(_player.is_input_enabled()).is_true()


func test_closing_another_menu_does_not_release_this_one() -> void:
	EventBus.menu_opened.emit(&"pause")
	EventBus.menu_opened.emit(&"load")
	EventBus.menu_closed.emit(&"load")
	assert_bool(_player.is_input_enabled()).is_false()
	EventBus.menu_closed.emit(&"debug")  # never opened: releases nothing
	assert_bool(_player.is_input_enabled()).is_false()
	EventBus.menu_closed.emit(&"pause")
	assert_bool(_player.is_input_enabled()).is_true()


func test_menus_and_the_other_blocks_do_not_release_each_other() -> void:
	for other: StringName in [&"transition", &"inspect", &"dialogue"]:
		_hold(other)
		EventBus.menu_opened.emit(&"save")
		EventBus.menu_closed.emit(&"save")
		assert_bool(_player.is_input_enabled()).override_failure_message("menu released %s" % other).is_false()
		EventBus.menu_opened.emit(&"save")
		_release(other)
		assert_bool(_player.is_input_enabled()).override_failure_message("%s released the menu" % other).is_false()
		EventBus.menu_closed.emit(&"save")
		assert_bool(_player.is_input_enabled()).is_true()


func test_opening_a_menu_hides_the_prompt_and_closing_it_brings_it_back() -> void:
	var target := Interactable.new()
	target.verb = "Rest"
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(8, 8)
	shape.shape = box
	target.add_child(shape)
	target.position = FEET + Vector2(0, 10)
	_world.add_child(target)
	assert_bool(await _await_until(func() -> bool: return _last_prompt() == "Rest")).is_true()
	EventBus.menu_opened.emit(&"save")
	assert_str(_last_prompt()).is_equal("")
	await _physics_frames(3)
	assert_str(_last_prompt()).is_equal("")  # stays hidden while the menu is open
	EventBus.menu_closed.emit(&"save")
	assert_bool(await _await_until(func() -> bool: return _last_prompt() == "Rest")).is_true()


## The block the Interactor itself holds for `reason`, raised the way its owner raises it.
func _hold(reason: StringName) -> void:
	match reason:
		&"inspect":
			EventBus.inspect_requested.emit(PackedStringArray(["One."]))
		&"dialogue":
			EventBus.dialogue_started.emit(&"char_test")
		_:
			_player.block_input(reason)


func _release(reason: StringName) -> void:
	match reason:
		&"inspect":
			EventBus.inspect_closed.emit()
		&"dialogue":
			EventBus.dialogue_ended.emit(&"char_test")
		_:
			_player.unblock_input(reason)


func _last_prompt() -> String:
	return _prompts[_prompts.size() - 1] if not _prompts.is_empty() else ""


func _await_until(condition: Callable) -> bool:
	for i: int in MAX_FRAMES:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
