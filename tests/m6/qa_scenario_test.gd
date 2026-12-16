extends GdUnitTestSuite
## QA M6: save, load, the menus and the debug menu in the real game (core/main/main.tscn, the real
## SaveManager, SceneRouter, locations, player, menus and dialogue), driven by injected key events through
## tests/m6/qa_driver.gd. Saves go to user://test_saves/qa_scenario (never user://saves), deleted around
## every test. Fades are 0 s except where a test needs a transition long enough to press a key in.
## Corruption cases use files placed by hand (qa_driver.place_corruption_files, fixtures/qa_*).

const Driver := preload("res://tests/m6/qa_driver.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const SAVE_DIR := "user://test_saves/qa_scenario"
const STREET := &"loc_demo_street"
const STUDY := &"loc_demo_study"
const YARD := &"loc_demo_yard"
const REST := &"rest"
const NPC_LAYER := 1 << 2
const FIRST_LINE := "Mind the ladder. Four lamps left, and one pair of hands to light them."
const AGAIN_FEARFUL := "I called him. He's at the gate. I've done what you asked."

var _main: Node = null
var _d: Driver = null
var _saved_registry: LocationRegistry
var _saved_fades: Array[float] = []
var _saved_dir: String = ""
## "opened save", "closed pause", … from EventBus.menu_opened / menu_closed.
var _menu_events: PackedStringArray = []
## [location_id, spawn_id] per EventBus.save_point_used.
var _used: Array[Array] = []
## The autosave result per EventBus.save_point_used (its third argument, after the code review).
var _autosave_errors: Array[Error] = []


func before_test() -> void:
	GameState.reset()
	Driver.delete_dir(SAVE_DIR)
	_saved_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_saved_registry = SceneRouter.registry
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry
	_set_fades(0.0)
	_menu_events = []
	_used = []
	_autosave_errors = []
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	EventBus.save_point_used.connect(_on_save_point_used)
	await _start_main(Callable())


func after_test() -> void:
	await _stop_main()
	get_tree().paused = false
	EventBus.menu_opened.disconnect(_on_menu_opened)
	EventBus.menu_closed.disconnect(_on_menu_closed)
	EventBus.save_point_used.disconnect(_on_save_point_used)
	SceneRouter.registry = _saved_registry
	SceneRouter.fade_out_seconds = _saved_fades[0]
	SceneRouter.fade_in_seconds = _saved_fades[1]
	SceneRouter.first_fade_in_seconds = _saved_fades[2]
	Driver.delete_dir(SAVE_DIR)
	SaveManager.save_dir = _saved_dir
	GameState.reset()


# --- Save point, save menu, overwrite ---------------------------------------------------------------------

func test_the_save_point_autosaves_opens_the_save_menu_and_saves_to_slot_1() -> void:
	_ok(await _d.street_to_study())
	_ok(await _d.walk_to_save_point())
	assert_str(_d.prompt().get_text()).is_equal("[E] Rest")
	await _d.press(KEY_E)
	var menu := _d.save_menu()
	assert_bool(menu.is_open()).is_true()
	assert_array(_used).is_equal([[STUDY, REST]])
	assert_array(_d.saves).is_equal([[0, OK]])
	assert_bool(FileAccess.file_exists(SAVE_DIR + "/autosave.json")).is_true()
	assert_bool(get_tree().paused).is_false()
	assert_bool(_d.player().is_input_enabled()).is_false()
	assert_bool(_d.prompt().visible).is_false()
	assert_array(_d.row_texts(menu)).is_equal(["Slot 1 | Empty", "Slot 2 | Empty", "Slot 3 | Empty"])
	# Blocked: walking moves neither the player nor the selection.
	var feet := _d.player().global_position
	await _d.hold(KEY_A, 20)
	assert_vector(_d.player().global_position).is_equal(feet)

	var state := GameState.to_save_data()
	await _d.press(KEY_E)  # slot 1 is empty: saves at once
	assert_array(_d.saves).is_equal([[0, OK], [1, OK]])
	assert_str(menu.get_message()).is_equal("Saved.")
	assert_str(_d.row_texts(menu)[0]).is_equal("Slot 1 | " + _expected_row(1))
	var file := _read_json(SAVE_DIR + "/slot_1.json")
	assert_dict(file["checkpoint"]).is_equal({"location_id": "loc_demo_study", "spawn_id": "rest"})
	assert_dict(file["game_state"]).is_equal(JSON.parse_string(JSON.stringify(state)))

	# Occupied: asks first, Cancel selected; Cancel writes nothing.
	var before := FileAccess.get_file_as_bytes(SAVE_DIR + "/slot_1.json")
	await _d.press(KEY_E)
	assert_bool(menu.is_confirming()).is_true()
	assert_array(menu.get_confirm().get_options()).is_equal(["Overwrite", "Cancel"])
	assert_int(menu.get_confirm().get_selected()).is_equal(ConfirmBox.CANCEL_INDEX)
	assert_str(menu.get_confirm().get_text()).is_equal("Overwrite Slot 1?\n" + _expected_row(1).replace(" | ", ", "))
	await _d.press(KEY_E)
	assert_bool(menu.is_confirming()).is_false()
	assert_bool(menu.is_open()).is_true()
	assert_int(_d.saves.size()).is_equal(2)
	assert_bool(FileAccess.file_exists(SAVE_DIR + "/slot_1.json.bak")).is_false()
	# Overwrite: up to "Overwrite", interact. The previous save becomes the backup.
	await _d.press(KEY_E)
	await _d.press(KEY_W)
	assert_int(menu.get_confirm().get_selected()).is_equal(ConfirmBox.CONFIRM_INDEX)
	await _d.press(KEY_E)
	assert_array(_d.saves.back()).is_equal([1, OK])
	assert_str(menu.get_message()).is_equal("Saved.")
	assert_array(Array(FileAccess.get_file_as_bytes(SAVE_DIR + "/slot_1.json.bak"))).is_equal(Array(before))

	# Esc closes only the save menu; the prompt comes back.
	await _d.press(KEY_ESCAPE)
	assert_bool(menu.is_open()).is_false()
	assert_bool(_d.pause_menu().is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_bool(_d.player().is_input_enabled()).is_true()
	await _d.physics_frames(3)
	assert_str(_d.prompt().get_text()).is_equal("[E] Rest")


# --- Load: the real round trip ----------------------------------------------------------------------------

func test_loading_slot_1_returns_to_rest_with_exactly_the_saved_state_and_no_ferryman() -> void:
	_ok(await _d.street_to_study())
	_ok(await _d.read_letter())
	assert_bool(GameState.has_flag(Driver.LETTER_FLAG)).is_true()
	_ok(await _d.use_save_point())
	_ok(await _d.save_to_slot(1))
	var saved := GameState.to_save_data()
	await _d.press(KEY_ESCAPE)

	_ok(await _d.study_to_street())
	_ok(await _d.street_to_yard())
	_assert_ferryman(false)
	_ok(await _d.threaten_lamplighter())
	assert_bool(GameState.has_flag(Driver.FERRYMAN_FLAG)).is_true()
	assert_str(String(GameState.get_attitude(Driver.LAMPLIGHTER))).is_equal("fearful")
	assert_bool(GameState.has_choice(Driver.THREAT_TAG)).is_true()
	_assert_ferryman(true)

	# The pause menu: Resume, Load, Audio (M12), Quit; the tree is paused and the player doesn't move.
	await _d.press(KEY_ESCAPE)
	var pause := _d.pause_menu()
	assert_bool(pause.is_open()).is_true()
	assert_array(pause.get_item_texts()).is_equal(["Resume", "Load", "Settings", "Quit"])
	assert_int(pause.get_selected()).is_equal(PauseMenu.Item.RESUME)
	assert_bool(get_tree().paused).is_true()
	assert_bool(_d.player().is_input_enabled()).is_false()
	var feet := _d.player().global_position
	await _d.hold(KEY_D, 20)
	assert_vector(_d.player().global_position).is_equal(feet)

	await _d.press(KEY_S)
	await _d.press(KEY_E)
	var load_menu := _d.load_menu()
	assert_bool(load_menu.is_open()).is_true()
	assert_array(_d.row_texts(load_menu)).is_equal(["Autosave | " + _expected_row(0), "Slot 1 | " + _expected_row(1),
			"Slot 2 | Empty", "Slot 3 | Empty"])
	_ok(await _d.select_row(load_menu, 1))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(func() -> bool: return not _d.loads.is_empty(), "load_finished"))
	assert_array(_d.loads).is_equal([[1, OK]])
	_ok(await _d.wait_settled())

	assert_str(String(_d.here())).is_equal(String(STUDY))
	assert_vector(_d.player().global_position).is_equal(Driver.REST_FEET)
	assert_that(_d.player().facing).is_equal(Vector2i.UP)
	assert_dict(GameState.to_save_data()).is_equal(saved)
	assert_bool(pause.is_open()).is_false()
	assert_bool(load_menu.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_bool(_d.player().is_input_enabled()).is_true()

	# The Ferryman's flag was unset in the save: he is gone from the yard and the first conversation is back.
	_ok(await _d.study_to_street())
	_ok(await _d.street_to_yard())
	_assert_ferryman(false)
	assert_str(await _talk_line(&"Lamplighter")).is_equal(FIRST_LINE)


func test_a_saved_attitude_choice_and_flag_come_back_over_a_different_state() -> void:
	_ok(await _d.street_to_yard())
	_ok(await _d.threaten_lamplighter())
	_ok(await _d.yard_to_street())
	_ok(await _d.street_to_study())
	_ok(await _d.use_save_point())
	_ok(await _d.save_to_slot(2))
	var saved := GameState.to_save_data()
	assert_array(saved["choices"]).has_size(1)
	await _d.press(KEY_ESCAPE)

	GameState.reset()  # stands in for any later, different state
	_ok(await _d.load_row(2))
	assert_dict(GameState.to_save_data()).is_equal(saved)
	assert_str(String(GameState.get_attitude(Driver.LAMPLIGHTER))).is_equal("fearful")
	assert_bool(GameState.has_choice(Driver.THREAT_TAG)).is_true()
	assert_vector(_d.player().global_position).is_equal(Driver.REST_FEET)
	_ok(await _d.study_to_street())
	_ok(await _d.street_to_yard())
	_assert_ferryman(true)
	assert_str(await _talk_line(&"Lamplighter")).is_equal(AGAIN_FEARFUL)


# --- Input: blocking, consuming, Esc ----------------------------------------------------------------------

func test_esc_never_closes_one_menu_and_opens_another() -> void:
	_ok(await _d.street_to_study())
	_ok(await _d.use_save_point())
	_menu_events.clear()
	await _d.press(KEY_ESCAPE)
	await _d.frames(3)
	assert_array(_menu_events).is_equal(["closed save"])
	assert_bool(get_tree().paused).is_false()

	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.pause_menu().is_open()).is_true()
	assert_bool((_d.pause_menu().get_node(^"Box") as Control).visible).is_true()
	await _d.press(KEY_ESCAPE)
	await _d.frames(3)
	assert_array(_menu_events).is_equal(["closed save", "opened pause", "opened load", "closed load", "closed pause"])
	assert_bool(get_tree().paused).is_false()

	# Quit asks first with Cancel selected; Cancel and Esc both go back to the pause menu.
	var quits: Array[int] = []
	_d.pause_menu().quit_handler = func() -> void: quits.append(1)
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_S)
	await _d.press(KEY_S)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	var confirm := _d.pause_menu().get_confirm()
	assert_bool(confirm.is_asking()).is_true()
	assert_array(confirm.get_options()).is_equal(["Quit", "Cancel"])
	assert_int(confirm.get_selected()).is_equal(ConfirmBox.CANCEL_INDEX)
	await _d.press(KEY_E)
	assert_bool(confirm.is_asking()).is_false()
	await _d.press(KEY_E)
	await _d.press(KEY_ESCAPE)
	assert_bool(confirm.is_asking()).is_false()
	assert_bool(_d.pause_menu().is_open()).is_true()
	assert_array(quits).is_empty()
	await _d.press(KEY_ESCAPE)

	# The debug menu: Esc closes it and nothing else opens.
	await _d.press(KEY_F1)
	assert_bool(_d.debug_menu().is_open()).is_true()
	await _d.press(KEY_ESCAPE)
	await _d.frames(3)
	assert_bool(_d.debug_menu().is_open()).is_false()
	assert_bool(_d.pause_menu().is_open()).is_false()
	assert_array(_menu_events.slice(5)).is_equal(["opened pause", "closed pause", "opened debug", "closed debug"])
	assert_bool(get_tree().paused).is_false()
	assert_bool(_d.player().is_input_enabled()).is_true()


