extends GdUnitTestSuite
## The debug menu (M6 plan D8, TDD §11): flags toggle GameState; the jump list covers every registered
## location's spawn points and sends the router there; items are added and removed by typed id; it holds the
## `menu_debug` block; it won't open during a transition (and closes when one starts), a conversation, an
## inspect notice or another menu (pause, save, load); a release build frees it. Uses a stand-in router (an inner class) except in the last test, which jumps in the real game.

const MENU_SCENE := "res://ui/debug/debug_menu.tscn"
const MAIN_SCENE := "res://core/main/main.tscn"
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const TIMEOUT_MS := 4000
const FLAG_A := &"flag_test_debug_a"
const FLAG_B := &"flag_test_debug_b"


## What the menu needs from SceneRouter.
class FakeRouter:
	extends Node
	signal transition_started
	var transitioning: bool = false
	var calls: Array[Array] = []

	func go_to(location_id: StringName, spawn_id: StringName) -> void:
		calls.append([location_id, spawn_id])

	func is_transitioning() -> bool:
		return transitioning


var _router: FakeRouter
var _menu: DebugMenu
var _menu_events: Array[String] = []
var _added_actions: Array[StringName] = []
var _added_cancel_keys: Array[InputEventKey] = []
var _main: Node = null
var _saved_registry: LocationRegistry
var _saved_fades: Array[float] = []


func before() -> void:
	for action: StringName in [DebugMenu.TOGGLE_ACTION, DebugMenu.CANCEL_ACTION]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			_added_actions.append(action)
	# The project's `cancel` (M6 plan D7) is Esc and Backspace; make sure this run has both keys on it.
	for key: Key in [KEY_ESCAPE, KEY_BACKSPACE]:
		if not InputMap.event_is_action(_key_event(key, true), DebugMenu.CANCEL_ACTION, true):
			var binding := InputEventKey.new()
			binding.physical_keycode = key
			InputMap.action_add_event(DebugMenu.CANCEL_ACTION, binding)
			_added_cancel_keys.append(binding)


func after() -> void:
	for binding: InputEventKey in _added_cancel_keys:
		if InputMap.has_action(DebugMenu.CANCEL_ACTION):
			InputMap.action_erase_event(DebugMenu.CANCEL_ACTION, binding)
	for action: StringName in _added_actions:
		InputMap.erase_action(action)


func before_test() -> void:
	GameState.reset()
	_menu_events = []
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	_router = FakeRouter.new()
	add_child(_router)
	_menu = _new_menu()
	_menu.router = _router
	add_child(_menu)


func after_test() -> void:
	if is_instance_valid(_menu):
		_menu.free()
	_router.free()
	if _main != null:
		_main.free()
		_main = null
		SceneRouter.setup(null, null, null, null)
		SceneRouter.registry = _saved_registry
		SceneRouter.fade_out_seconds = _saved_fades[0]
		SceneRouter.fade_in_seconds = _saved_fades[1]
		SceneRouter.first_fade_in_seconds = _saved_fades[2]
	EventBus.menu_opened.disconnect(_on_menu_opened)
	EventBus.menu_closed.disconnect(_on_menu_closed)
	GameState.reset()


func _on_menu_opened(menu_id: StringName) -> void:
	_menu_events.append("opened " + String(menu_id))


func _on_menu_closed(menu_id: StringName) -> void:
	_menu_events.append("closed " + String(menu_id))


func _new_menu() -> DebugMenu:
	var menu := (load(MENU_SCENE) as PackedScene).instantiate() as DebugMenu
	var flags := IdRegistry.new()
	flags.ids = [FLAG_A, FLAG_B]
	menu.flag_registry = flags
	menu.item_registry = ItemRegistry.new()  # M7: the typed-id field is the fallback for an empty registry
	return menu


# --- Opening and closing --------------------------------------------------------------------------------

func test_it_starts_closed_and_opens_and_closes_with_the_menu_signals() -> void:
	assert_bool(_menu.visible).is_false()
	assert_bool(_menu.open()).is_true()
	assert_bool(_menu.visible).is_true()
	_menu.close()
	assert_bool(_menu.visible).is_false()
	assert_array(_menu_events).is_equal(["opened debug", "closed debug"])


