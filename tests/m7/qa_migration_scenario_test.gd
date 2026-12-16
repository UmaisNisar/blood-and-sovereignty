extends GdUnitTestSuite
## QA M7, Done-when 6 in the real game: the three genuine version-1 (M6) saves (tests/m7/fixtures/
## m6_genuine_*.json, read-only) copied into a test save folder, read by the real load menu, loaded through
## Pause > Load with the real SaveManager, SceneRouter and locations, then played and saved again through the
## real save point and save menu. Plus hand-placed version-2 files whose `quests` section is invalid
## (tests/m7/fixtures/qa_v2_*.json): the load menu offers none of them and nothing changes.
## Saves go to user://test_saves/qa_m7_migration (never user://saves), deleted around every test. GameState
## and Quests are reset, and pointed at the real registries, around every test. Fades are 0 s.

const Driver := preload("res://tests/m7/qa_driver_m7.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const SAVE_DIR := "user://test_saves/qa_m7_migration"
const FIXTURES := "res://tests/m7/fixtures/"
const STUDY := &"loc_demo_study"
## Slot → the genuine M6 file placed in it.
const GENUINE: Dictionary[int, String] = {
	0: "m6_genuine_restart_autosave.json",
	1: "m6_genuine_restart_slot_1.json",
	2: "m6_genuine_rich_slot_2.json",
}
const SLOT_FILES: Dictionary[int, String] = {0: "autosave.json", 1: "slot_1.json", 2: "slot_2.json", 3: "slot_3.json"}
const FEARFUL_WITNESS := "I don't want trouble. He went to that door with a letter. That's all I saw, I swear it."
const THREATENED_OPENING := "The lamplighter's hands are shaking. I'll take your fare, not your company."

var _main: Node = null
var _d: Driver = null
var _saved_registry: LocationRegistry
var _saved_fades: Array[float] = []
var _saved_dir: String = ""
var _saved_consequences: ConsequenceRegistry
var _saved_quests: QuestRegistry
var _saved_quests_path: String = ""


func before_test() -> void:
	_saved_consequences = GameState.consequence_registry
	_saved_quests = Quests.registry
	_saved_quests_path = Quests.registry_path
	GameState.consequence_registry = null
	Quests.registry = null
	Quests.registry_path = QuestRegistry.PATH
	GameState.reset()
	Quests.reset()
	Driver.delete_dir(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	_saved_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_saved_registry = SceneRouter.registry
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry
	_set_fades(0.0)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_d = Driver.new(_main)
	_ok(await _d.wait_settled())


func after_test() -> void:
	if _d != null:
		_d.dispose()
		await _d.physics_frames(2)
		_d = null
	get_tree().paused = false
	if _main != null:
		_main.free()
		_main = null
	SceneRouter.setup(null, null, null, null)
	SceneRouter.registry = _saved_registry
	SceneRouter.fade_out_seconds = _saved_fades[0]
	SceneRouter.fade_in_seconds = _saved_fades[1]
	SceneRouter.first_fade_in_seconds = _saved_fades[2]
	Driver.delete_dir(SAVE_DIR)
	SaveManager.save_dir = _saved_dir
	GameState.reset()
	Quests.reset()
	GameState.consequence_registry = _saved_consequences
	Quests.registry = _saved_quests
	Quests.registry_path = _saved_quests_path


func test_each_genuine_m6_save_shows_in_the_load_menu_as_loadable_with_its_place() -> void:
	_place_genuine()
	await _open_load_menu()
	var rows := _d.row_texts(_d.load_menu())
	assert_array(Array(rows)).is_equal(["Autosave | " + _expected_row(0), "Slot 1 | " + _expected_row(1),
			"Slot 2 | " + _expected_row(2), "Slot 3 | Empty"])
	for slot: int in GENUINE:
		var summary := SaveManager.get_summary(slot)
		assert_int(summary.status).override_failure_message("slot %d status %d" % [slot, summary.status]) \
				.is_equal(SaveSlotSummary.Status.READY)
		assert_int(summary.save_version).is_equal(1)
		assert_str(String(summary.location_id)).is_equal(String(STUDY))
		assert_str(rows[slot]).contains("Study")
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_ESCAPE)


func test_each_genuine_m6_save_loads_through_the_menu_with_its_state_intact_and_no_quests() -> void:
	_place_genuine()
	for slot: int in GENUINE:
		var file := _fixture_json(GENUINE[slot])
		GameState.reset()
		Quests.reset()
		_ok(await _d.load_row(slot))
		assert_dict(_json(GameState.to_save_data())).override_failure_message("slot %d game_state" % slot) \
				.is_equal(file["game_state"])
		assert_dict(Quests.to_save_data()).is_empty()
		assert_str(String(Quests.status(Driver.QUEST))).is_equal("inactive")
		assert_str(String(_d.here())).is_equal(String(STUDY))
		assert_vector(_d.player().global_position).is_equal(Driver.REST_FEET)
		assert_int(SaveManager.get_playtime_seconds()).is_greater_equal(int(file["playtime_seconds"]))
		assert_bool(_d.player().is_input_enabled() and not get_tree().paused).is_true()
	# Nothing was written by loading: the files are still the genuine bytes.
	for slot: int in GENUINE:
		assert_array(Array(FileAccess.get_file_as_bytes(SAVE_DIR.path_join(SLOT_FILES[slot])))) \
				.is_equal(Array(FileAccess.get_file_as_bytes(FIXTURES + GENUINE[slot])))


func test_a_migrated_save_plays_the_quest_and_the_next_save_is_the_current_version_with_the_original_as_backup() -> void:
	_place_genuine()
	_ok(await _d.load_row(1))  # flags letter + ferryman called, lamplighter fearful, threatened_innocent
	assert_bool(GameState.has_item(Driver.LETTER)).is_false()
	# The quest starts from the migrated state: the letter, read again.
	_ok(await _d.read_letter())
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")
	assert_bool(GameState.has_item(Driver.LETTER)).is_true()

	_ok(await _d.use_save_point())  # also autosaves over the genuine autosave
	_ok(await _d.save_to_slot(1))
	await _d.press(KEY_ESCAPE)
	for slot: int in [0, 1]:
		var written := _read_json(SAVE_DIR.path_join(SLOT_FILES[slot]))
		assert_int(int(written.get("save_version", 0))).is_equal(SaveManager.SAVE_VERSION)
		assert_bool(written.has("vitals")).is_false()  # M14: version 7 has no Blood section
		assert_dict(written.get("quests", {}) as Dictionary).is_equal({"quest_demo_broken_seal":
				{"status": "active", "objectives": [], "approach": "", "outcome": ""}})
		assert_array(Array(FileAccess.get_file_as_bytes(SAVE_DIR.path_join(SLOT_FILES[slot] + ".bak")))) \
				.override_failure_message("slot %d .bak is not the genuine version-1 file" % slot) \
				.is_equal(Array(FileAccess.get_file_as_bytes(FIXTURES + GENUINE[slot])))
	# The untouched slot keeps its version-1 file and no backup.
	assert_bool(FileAccess.file_exists(SAVE_DIR.path_join("slot_2.json.bak"))).is_false()

	# And plays to the end: the Ferryman is already called and the M5 threat colours his opening.
	_ok(await _d.study_to_street())
	_ok(await _d.street_to_yard())
	_ok(await _d.talk_to(&"Ferryman"))
	_ok(await _d.choose_text(Driver.ASK))
	_ok(await _d.finish_conversation())
	var witness := await _d.listen(&"Lamplighter")
	assert_bool(witness.has(FEARFUL_WITNESS)).override_failure_message("witness lines %s" % witness).is_true()
	_ok(await _d.talk_to(&"Ferryman"))
	assert_str(_d.box().get_text()).is_equal(THREATENED_OPENING)
	_ok(await _d.choose_text(Driver.TESTIMONY))
	_ok(await _d.settle(Driver.WORD))
	assert_dict(_d.quest_record()).is_equal({"status": "completed",
			"objectives": ["obj_demo_settle", "obj_demo_witness"], "approach": "talk", "outcome": "word_given"})
	assert_array(Array(await _d.listen(&"Ferryman"))).is_equal([Driver.AFTER_TALK, Driver.AFTER_WORD])


func test_version_2_saves_with_an_invalid_quests_section_are_unloadable_and_change_nothing() -> void:
	var placed: Dictionary[int, String] = {0: "qa_v2_valid_active.json", 1: "qa_v2_unknown_objective.json",
			2: "qa_v2_bad_status.json", 3: "qa_v2_unknown_quest.json"}
	for slot: int in placed:
		_ok(Driver.write_bytes(SAVE_DIR.path_join(SLOT_FILES[slot]), FileAccess.get_file_as_bytes(FIXTURES + placed[slot])))
	_ok(await _d.start_quest())  # a state worth losing: the quest active, the letter held
	var game_before := GameState.to_save_data()
	var quests_before := Quests.to_save_data()
	var files_before := _files_on_disk()

	await _open_load_menu()
	var menu := _d.load_menu()
	assert_array(Array(_d.row_texts(menu))).is_equal(["Autosave | " + _expected_row(0),
			"Slot 1 | Damaged — can't be loaded", "Slot 2 | Damaged — can't be loaded",
			"Slot 3 | Damaged — can't be loaded"])
	for index: int in [1, 2, 3]:
		_ok(await _d.select_row(menu, index))
		await _d.press(KEY_E)
		await _d.frames(2)
		assert_str(menu.get_message()).is_equal("That slot can't be loaded.")
		assert_bool(menu.is_open()).is_true()
	assert_array(_d.loads).is_empty()
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_ESCAPE)
	# What SaveManager says about them, asked directly: refused as invalid data, before anything is applied.
	for slot: int in [1, 2, 3]:
		assert_int(SaveManager.load_slot(slot)).override_failure_message("slot %d" % slot).is_equal(ERR_INVALID_DATA)
	assert_dict(GameState.to_save_data()).is_equal(game_before)
	assert_dict(Quests.to_save_data()).is_equal(quests_before)
	assert_str(String(_d.here())).is_equal(String(STUDY))
	assert_dict(_files_on_disk()).is_equal(files_before)

	# The control, the same envelope with a valid quests section, loads with its quest state.
	_ok(await _d.load_row(0))
	assert_dict(_d.quest_record()).is_equal({"status": "active", "objectives": ["obj_demo_witness"],
			"approach": "talk", "outcome": ""})