## Standing at the save point with it as the target, the press that a menu takes never also uses it.
func test_menus_consume_the_press_that_would_reach_the_world() -> void:
	_ok(await _d.street_to_study())
	_ok(await _d.walk_to_save_point())
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.pause_menu().is_open()).is_true()
	await _d.press(KEY_E)  # Resume
	await _d.physics_frames(3)
	assert_bool(_d.pause_menu().is_open()).is_false()
	assert_array(_used).is_empty()
	assert_array(_d.saves).is_empty()

	await _d.press(KEY_F1)
	await _d.press(KEY_SPACE)  # `interact` and ui_accept: the focused flag button takes it
	assert_bool(GameState.has_flag(Driver.LETTER_FLAG)).is_true()
	assert_array(_used).is_empty()
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.debug_menu().is_open()).is_false()

	await _d.press(KEY_E)
	assert_bool(_d.save_menu().is_open()).is_true()
	await _d.press(KEY_E)  # saves to slot 1; no second use of the save point
	assert_array(_used).is_equal([[STUDY, REST]])
	assert_array(_d.saves).is_equal([[0, OK], [1, OK]])
	await _d.press(KEY_ESCAPE)
	await _d.physics_frames(3)
	await _d.press(KEY_E)  # control: the save point was the target all along
	assert_int(_used.size()).is_equal(2)


