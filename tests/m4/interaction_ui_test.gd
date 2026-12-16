extends GdUnitTestSuite
## The interaction prompt (last-used device, InputMap bindings, fixed size) and the inspect notice
## (paging, the opening press, closing).

const PROMPT_SCENE := "res://ui/prompt/interaction_prompt.tscn"
const NOTICE_SCENE := "res://ui/notice/inspect_notice.tscn"
const ACTION := &"interact"

var _added_action: bool = false
var _saved_events: Array[InputEvent] = []
var _layer: CanvasLayer
var _closed: int = 0


## Known bindings for `interact` (E and joypad A) while the suite runs; the real map is restored after.
func before() -> void:
	if InputMap.has_action(ACTION):
		_saved_events = InputMap.action_get_events(ACTION)
	else:
		InputMap.add_action(ACTION)
		_added_action = true
	InputMap.action_erase_events(ACTION)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	InputMap.action_add_event(ACTION, key)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	InputMap.action_add_event(ACTION, button)


func after() -> void:
	if _added_action:
		InputMap.erase_action(ACTION)
		return
	InputMap.action_erase_events(ACTION)
	for event: InputEvent in _saved_events:
		InputMap.action_add_event(ACTION, event)


func before_test() -> void:
	_closed = 0
	EventBus.inspect_closed.connect(_on_closed)
	_layer = auto_free(CanvasLayer.new()) as CanvasLayer
	get_tree().root.add_child(_layer)


func after_test() -> void:
	_layer.queue_free()
	EventBus.inspect_closed.disconnect(_on_closed)


func _on_closed() -> void:
	_closed += 1


func _prompt() -> InteractionPrompt:
	var prompt := (load(PROMPT_SCENE) as PackedScene).instantiate() as InteractionPrompt
	_layer.add_child(prompt)
	return prompt


func _notice() -> InspectNotice:
	var notice := (load(NOTICE_SCENE) as PackedScene).instantiate() as InspectNotice
	_layer.add_child(notice)
	return notice


func _push(event: InputEvent) -> void:
	get_tree().root.push_input(event)


func _key_press() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	_push(key)


func _joy_button_press() -> void:
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_B
	button.pressed = true
	_push(button)


func _stick(value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_X
	motion.axis_value = value
	_push(motion)


## Waits until the engine's process-frame counter moves on, so the next press is a later frame than the
## one that opened the notice. (Resuming from a physics-frame await, `process_frame` can still be the same
## iteration.)
func _next_frame() -> void:
	var start: int = Engine.get_process_frames()
	while Engine.get_process_frames() == start:
		await get_tree().process_frame


func _press_interact() -> void:
	var event := InputEventAction.new()
	event.action = ACTION
	event.pressed = true
	_push(event)


# --- Prompt -------------------------------------------------------------------------------------------

func test_prompt_follows_the_bus_and_hides_on_empty_verb() -> void:
	var prompt := _prompt()
	assert_bool(prompt.visible).is_false()
	EventBus.interaction_prompt_changed.emit("Inspect")
	assert_bool(prompt.visible).is_true()
	assert_str(prompt.get_text()).is_equal("[E] Inspect")
	EventBus.interaction_prompt_changed.emit("")
	assert_bool(prompt.visible).is_false()


func test_prompt_switches_between_keyboard_and_joypad() -> void:
	var prompt := _prompt()
	prompt.show_verb("Open")
	_joy_button_press()
	assert_str(prompt.get_text()).is_equal("(A) Open")
	_key_press()
	assert_str(prompt.get_text()).is_equal("[E] Open")


func test_stick_counts_only_past_the_dead_zone() -> void:
	var prompt := _prompt()
	prompt.show_verb("Open")
	_stick(0.3)
	assert_str(prompt.get_text()).is_equal("[E] Open")
	_stick(-0.8)
	assert_str(prompt.get_text()).is_equal("(A) Open")


func test_prompt_reads_remapped_bindings() -> void:
	var prompt := _prompt()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	var saved: Array[InputEvent] = InputMap.action_get_events(ACTION)
	InputMap.action_erase_events(ACTION)
	InputMap.action_add_event(ACTION, key)
	prompt.show_verb("Open")
	var text: String = prompt.get_text()
	InputMap.action_erase_events(ACTION)
	for event: InputEvent in saved:
		InputMap.action_add_event(ACTION, event)
	assert_str(text).is_equal("[F] Open")


func test_missing_action_or_binding_shows_the_verb_alone() -> void:
	assert_str(InputGlyphs.prompt_text(&"no_such_action", InputGlyphs.Device.KEYBOARD, "Open")).is_equal("Open")
	InputMap.add_action(&"test_keys_only")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	InputMap.action_add_event(&"test_keys_only", key)
	var text: String = InputGlyphs.prompt_text(&"test_keys_only", InputGlyphs.Device.JOYPAD, "Open")
	InputMap.erase_action(&"test_keys_only")
	assert_str(text).is_equal("Open")


func test_prompt_size_never_changes() -> void:
	var prompt := _prompt()
	var label := prompt.get_node("Label") as Label
	var size: Vector2 = prompt.size
	var label_size: Vector2 = label.size
	prompt.show_verb("Open")
	prompt.show_verb("A verb far too long for the prompt panel to hold")
	await get_tree().process_frame
	assert_vector(prompt.size).is_equal(size)
	assert_vector(label.size).is_equal(label_size)
	assert_vector(size).is_equal(Vector2(128, 20))


# --- Notice -------------------------------------------------------------------------------------------

func test_notice_pages_then_closes() -> void:
	var notice := _notice()
	EventBus.inspect_requested.emit(PackedStringArray(["First page.", "Second page."]))
	assert_bool(notice.visible).is_true()
	assert_str(notice.get_text()).is_equal("First page.")
	assert_str(notice.get_hint()).is_equal("[E] Next")
	await _next_frame()
	_press_interact()
	assert_str(notice.get_text()).is_equal("Second page.")
	assert_str(notice.get_hint()).is_equal("[E] Close")
	assert_int(_closed).is_equal(0)
	await _next_frame()
	_press_interact()
	assert_bool(notice.visible).is_false()
	assert_bool(notice.is_open()).is_false()
	assert_int(_closed).is_equal(1)


func test_the_press_that_opened_the_notice_does_not_advance_it() -> void:
	var notice := _notice()
	EventBus.inspect_requested.emit(PackedStringArray(["Only page."]))
	_press_interact()  # same frame as the open: the press that opened it
	assert_bool(notice.is_open()).is_true()
	assert_int(notice.get_page()).is_equal(0)
	assert_int(_closed).is_equal(0)


func test_empty_lines_close_at_once() -> void:
	var notice := _notice()
	EventBus.inspect_requested.emit(PackedStringArray())
	await get_tree().process_frame
	assert_bool(notice.visible).is_false()
	assert_int(_closed).is_equal(1)


func test_notice_size_never_changes() -> void:
	var notice := _notice()
	var text := notice.get_node("Text") as Label
	var size: Vector2 = notice.size
	var text_size: Vector2 = text.size
	EventBus.inspect_requested.emit(PackedStringArray(["A very long page. ".repeat(20)]))
	await get_tree().process_frame
	assert_vector(notice.size).is_equal(size)
	assert_vector(text.size).is_equal(text_size)
	assert_vector(size).is_equal(Vector2(400, 88))