func test_the_debug_menu_action_toggles_it_and_cancel_closes_it() -> void:
	await _press(DebugMenu.TOGGLE_ACTION)
	assert_bool(_menu.is_open()).is_true()
	await _press(DebugMenu.TOGGLE_ACTION)
	assert_bool(_menu.is_open()).is_false()
	await _press(DebugMenu.TOGGLE_ACTION)
	await _press(DebugMenu.CANCEL_ACTION)
	assert_bool(_menu.is_open()).is_false()
	assert_array(_menu_events).is_equal(["opened debug", "closed debug", "opened debug", "closed debug"])


func test_backspace_in_the_id_field_edits_it_and_escape_still_closes() -> void:
	_menu.open()
	var field := _menu.get_node(^"ItemId") as LineEdit
	field.text = "item_ab"
	field.grab_focus()
	field.caret_column = field.text.length()
	await _key(KEY_BACKSPACE)
	assert_bool(_menu.is_open()).is_true()
	assert_str(field.text).is_equal("item_a")
	await _key(KEY_ESCAPE)
	assert_bool(_menu.is_open()).is_false()


func test_backspace_closes_it_when_the_field_is_not_focused() -> void:
	_menu.open()
	await _key(KEY_BACKSPACE)
	assert_bool(_menu.is_open()).is_false()


func test_it_does_not_open_during_a_transition() -> void:
	_router.transitioning = true
	assert_bool(_menu.open()).is_false()
	await _press(DebugMenu.TOGGLE_ACTION)
	assert_bool(_menu.is_open()).is_false()
	assert_array(_menu_events).is_empty()


func test_it_does_not_open_while_a_dialogue_an_inspect_or_another_menu_is_up() -> void:
	for blocker: String in ["dialogue", "inspect", "pause", "save", "load"]:
		_raise(blocker)
		assert_bool(_menu.can_open()).override_failure_message("opens during " + blocker).is_false()
		assert_bool(_menu.open()).override_failure_message("opened during " + blocker).is_false()
		await _press(DebugMenu.TOGGLE_ACTION)
		assert_bool(_menu.is_open()).override_failure_message("F1 opened it during " + blocker).is_false()
		_lower(blocker)
		assert_bool(_menu.can_open()).override_failure_message("still refused after " + blocker).is_true()
	assert_array(_menu_events.filter(func(e: String) -> bool: return e.ends_with(" debug"))).is_empty()
	assert_bool(_menu.open()).is_true()


func test_one_blocker_ending_does_not_release_the_others() -> void:
	_raise("dialogue")
	_raise("pause")
	_raise("inspect")
	_lower("dialogue")
	assert_bool(_menu.open()).is_false()
	_lower("inspect")
	assert_bool(_menu.open()).is_false()
	EventBus.menu_closed.emit(&"save")  # a menu that was never open releases nothing
	assert_bool(_menu.open()).is_false()
	_lower("pause")
	assert_bool(_menu.open()).is_true()


func test_its_own_menu_signals_do_not_block_it() -> void:
	EventBus.menu_opened.emit(DebugMenu.MENU_ID)
	assert_bool(_menu.can_open()).is_true()
	assert_bool(_menu.open()).is_true()
	_menu.close()
	assert_bool(_menu.open()).is_true()


func test_a_transition_starting_closes_it() -> void:
	_menu.open()
	_router.transition_started.emit()
	assert_bool(_menu.is_open()).is_false()
	assert_array(_menu_events).is_equal(["opened debug", "closed debug"])


func test_freeing_it_while_open_releases_the_block() -> void:
	_menu.open()
	_menu.free()
	assert_array(_menu_events).is_equal(["opened debug", "closed debug"])


func test_a_release_build_frees_it_at_start() -> void:
	var menu := _new_menu()
	menu.router = _router
	menu.debug_build_check = func() -> bool: return false
	add_child(menu)
	assert_bool(menu.is_queued_for_deletion()).is_true()
	assert_bool(menu.visible).is_false()
	await _press(DebugMenu.TOGGLE_ACTION)
	assert_bool(is_instance_valid(menu)).is_false()
	assert_bool(_menu.is_open()).is_true()  # only the debug-build menu answered
	assert_array(_menu_events).is_equal(["opened debug"])