func test_pause_and_debug_are_unavailable_during_dialogue_inspect_and_transitions() -> void:
	_ok(await _d.street_to_yard())
	_ok(await _d.face_npc(&"Lamplighter"))
	await _d.press(KEY_E)
	assert_bool(_d.box().is_open()).is_true()
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_F1)
	assert_bool(_d.pause_menu().is_open()).is_false()
	assert_bool(_d.debug_menu().is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_bool(_d.box().is_open()).is_true()
	_ok(await _d.advance_to_choice())
	_ok(await _d.choose(0))
	_ok(await _d.finish_conversation())
	await _assert_pause_opens_and_closes()

	_ok(await _d.yard_to_street())
	_ok(await _d.street_to_study())
	_d.player().place_at(Vector2(252, 172), Vector2i.UP)
	_ok(await _d.await_target(&"InspectLetter"))
	await _d.press(KEY_E)
	assert_bool(_d.notice().is_open()).is_true()
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_F1)
	assert_bool(_d.pause_menu().is_open()).is_false()
	assert_bool(_d.debug_menu().is_open()).is_false()
	for i: int in 4:
		if _d.notice().is_open():
			await _d.press(KEY_E)
	assert_bool(_d.notice().is_open()).is_false()
	await _assert_pause_opens_and_closes()

	# A door's transition, slowed so a key lands in it.
	_ok(await _d.use_save_point())  # also leaves an autosave for the load below
	await _d.press(KEY_ESCAPE)
	_set_fades(0.4)
	_d.player().place_at(Vector2(328, 64), Vector2i.UP)
	await _d.hold(KEY_W, 20)
	_ok(await _d.await_target(&"DoorToStreet"))
	await _press_during_transition(KEY_E)
	_ok(await _d.wait_settled())
	assert_str(String(_d.here())).is_equal(String(STREET))

	# A load's transition.
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	await _press_during_transition(KEY_E)
	_ok(await _d.wait_settled())
	assert_array(_d.loads).is_equal([[0, OK]])
	assert_str(String(_d.here())).is_equal(String(STUDY))
	_set_fades(0.0)
	await _assert_pause_opens_and_closes()


