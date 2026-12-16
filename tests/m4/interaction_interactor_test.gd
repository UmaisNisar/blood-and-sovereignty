extends GdUnitTestSuite
## The player's Interactor in a live scene: overlap, targeting, the target and prompt signals, using the
## target, blocked input, the inspect block, and NpcHook.

const PLAYER_SCENE := "res://actors/player/player.tscn"
const NOTICE_SCENE := "res://ui/notice/inspect_notice.tscn"
const FEET := Vector2(100, 100)
const MAX_FRAMES := 20

var _added_action: bool = false
var _world: Node2D
var _player: Player
var _interactor: Interactor
var _prompts: PackedStringArray = []
var _inspected: Array[PackedStringArray] = []
## One entry per talk request: [character_id, dialogue, start].
var _talked: Array[Array] = []


func before() -> void:
	if not InputMap.has_action(&"interact"):
		InputMap.add_action(&"interact")
		_added_action = true


func after() -> void:
	if _added_action:
		InputMap.erase_action(&"interact")


func before_test() -> void:
	_prompts = []
	_inspected = []
	_talked = []
	EventBus.interaction_prompt_changed.connect(_on_prompt)
	EventBus.inspect_requested.connect(_on_inspect)
	EventBus.npc_talk_requested.connect(_on_talk)
	_world = auto_free(Node2D.new()) as Node2D
	get_tree().root.add_child(_world)
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_world.add_child(_player)
	_player.place_at(FEET, Vector2i.DOWN)
	_interactor = _player.get_node("Interactor") as Interactor


func after_test() -> void:
	_world.queue_free()
	EventBus.interaction_prompt_changed.disconnect(_on_prompt)
	EventBus.inspect_requested.disconnect(_on_inspect)
	EventBus.npc_talk_requested.disconnect(_on_talk)


func _on_prompt(verb: String) -> void:
	_prompts.append(verb)


func _on_inspect(lines: PackedStringArray) -> void:
	_inspected.append(lines)


func _on_talk(character_id: StringName, dialogue: Resource, start: String) -> void:
	_talked.append([character_id, dialogue, start])


## An interactable of `type` at `offset` from the feet, with a 6 px circle (bigger than the gaps used
## below, so overlap alone never decides the target).
func _add(offset: Vector2, verb: String, type: GDScript = Interactable) -> Interactable:
	var interactable := type.new() as Interactable
	interactable.verb = verb
	interactable.position = FEET + offset
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	interactable.add_child(shape)
	_world.add_child(interactable)
	return interactable


func _await_until(condition: Callable) -> bool:
	for i: int in MAX_FRAMES:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


## Waits until the engine's process-frame counter moves on, so the next press is a later frame than the
## one that opened the notice. (Resuming from a physics-frame await, `process_frame` can still be the same
## iteration.)
func _next_frame() -> void:
	var start: int = Engine.get_process_frames()
	while Engine.get_process_frames() == start:
		await get_tree().process_frame


func _press_interact() -> void:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	get_tree().root.push_input(event)


## The press that uses a target is consumed, so nothing behind the Interactor (the notice it opens) sees
## it; a press with no target is left for others (code review M4).
func test_a_used_press_is_consumed_and_an_unused_one_is_not() -> void:
	_press_interact()
	assert_bool(get_tree().root.is_input_handled()).is_false()
	var sign := _add(Vector2(0, 8), "Read", Inspectable) as Inspectable
	sign.lines = PackedStringArray(["One."])
	assert_bool(await _await_until(func() -> bool: return _interactor.target == sign)).is_true()
	_press_interact()
	assert_bool(get_tree().root.is_input_handled()).is_true()
	EventBus.inspect_closed.emit()


func test_shape_is_built_in_code_on_the_interact_mask() -> void:
	assert_int(_interactor.collision_layer).is_equal(0)
	assert_int(_interactor.collision_mask).is_equal(Interactable.INTERACT_LAYER_BIT)
	var shape := _interactor.get_node("ReachShape") as CollisionShape2D
	assert_float((shape.shape as CircleShape2D).radius).is_equal(InteractionTargeting.DEFAULT_REACH)


func test_targets_the_nearest_in_front_and_sends_its_verb() -> void:
	var changes: Array[Interactable] = []
	_interactor.target_changed.connect(func(t: Interactable) -> void: changes.append(t))
	_add(Vector2(0, -6), "Behind")
	_add(Vector2(4, 18), "Far")
	var near := _add(Vector2(-3, 10), "Open")
	assert_bool(await _await_until(func() -> bool: return _interactor.target == near)).is_true()
	assert_array(changes).contains_exactly([near])
	assert_array(Array(_prompts)).contains_exactly(["Open"])