func test_a_debug_build_keeps_it() -> void:
	var menu := _new_menu()
	menu.router = _router
	menu.debug_build_check = func() -> bool: return true
	add_child(menu)
	assert_bool(menu.is_queued_for_deletion()).is_false()
	menu.free()


# --- Flags ----------------------------------------------------------------------------------------------

func test_every_registered_flag_is_listed_with_its_state() -> void:
	GameState.set_flag(FLAG_B)
	_menu.open()
	assert_array(_button_texts(^"FlagScroll/List")).is_equal(["[-] flag_test_debug_a", "[x] flag_test_debug_b"])


func test_pressing_a_flag_toggles_it_in_game_state() -> void:
	_menu.open()
	_button(^"FlagScroll/List", 0).pressed.emit()
	assert_bool(GameState.has_flag(FLAG_A)).is_true()
	assert_str(_button(^"FlagScroll/List", 0).text).is_equal("[x] flag_test_debug_a")
	_button(^"FlagScroll/List", 0).pressed.emit()
	assert_bool(GameState.has_flag(FLAG_A)).is_false()
	assert_str(_button(^"FlagScroll/List", 0).text).is_equal("[-] flag_test_debug_a")
	assert_bool(GameState.has_flag(FLAG_B)).is_false()


func test_the_real_flag_registry_is_used_by_default() -> void:
	var menu := (load(MENU_SCENE) as PackedScene).instantiate() as DebugMenu
	menu.router = _router
	add_child(menu)
	menu.open()
	var registry := load(IdRegistry.FLAGS_PATH) as IdRegistry
	var texts: Array[String] = []
	for flag_id: StringName in registry.ids:
		texts.append("[-] " + String(flag_id))
	assert_array(_button_texts(^"FlagScroll/List", menu)).is_equal(texts)
	menu.free()


# --- Jumps ----------------------------------------------------------------------------------------------

func test_the_jump_list_has_every_spawn_of_every_registered_location() -> void:
	var registry := load(REGISTRY_PATH) as LocationRegistry
	var expected: Array[Array] = []
	for id: StringName in registry.scenes:
		var location := (load(registry.scene_path(id)) as PackedScene).instantiate() as Location
		for spawn: Node in location.get_node(^"SpawnPoints").get_children():
			expected.append([id, StringName(spawn.name)])
		location.free()
	assert_array(_menu.get_jumps()).is_equal(expected)
	assert_array(_menu.get_jumps()).contains([[&"loc_demo_study", &"rest"]])
	_menu.open()
	assert_array(_button_texts(^"JumpScroll/List")).contains(["Study: rest", "Street: start"])
	assert_int(_button_texts(^"JumpScroll/List").size()).is_equal(expected.size())


func test_a_jump_closes_the_menu_and_calls_the_router_with_that_location_and_spawn() -> void:
	_menu.open()
	var index: int = _button_texts(^"JumpScroll/List").find("Study: rest")
	_button(^"JumpScroll/List", index).pressed.emit()
	assert_array(_router.calls).is_equal([[&"loc_demo_study", &"rest"]])
	assert_bool(_menu.is_open()).is_false()
	assert_array(_menu_events).is_equal(["opened debug", "closed debug"])


func test_a_jump_is_refused_during_a_transition() -> void:
	_menu.open()
	_router.transitioning = true
	assert_bool(_menu.jump(&"loc_demo_study", &"rest")).is_false()
	assert_array(_router.calls).is_empty()


# --- Items ----------------------------------------------------------------------------------------------