# --- Debug menu -------------------------------------------------------------------------------------------

func test_the_debug_menu_toggles_a_flag_adds_an_item_and_jumps_with_keys() -> void:
	await _d.press(KEY_F1)
	var debug := _d.debug_menu()
	assert_bool(debug.is_open()).is_true()
	assert_bool(_d.player().is_input_enabled()).is_false()
	var first := get_viewport().gui_get_focus_owner() as Button
	assert_object(first).is_not_null()
	assert_str(String(first.get_meta(&"flag", &""))).is_equal(String(Driver.LETTER_FLAG))
	await _d.press(KEY_ENTER)
	assert_bool(GameState.has_flag(Driver.LETTER_FLAG)).is_true()
	assert_str(first.text).is_equal("[x] flag_demo_read_letter")
	await _d.press(KEY_ENTER)
	assert_bool(GameState.has_flag(Driver.LETTER_FLAG)).is_false()
	assert_str(first.text).is_equal("[-] flag_demo_read_letter")
	await _d.press(KEY_DOWN)
	await _d.press(KEY_ENTER)
	assert_bool(GameState.has_flag(Driver.FERRYMAN_FLAG)).is_true()

	# M7: items come from the item registry. The first item's button is focused as a click would; Enter gives it.
	var first_item := debug.get_node(^"ItemScroll/List").get_child(0) as Button
	first_item.grab_focus()
	await _d.press(KEY_ENTER)
	assert_bool(GameState.has_item(&"item_demo_letter")).is_true()

	# Tab through the controls to the yard's spawn, then Enter.
	var reached: bool = false
	# One Tab per control: the flag list grows with the registry (M14 added the hint and visited flags).
	for i: int in 60 + (load(IdRegistry.FLAGS_PATH) as IdRegistry).ids.size():
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused != null and focused.text == "Yard: from_street":
			reached = true
			break
		await _d.press(KEY_TAB)
	assert_bool(reached).override_failure_message("Tab never reached 'Yard: from_street'").is_true()
	await _d.press(KEY_ENTER)
	assert_bool(debug.is_open()).is_false()
	_ok(await _d.wait_settled())
	assert_str(String(_d.here())).is_equal(String(YARD))
	var spawn := SceneRouter.current_location().get_spawn(&"from_street")
	assert_vector(_d.player().global_position).is_equal(spawn.global_position)
	_assert_ferryman(true)  # the flag set from the menu
	assert_bool(_d.player().is_input_enabled()).is_true()