# --- Helpers ----------------------------------------------------------------------------------------------

func _place_genuine() -> void:
	for slot: int in GENUINE:
		var bytes := FileAccess.get_file_as_bytes(FIXTURES + GENUINE[slot])
		assert_int(bytes.size()).is_greater(0)
		_ok(Driver.write_bytes(SAVE_DIR.path_join(SLOT_FILES[slot]), bytes))


func _open_load_menu() -> void:
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	assert_bool(_d.load_menu().is_open()).override_failure_message("the load menu did not open").is_true()


## What a slot row shows after its slot name, from the save on disk: "Study | 0:03 | 2026-11-02 21:04".
func _expected_row(slot: int) -> String:
	var summary := SaveManager.get_summary(slot)
	var registry := load(REGISTRY_PATH) as LocationRegistry
	return "%s | %s | %s" % [registry.display_name(summary.location_id), SlotRow.format_playtime(summary.playtime_seconds),
			SlotRow.format_date(summary.saved_at_unix, SlotRow.system_utc_offset_minutes())]


func _fixture_json(file_name: String) -> Dictionary:
	return _read_json(FIXTURES + file_name)


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _json(data: Dictionary) -> Variant:
	return JSON.parse_string(JSON.stringify(data))


## file name → its bytes as hex, for every file in the test save folder.
func _files_on_disk() -> Dictionary:
	var files: Dictionary = {}
	for file_name: String in DirAccess.get_files_at(SAVE_DIR):
		files[file_name] = FileAccess.get_file_as_bytes(SAVE_DIR.path_join(file_name)).hex_encode()
	return files


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()


func _set_fades(seconds: float) -> void:
	SceneRouter.fade_out_seconds = seconds
	SceneRouter.fade_in_seconds = seconds
	SceneRouter.first_fade_in_seconds = seconds