func test_typed_items_are_added_and_removed() -> void:
	_menu.open()
	var field := _menu.get_node(^"ItemId") as LineEdit
	field.text = "  item_test_key "
	(_menu.get_node(^"AddItem") as Button).pressed.emit()
	assert_bool(GameState.has_item(&"item_test_key")).is_true()
	_menu.add_item("item_test_coin")
	await get_tree().process_frame  # the list refreshes at the end of the frame
	assert_array(_button_texts(^"ItemScroll/List")).is_equal(["- item_test_coin", "- item_test_key"])
	assert_array(Array(_menu.held_items())).is_equal(["item_test_coin", "item_test_key"])

	field.text = "item_test_key"
	(_menu.get_node(^"RemoveItem") as Button).pressed.emit()
	assert_bool(GameState.has_item(&"item_test_key")).is_false()
	await get_tree().process_frame
	# Pressing a listed item removes it.
	_button(^"ItemScroll/List", 0).pressed.emit()
	assert_bool(GameState.has_item(&"item_test_coin")).is_false()
	await get_tree().process_frame
	assert_array(_button_texts(^"ItemScroll/List")).is_empty()


func test_submitting_the_field_adds_the_item() -> void:
	_menu.open()
	var field := _menu.get_node(^"ItemId") as LineEdit
	field.text = "item_test_submitted"
	field.text_submitted.emit(field.text)
	assert_bool(GameState.has_item(&"item_test_submitted")).is_true()


func test_empty_or_spaced_ids_and_unheld_removals_change_nothing() -> void:
	_menu.open()
	assert_bool(_menu.add_item("   ")).is_false()
	assert_bool(_menu.add_item("item two")).is_false()
	assert_bool(_menu.remove_item("item_test_never_held")).is_false()
	assert_array(Array(_menu.held_items())).is_empty()
	assert_str((_menu.get_node(^"Status") as Label).text).is_equal("Not held: item_test_never_held")


# --- In the real game -----------------------------------------------------------------------------------

func test_in_game_a_jump_takes_the_player_to_the_spawn() -> void:
	_saved_registry = SceneRouter.registry
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	var menu := _new_menu()  # the real router
	add_child(menu)
	assert_bool(menu.open()).is_true()
	var player := _player()
	assert_bool(player.is_input_enabled()).is_false()  # menu_debug
	assert_bool(menu.jump(&"loc_demo_study", &"rest")).is_true()
	assert_bool(menu.is_open()).is_false()
	assert_bool(SceneRouter.is_transitioning()).is_true()
	assert_bool(menu.open()).is_false()  # not during the transition
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	assert_str(String(SceneRouter.current_location().location_id)).is_equal("loc_demo_study")
	player = _player()
	assert_vector(player.global_position).is_equal(Vector2(100, 116))
	assert_that(player.facing).is_equal(Vector2i.UP)
	assert_bool(player.is_input_enabled()).is_true()
	menu.free()


# --- Helpers --------------------------------------------------------------------------------------------

func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame


## Raises what the menu must wait for, through the same EventBus signals its owners send.
func _raise(blocker: String) -> void:
	match blocker:
		"dialogue":
			EventBus.dialogue_started.emit(&"char_test")
		"inspect":
			EventBus.inspect_requested.emit(PackedStringArray(["One."]))
		_:
			EventBus.menu_opened.emit(StringName(blocker))


func _lower(blocker: String) -> void:
	match blocker:
		"dialogue":
			EventBus.dialogue_ended.emit(&"char_test")
		"inspect":
			EventBus.inspect_closed.emit()
		_:
			EventBus.menu_closed.emit(StringName(blocker))


## A real key press and release, by keycode and physical keycode (so built-in ui_* actions match too).
func _key(key: Key) -> void:
	Input.parse_input_event(_key_event(key, true))
	await get_tree().process_frame
	await get_tree().process_frame
	Input.parse_input_event(_key_event(key, false))
	await get_tree().process_frame


static func _key_event(key: Key, pressed: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	return event


func _button(list: NodePath, index: int) -> Button:
	var buttons: Array[Button] = []
	for child: Node in _menu.get_node(list).get_children():
		if child is Button and not child.is_queued_for_deletion():
			buttons.append(child as Button)
	return buttons[index]


func _button_texts(list: NodePath, menu: DebugMenu = null) -> Array[String]:
	var texts: Array[String] = []
	for child: Node in (menu if menu != null else _menu).get_node(list).get_children():
		if child is Button and not child.is_queued_for_deletion():
			texts.append((child as Button).text)
	return texts


func _player() -> Player:
	for child: Node in SceneRouter.current_location().get_sorted_root().get_children():
		if child is Player:
			return child as Player
	return null