## Release builds: only the injectable check can be tested here (no export preset exists until M12).
func test_with_the_release_check_main_has_no_debug_menu_and_f1_does_nothing() -> void:
	await _stop_main()
	await _start_main(_as_release_build)
	await _d.frames(2)
	assert_object(_d.debug_menu()).is_null()
	_menu_events.clear()
	await _d.press(KEY_F1)
	assert_array(_menu_events).is_empty()
	assert_bool(_d.player().is_input_enabled()).is_true()
	await _assert_pause_opens_and_closes()


# --- Files placed by hand ---------------------------------------------------------------------------------

func test_hand_placed_files_show_their_state_and_only_good_rows_load() -> void:
	assert_bool(Driver.place_corruption_files(SAVE_DIR)).is_true()
	var files := _files_on_disk()
	var before := GameState.to_save_data()
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	var menu := _d.load_menu()
	var hand := _date("2026-10-30T18:40:00Z")
	var backup := _date("2026-10-29T09:15:00Z")
	assert_array(_d.row_texts(menu)).is_equal([
		"Autosave | Study | 0:12 | %s" % hand,
		"Slot 1 | Damaged — can't be loaded",
		"Slot 2 | Made by a newer version",
		"Slot 3 | Yard | 1:02 | %s | Latest save damaged — loads the backup from %s" % [backup, backup],
	])
	for index: int in [1, 2]:
		_ok(await _d.select_row(menu, index))
		await _d.press(KEY_E)
		assert_str(menu.get_message()).is_equal("That slot can't be loaded.")
		assert_bool(menu.is_open()).is_true()
		assert_bool(get_tree().paused).is_true()
	assert_array(_d.loads).is_empty()
	assert_dict(GameState.to_save_data()).is_equal(before)
	assert_str(String(_d.here())).is_equal(String(STREET))

	# The backup row loads the backup: the yard, its state.
	_ok(await _d.select_row(menu, 3))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(func() -> bool: return not _d.loads.is_empty(), "load_finished"))
	_ok(await _d.wait_settled())
	assert_array(_d.loads).is_equal([[3, OK]])
	assert_str(String(_d.here())).is_equal(String(YARD))
	assert_vector(_d.player().global_position).is_equal(
			SceneRouter.current_location().get_spawn(&"from_street").global_position)
	var expected: Variant = _read_json(Driver.FIXTURES + Driver.BACKUP)["game_state"]
	assert_dict(_json_round_trip(GameState.to_save_data())).is_equal(expected)
	_assert_ferryman(true)
	# Reading and loading changed no file.
	assert_dict(_files_on_disk()).is_equal(files)


