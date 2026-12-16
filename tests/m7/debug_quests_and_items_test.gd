extends GdUnitTestSuite
## The debug menu in M7 (M7 plan D9): items come from the item registry (a press gives or takes each; held ids
## the registry doesn't know are listed and removable; the typed-id field only without a registry); a Quests
## page lists every registered quest with its state, and each control applies exactly one story effect through
## `apply_effects(..., &"debug")`; the panel stays 608×328 on both pages. Uses a stand-in router, fixture
## registries, a fake Quests and a recorder for the effects; the last test uses the real autoloads.

const MENU_SCENE := "res://ui/debug/debug_menu.tscn"
const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const FakeEffects := preload("res://tests/m7/fixtures/ui_fake_effects.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const PANEL_SIZE := Vector2(608, 328)
const T := StoryEffectData.Type


class FakeRouter:
	extends Node
	signal transition_started

	func go_to(_location_id: StringName, _spawn_id: StringName) -> void:
		pass

	func is_transitioning() -> bool:
		return false


var _router: FakeRouter
var _quests: FakeQuests
var _effects: FakeEffects
var _menu: DebugMenu
var _saved_registry: QuestRegistry = null
var _used_real_quests: bool = false


func before_test() -> void:
	GameState.reset()
	_router = FakeRouter.new()
	add_child(_router)
	_quests = FakeQuests.new()
	_effects = FakeEffects.new()
	_menu = _new_menu(Fixtures.items())


func after_test() -> void:
	if is_instance_valid(_menu):
		_menu.free()
	_router.free()
	_quests.free()
	GameState.reset()
	if _used_real_quests:
		Quests.registry = _saved_registry
		Quests.reset()
		_used_real_quests = false


func _new_menu(items: ItemRegistry) -> DebugMenu:
	var menu := (load(MENU_SCENE) as PackedScene).instantiate() as DebugMenu
	menu.router = _router
	menu.flag_registry = IdRegistry.new()
	menu.item_registry = items
	menu.quest_registry = Fixtures.quests()
	menu.quests = _quests
	menu.effects_target = _effects
	menu.debug_build_check = func() -> bool: return true
	add_child(menu)
	return menu


# --- Items ----------------------------------------------------------------------------------------------

func test_items_are_listed_from_the_registry_and_the_typed_field_is_hidden() -> void:
	_menu.open()
	assert_bool(_menu.items_from_registry()).is_true()
	assert_array(_texts(^"ItemScroll/List")).is_equal(["[-] item_test_brass_key", "[-] item_test_letter",
			"[-] item_test_glove"])
	for path: NodePath in [^"ItemId", ^"AddItem", ^"RemoveItem"]:
		assert_bool((_menu.get_node(path) as Control).visible).override_failure_message(String(path)).is_false()


func test_pressing_a_registered_item_gives_it_and_pressing_again_takes_it() -> void:
	_menu.open()
	_buttons(^"ItemScroll/List")[1].pressed.emit()
	assert_bool(GameState.has_item(Fixtures.ITEM_LETTER)).is_true()
	await get_tree().process_frame
	assert_array(_texts(^"ItemScroll/List")).contains(["[x] item_test_letter"])
	_buttons(^"ItemScroll/List")[1].pressed.emit()
	assert_bool(GameState.has_item(Fixtures.ITEM_LETTER)).is_false()
	await get_tree().process_frame
	assert_array(_texts(^"ItemScroll/List")).contains(["[-] item_test_letter"])


func test_a_held_id_the_registry_does_not_know_is_listed_and_can_be_removed() -> void:
	GameState.add_item(&"item_test_old_save")
	_menu.open()
	assert_array(_texts(^"ItemScroll/List")).is_equal(["[-] item_test_brass_key", "[-] item_test_letter",
			"[-] item_test_glove", "[x] item_test_old_save (unregistered)"])
	_buttons(^"ItemScroll/List")[3].pressed.emit()
	assert_bool(GameState.has_item(&"item_test_old_save")).is_false()
	await get_tree().process_frame
	assert_int(_texts(^"ItemScroll/List").size()).is_equal(3)


func test_an_empty_registry_falls_back_to_the_typed_field() -> void:
	_menu.free()
	_menu = _new_menu(ItemRegistry.new())
	_menu.open()
	assert_bool(_menu.items_from_registry()).is_false()
	assert_bool((_menu.get_node(^"ItemId") as Control).visible).is_true()
	assert_bool(_menu.add_item("item_test_typed")).is_true()
	await get_tree().process_frame
	assert_array(_texts(^"ItemScroll/List")).is_equal(["- item_test_typed"])


func test_the_real_item_registry_is_used_by_default() -> void:
	_menu.free()
	_menu = _new_menu(null)
	_menu.open()
	var registry := load(ItemRegistry.PATH) as ItemRegistry
	var expected: Array[String] = []
	for item: ItemData in registry.items:
		expected.append("[-] " + String(item.id))
	assert_array(_texts(^"ItemScroll/List")).is_equal(expected)


# --- Pages ----------------------------------------------------------------------------------------------

func test_the_page_buttons_switch_between_world_and_quests_in_the_same_panel() -> void:
	_menu.open()
	assert_int(_menu.get_page()).is_equal(DebugMenu.Page.WORLD)
	assert_bool(_menu.get_quest_section().visible).is_false()
	(_menu.get_node(^"QuestPage") as Button).pressed.emit()
	assert_int(_menu.get_page()).is_equal(DebugMenu.Page.QUESTS)
	assert_bool(_menu.get_quest_section().visible).is_true()
	for path: NodePath in DebugMenu.WORLD_NODES:
		assert_bool((_menu.get_node(path) as Control).visible).override_failure_message(String(path)).is_false()
	assert_vector(_menu.size).is_equal(PANEL_SIZE)
	(_menu.get_node(^"WorldPage") as Button).pressed.emit()
	assert_bool((_menu.get_node(^"FlagScroll") as Control).visible).is_true()
	assert_bool((_menu.get_node(^"ItemId") as Control).visible).is_false()  # still hidden: registry mode
	assert_vector(_menu.size).is_equal(PANEL_SIZE)


func test_tab_moves_focus_through_the_world_page_to_the_jumps_and_the_items() -> void:
	_menu.free()
	_menu = _new_menu(Fixtures.items())
	_menu.location_registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	_menu.flag_registry = load(IdRegistry.FLAGS_PATH) as IdRegistry
	_menu.open()
	var seen: Array[String] = []
	# One Tab per button: the flag list grows with the registry (M14 added the hint and visited flags).
	for i: int in 40 + _menu.flag_registry.ids.size():
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null:
			seen.append(focused.text)
		if seen.has("Yard: from_street") and seen.has("[-] item_test_glove"):
			break
		await _tap(KEY_TAB)
	assert_array(seen).contains(["Yard: from_street", "[-] item_test_glove"])
	assert_bool(_menu.is_open()).is_true()


# --- Quests ---------------------------------------------------------------------------------------------

func test_every_registered_quest_is_listed_in_registry_order_with_its_controls() -> void:
	_menu.open()
	var section := _menu.get_quest_section()
	for quest: QuestData in Fixtures.quests().quests:
		assert_str(section.get_line(quest.id)).is_equal("%s: inactive   approach: -   outcome: -" % quest.id)
	var texts: Array[String] = []
	for button: Button in section.get_buttons(Fixtures.Q_SEAL):
		texts.append(button.text)
	assert_array(texts).is_equal(["Start", "[-] obj_find", "[-] obj_confront", "[-] approach zz_approach_whisper",
			"[-] approach zz_approach_crowbar", "[-] outcome zz_outcome_spared", "[-] outcome zz_outcome_exposed",
			"Fail"])


func test_each_quest_control_applies_its_one_effect_from_debug() -> void:
	_menu.open()
	for button: Button in _menu.get_quest_section().get_buttons(Fixtures.Q_SEAL):
		button.pressed.emit()
	assert_array(_effects.calls).is_equal([
		[T.START_QUEST, Fixtures.Q_SEAL, &"", &"debug"],
		[T.COMPLETE_OBJECTIVE, Fixtures.Q_SEAL, &"obj_find", &"debug"],
		[T.COMPLETE_OBJECTIVE, Fixtures.Q_SEAL, &"obj_confront", &"debug"],
		[T.RECORD_APPROACH, Fixtures.Q_SEAL, &"zz_approach_whisper", &"debug"],
		[T.RECORD_APPROACH, Fixtures.Q_SEAL, &"zz_approach_crowbar", &"debug"],
		[T.RECORD_OUTCOME, Fixtures.Q_SEAL, &"zz_outcome_spared", &"debug"],
		[T.RECORD_OUTCOME, Fixtures.Q_SEAL, &"zz_outcome_exposed", &"debug"],
		[T.FAIL_QUEST, Fixtures.Q_SEAL, &"", &"debug"],
	])
	assert_str((_menu.get_node(^"Status") as Label).text).is_equal("FAIL_QUEST quest_test_seal")


func test_the_quest_lines_and_marks_follow_quests_changed() -> void:
	_menu.open()
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	_quests.set_done(Fixtures.Q_LANTERN, [&"obj_follow"])
	_quests.set_approach(Fixtures.Q_LANTERN, &"zz_approach_crowbar")
	_quests.set_outcome(Fixtures.Q_LANTERN, &"zz_outcome_spared")
	_quests.notify()
	var section := _menu.get_quest_section()
	assert_str(section.get_line(Fixtures.Q_LANTERN)).is_equal(
			"quest_test_lantern: active   approach: zz_approach_crowbar   outcome: zz_outcome_spared")
	var texts: Array[String] = []
	for button: Button in section.get_buttons(Fixtures.Q_LANTERN):
		texts.append(button.text)
	assert_array(texts).is_equal(["Start", "[-] obj_ask", "[x] obj_follow", "[-] obj_gift",
			"[-] approach zz_approach_whisper", "[x] approach zz_approach_crowbar", "[x] outcome zz_outcome_spared",
			"[-] outcome zz_outcome_exposed", "Fail"])


func test_with_the_real_autoloads_start_and_complete_change_the_quest() -> void:
	_saved_registry = Quests.registry
	_used_real_quests = true
	Quests.registry = Fixtures.quests()
	Quests.reset()
	_menu.free()
	var menu := (load(MENU_SCENE) as PackedScene).instantiate() as DebugMenu
	menu.router = _router
	menu.flag_registry = IdRegistry.new()
	menu.debug_build_check = func() -> bool: return true
	add_child(menu)
	_menu = menu
	menu.open()
	var section := menu.get_quest_section()
	section.get_buttons(Fixtures.Q_RIVER)[0].pressed.emit()
	assert_str(String(Quests.status(Fixtures.Q_RIVER))).is_equal("active")
	assert_str(section.get_line(Fixtures.Q_RIVER)).starts_with("quest_test_river: active")
	section.get_buttons(Fixtures.Q_RIVER)[1].pressed.emit()
	assert_bool(Quests.is_objective_done(Fixtures.Q_RIVER, &"obj_map")).is_true()
	assert_str(section.get_buttons(Fixtures.Q_RIVER)[1].text).is_equal("[x] obj_map")


# --- Helpers --------------------------------------------------------------------------------------------

## A real key tap, by keycode and physical keycode, as the M6 QA driver sends it.
func _tap(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _buttons(list: NodePath) -> Array[Button]:
	var found: Array[Button] = []
	for child: Node in _menu.get_node(list).get_children():
		if child is Button and not child.is_queued_for_deletion():
			found.append(child as Button)
	return found


func _texts(list: NodePath) -> Array[String]:
	var texts: Array[String] = []
	for button: Button in _buttons(list):
		texts.append(button.text)
	return texts