func test_out_of_reach_overlap_is_not_a_target() -> void:
	# The 6 px shape overlaps the 24 px reach circle, but the origin is 29 px away.
	_add(Vector2(0, 29), "Far")
	for i: int in 5:
		await get_tree().physics_frame
	assert_int(_interactor.get_overlapping_areas().size()).is_equal(1)
	assert_object(_interactor.target).is_null()
	assert_array(Array(_prompts)).is_empty()


func test_disabled_targets_are_skipped() -> void:
	var near := _add(Vector2(0, 6), "Near")
	var far := _add(Vector2(0, 16), "Far")
	near.enabled = false
	assert_bool(await _await_until(func() -> bool: return _interactor.target == far)).is_true()
	far.enabled = false
	assert_bool(await _await_until(func() -> bool: return _interactor.target == null)).is_true()
	assert_array(Array(_prompts)).contains_exactly(["Far", ""])


func test_interact_uses_the_target() -> void:
	var used: Array[Node2D] = []
	var door := _add(Vector2(0, 8), "Open")
	door.interacted.connect(func(actor: Node2D) -> void: used.append(actor))
	assert_bool(await _await_until(func() -> bool: return _interactor.target == door)).is_true()
	_press_interact()
	assert_array(used).contains_exactly([_player])


func test_blocked_input_hides_the_prompt_and_ignores_interact() -> void:
	var used: Array[Node2D] = []
	var door := _add(Vector2(0, 8), "Open")
	door.interacted.connect(func(actor: Node2D) -> void: used.append(actor))
	assert_bool(await _await_until(func() -> bool: return _prompts.size() == 1)).is_true()
	_player.block_input(&"transition")
	assert_bool(await _await_until(func() -> bool: return _prompts.size() == 2)).is_true()
	_press_interact()
	assert_array(used).is_empty()
	assert_array(Array(_prompts)).contains_exactly(["Open", ""])
	_player.unblock_input(&"transition")
	assert_bool(await _await_until(func() -> bool: return _prompts.size() == 3)).is_true()
	assert_str(_prompts[2]).is_equal("Open")


func test_inspect_blocks_until_the_notice_closes() -> void:
	var sign := _add(Vector2(0, 8), "Read", Inspectable) as Inspectable
	sign.lines = PackedStringArray(["One.", "Two."])
	assert_bool(await _await_until(func() -> bool: return _interactor.target == sign)).is_true()
	_press_interact()
	assert_int(_inspected.size()).is_equal(1)
	assert_array(Array(_inspected[0])).contains_exactly(["One.", "Two."])
	assert_bool(_player.is_input_enabled()).is_false()
	assert_str(_prompts[_prompts.size() - 1]).is_equal("")
	# A second press while the notice is open does nothing here.
	_press_interact()
	assert_int(_inspected.size()).is_equal(1)
	EventBus.inspect_closed.emit()
	assert_bool(_player.is_input_enabled()).is_true()


## With the real notice in the tree: the opening press doesn't turn the page, and the closing press doesn't
## re-open the sign.
func test_inspect_round_trip_with_the_notice() -> void:
	var layer := CanvasLayer.new()
	_world.add_child(layer)
	var notice := (load(NOTICE_SCENE) as PackedScene).instantiate() as InspectNotice
	layer.add_child(notice)
	var sign := _add(Vector2(0, 8), "Read", Inspectable) as Inspectable
	sign.lines = PackedStringArray(["One.", "Two."])
	assert_bool(await _await_until(func() -> bool: return _interactor.target == sign)).is_true()
	_press_interact()
	assert_int(notice.get_page()).is_equal(0)
	await _next_frame()
	_press_interact()
	assert_int(notice.get_page()).is_equal(1)
	await _next_frame()
	_press_interact()
	assert_bool(notice.is_open()).is_false()
	assert_bool(_player.is_input_enabled()).is_true()
	assert_int(_inspected.size()).is_equal(1)


func test_npc_hook_sends_talk_request() -> void:
	assert_str((auto_free(NpcHook.new()) as NpcHook).verb).is_equal("Talk")
	var hook := _add(Vector2(0, 8), "Talk", NpcHook) as NpcHook
	var conversation := Resource.new()
	hook.character_id = &"char_test"
	hook.dialogue = conversation
	hook.dialogue_start = "greeting"
	assert_bool(await _await_until(func() -> bool: return _interactor.target == hook)).is_true()
	_press_interact()
	assert_int(_talked.size()).is_equal(1)
	assert_str(String(_talked[0][0])).is_equal("char_test")
	assert_object(_talked[0][1]).is_same(conversation)
	assert_str(_talked[0][2]).is_equal("greeting")