func test_the_hand_edited_autosave_loads_and_its_unknown_keys_are_ignored() -> void:
	assert_bool(Driver.place_corruption_files(SAVE_DIR)).is_true()
	_ok(await _d.load_row(0))
	assert_array(_d.loads).is_equal([[0, OK]])
	assert_str(String(_d.here())).is_equal(String(STUDY))
	assert_vector(_d.player().global_position).is_equal(Driver.REST_FEET)
	assert_dict(_json_round_trip(GameState.to_save_data())).is_equal({
		"flags": ["flag_demo_ferryman_called", "flag_demo_read_letter"],
		"counters": {},
		"items": [],
		"attitudes": {"char_demo_lamplighter": "fearful"},
		"choices": [{"tag": "threatened_innocent", "source": "qa_hand_edit", "night": 0.0}],
		"night": 0.0,
	})


func test_saving_over_damaged_slots_works_and_keeps_the_good_backup() -> void:
	assert_bool(Driver.place_corruption_files(SAVE_DIR)).is_true()
	var placed := _files_on_disk()
	_ok(await _d.street_to_study())
	_ok(await _d.use_save_point())
	# The autosave: the hand-edited file was good, so it is the backup now; the leftover .tmp is gone.
	assert_array(_d.saves).is_equal([[0, OK]])
	var after_autosave := _files_on_disk()
	assert_str(after_autosave["autosave.json.bak"]).is_equal(placed["autosave.json"])
	assert_bool(after_autosave.has("autosave.json.tmp")).is_false()
	assert_int(SaveManager.get_summary(0).status).is_equal(SaveSlotSummary.Status.READY)

	var backup := _date("2026-10-29T09:15:00Z")
	var menu := _d.save_menu()
	assert_array(_d.row_texts(menu)).is_equal(["Slot 1 | Damaged — can't be loaded", "Slot 2 | Made by a newer version",
			"Slot 3 | Yard | 1:02 | %s | Latest save damaged — loads the backup from %s" % [backup, backup]])
	for slot: int in [1, 3, 2]:
		_ok(await _d.select_row(menu, slot - 1))
		await _d.press(KEY_E)
		assert_bool(menu.is_confirming()).override_failure_message("slot %d did not ask" % slot).is_true()
		await _d.press(KEY_W)
		await _d.press(KEY_E)
		assert_array(_d.saves.back()).is_equal([slot, OK])
		assert_str(menu.get_message()).is_equal("Saved.")
		assert_int(SaveManager.get_summary(slot).status).is_equal(SaveSlotSummary.Status.READY)
	assert_array(_d.row_texts(menu)).is_equal(["Slot 1 | " + _expected_row(1), "Slot 2 | " + _expected_row(2),
			"Slot 3 | " + _expected_row(3)])
	var files := _files_on_disk()
	# Damaged with no backup: replaced, and no backup is made of the damage.
	assert_bool(files.has("slot_1.json.bak")).is_false()
	# Damaged with a good backup: the good backup stays.
	assert_str(files["slot_3.json.bak"]).is_equal(placed["slot_3.json.bak"])
	# Made by a newer version: kept as the backup (SaveManager treats it as a save worth keeping).
	assert_str(files["slot_2.json.bak"]).is_equal(placed["slot_2.json"])
	assert_bool(files.keys().any(func(name: Variant) -> bool: return String(name).ends_with(".tmp"))).is_false()
	await _d.press(KEY_ESCAPE)


## QA finding (see the M6 QA report): a failed autosave is not shown to the player. This pins what does
## work: the failure is reported on save_finished, the menu still opens, and a manual save still succeeds.
## A folder in the place of autosave.json.tmp makes the autosave's write fail.
func test_a_failed_autosave_still_opens_the_menu_and_a_manual_save_works() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR.path_join("autosave.json.tmp"))
	_ok(await _d.street_to_study())
	_ok(await _d.use_save_point())
	assert_array(_d.saves).is_equal([[0, ERR_FILE_CANT_WRITE]])
	assert_bool(FileAccess.file_exists(SAVE_DIR + "/autosave.json")).is_false()
	assert_bool(_d.save_menu().is_open()).is_true()
	# Code review M6: the failure reaches the menu and the player is told.
	assert_array(_autosave_errors).is_equal([ERR_FILE_CANT_WRITE])
	assert_str(_d.save_menu().get_message()).contains("Autosave failed")
	_ok(await _d.save_to_slot(1))
	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.READY)
	await _d.press(KEY_ESCAPE)


# --- Helpers ----------------------------------------------------------------------------------------------

func _start_main(configure: Callable) -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	if configure.is_valid():
		configure.call(_main)
	add_child(_main)
	_d = Driver.new(_main)
	_ok(await _d.wait_settled())


func _stop_main() -> void:
	if _d != null:
		_d.dispose()
		await _d.physics_frames(2)
		_d = null
	get_tree().paused = false
	if _main != null:
		_main.free()
		_main = null
	SceneRouter.setup(null, null, null, null)


## Before Main's _ready: the debug menu's build check answers "release".
func _as_release_build(main: Node) -> void:
	(main.get_node(^"UI/DebugMenu") as DebugMenu).debug_build_check = _is_debug_build_never


func _is_debug_build_never() -> bool:
	return false


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()


func _set_fades(seconds: float) -> void:
	SceneRouter.fade_out_seconds = seconds
	SceneRouter.fade_in_seconds = seconds
	SceneRouter.first_fade_in_seconds = seconds


## Presses `code` to start a transition, then Esc and F1 while it runs: neither menu may open.
func _press_during_transition(code: Key) -> void:
	_d.key(code, true)
	_ok(await _d.wait_until(SceneRouter.is_transitioning, "a transition"))
	_d.key(code, false)
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_F1)
	assert_bool(SceneRouter.is_transitioning()).override_failure_message("the transition ended too soon").is_true()
	assert_bool(_d.pause_menu().is_open()).is_false()
	assert_bool(_d.debug_menu().is_open()).is_false()
	assert_bool(get_tree().paused).is_false()


## Control: once nothing else is up, Esc opens the pause menu, and Esc closes it.
func _assert_pause_opens_and_closes() -> void:
	await _d.frames(2)
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.pause_menu().is_open()).override_failure_message("Esc did not open the pause menu").is_true()
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.pause_menu().is_open()).is_false()


## What a slot row shows after its slot name, from the save on disk: "Study | 0:03 | 2026-11-02 21:04".
func _expected_row(slot: int) -> String:
	var summary := SaveManager.get_summary(slot)
	var registry := load(REGISTRY_PATH) as LocationRegistry
	return "%s | %s | %s" % [registry.display_name(summary.location_id), SlotRow.format_playtime(summary.playtime_seconds),
			SlotRow.format_date(summary.saved_at_unix, SlotRow.system_utc_offset_minutes())]


func _date(utc: String) -> String:
	return SlotRow.format_date(SaveEnvelope.parse_time(utc), SlotRow.system_utc_offset_minutes())


func _talk_line(npc_name: StringName) -> String:
	if not await _d.face_npc(npc_name):
		return "<no target: %s>" % _d.error
	await _d.press(KEY_E)
	if not _d.box().is_open():
		return "<the box did not open>"
	var line := _d.box().get_text()
	_ok(await _d.finish_conversation())
	return line


func _assert_ferryman(present: bool) -> void:
	var ferryman := _d.npc(&"Ferryman")
	assert_object(ferryman).is_not_null()
	if ferryman == null:
		return
	assert_bool(ferryman.visible).override_failure_message("Ferryman visible: expected %s" % present).is_equal(present)
	assert_int(ferryman.collision_layer).is_equal(NPC_LAYER if present else 0)
	assert_bool(ferryman.get_hook().enabled).is_equal(present)


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _json_round_trip(data: Dictionary) -> Variant:
	return JSON.parse_string(JSON.stringify(data))


## file name → its bytes as hex, for every file in the test save folder.
func _files_on_disk() -> Dictionary:
	var files: Dictionary = {}
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return files
	for file_name: String in dir.get_files():
		files[file_name] = FileAccess.get_file_as_bytes(SAVE_DIR.path_join(file_name)).hex_encode()
	return files


func _on_menu_opened(menu_id: StringName) -> void:
	_menu_events.append("opened %s" % menu_id)


func _on_menu_closed(menu_id: StringName) -> void:
	_menu_events.append("closed %s" % menu_id)


func _on_save_point_used(location_id: StringName, spawn_id: StringName, autosave_error: Error) -> void:
	_used.append([location_id, spawn_id])
	_autosave_errors.append(autosave_error)
