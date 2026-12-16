extends GdUnitTestSuite
## Guard (M12 plan G5): no test or QA harness that boots the real main scene can write the player's real audio
## settings file. Main points the `Audio` autoload at the real file only when no path is set yet **and** Main is
## the scene the game started with (`get_tree().current_scene`); with an empty path Audio reads and writes
## nothing (its contract), and Main and the AudioDirector never save settings. So:
## 1. the decision table (Main.audio_settings_path_for);
## 2. Main booted the way every test and harness boots it (instanced under another scene) leaves
##    Audio.settings_path as it was: empty stays empty, a test path stays the test path;
## 3. statically: Main and the director never call save_settings; no file under tests/ or tools/ that loads
##    main.tscn makes it the started scene (current_scene, change_scene_to_*); no Python runner launches the game
##    without `--scene` or with main.tscn; no code under tests/ or tools/ names the real file (comments may),
##    and every settings path a test sets as a literal is under user://test_settings/.
## The real file is never opened, listed or checked here.

const MAIN_SCENE := "res://core/main/main.tscn"
const TEST_PATH := "user://test_settings/director_settings_guard.cfg"
const TIMEOUT_MS := 4000
## Booting Main could reach a save point or the dawn autosave: never the player's saves (CLAUDE.md).
const SAVE_DIR := "user://test_saves/m12_director_settings_guard"
const SCANNED_ROOTS: Array[String] = ["res://tests", "res://tools"]
const SCANNED_EXTENSIONS: Array[String] = ["gd", "tscn", "tres", "py", "cfg"]
## Never written as one literal here, so this file doesn't trip its own scan.
const REAL_FILE_NAME := "settings" + ".cfg"
const REAL_FILE := "user:" + "//" + REAL_FILE_NAME
const REAL_CONSTANT := "AudioSettings." + "DEFAULT_PATH"
const SELF := "res://tests/m12/director_settings_guard_test.gd"

var _saved_path: String = ""
var _saved_save_dir: String = ""
var _saved_fades: Array[float] = []
var _main: Node = null


func before_test() -> void:
	_saved_path = Audio.settings_path
	_saved_save_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0


func after_test() -> void:
	if is_instance_valid(_main):
		_main.free()
	_main = null
	SceneRouter.setup(null, null, null, null)
	SceneRouter.fade_out_seconds = _saved_fades[0]
	SceneRouter.fade_in_seconds = _saved_fades[1]
	SceneRouter.first_fade_in_seconds = _saved_fades[2]
	Audio.settings_path = _saved_path
	SaveManager.save_dir = _saved_save_dir
	GameState.reset()


func test_the_real_file_only_for_the_started_main_with_no_path_set() -> void:
	assert_str(AudioSettings.DEFAULT_PATH).is_equal(REAL_FILE)
	# [path already set, Main is the started scene] -> the path Main sets ("" = leave Audio alone).
	var table: Array[Array] = [
		["", true, REAL_FILE],
		["", false, ""],
		[TEST_PATH, true, ""],
		[TEST_PATH, false, ""],
	]
	for row: Array in table:
		var main_script: GDScript = load("res://core/main/main.gd")
		var got: String = main_script.call(&"audio_settings_path_for", row[0], row[1])
		assert_str(got).override_failure_message(str(row)).is_equal(row[2])


func test_main_instanced_by_a_test_leaves_an_empty_path_empty() -> void:
	Audio.settings_path = ""
	await _boot_main()
	assert_str(Audio.settings_path).is_empty()


func test_main_instanced_by_a_test_keeps_the_tests_own_path() -> void:
	Audio.settings_path = TEST_PATH
	await _boot_main()
	assert_str(Audio.settings_path).is_equal(TEST_PATH)


func test_main_and_the_director_never_save_settings() -> void:
	for path: String in ["res://core/main/main.gd", "res://systems/audio/audio_director.gd",
			"res://systems/audio/audio_actor_cues.gd", "res://systems/audio/music_rules.gd"]:
		var text := FileAccess.get_file_as_string(path)
		assert_bool(text.is_empty()).override_failure_message("could not read " + path).is_false()
		assert_bool(text.contains("save_settings")).override_failure_message(path + " saves settings").is_false()


func test_no_test_or_harness_makes_main_the_started_scene() -> void:
	var booting: PackedStringArray = []
	for path: String in _scanned_files():
		if path == SELF:
			continue
		var text := FileAccess.get_file_as_string(path)
		if path.get_extension() == "py":
			assert_bool(text.contains("core/main/main.tscn")) \
					.override_failure_message(path + " launches the main scene").is_false()
			if text.contains("\"--path\""):
				assert_bool(text.contains("\"--scene\"")) \
						.override_failure_message(path + " launches the game without --scene").is_true()
		elif text.contains("core/main/main.tscn"):
			booting.append(path)
			for started: String in ["current_scene", "change_scene_to"]:
				assert_bool(text.contains(started)) \
						.override_failure_message("%s boots main.tscn and uses %s" % [path, started]).is_false()
	# The scan really finds the harnesses (M4–M11 and this milestone's integration test).
	assert_int(booting.size()).override_failure_message(str(booting)).is_greater(30)
	assert_bool(booting.has("res://tests/m6/qa_restart/restart_harness.gd")).is_true()
	assert_bool(booting.has("res://tests/m12/director_main_integration_test.gd")).is_true()


func test_no_test_or_tool_names_the_real_file_and_test_paths_are_test_settings() -> void:
	var regex := RegEx.create_from_string("settings_path\\s*=\\s*\"([^\"]*)\"")
	for path: String in _scanned_files():
		if path == SELF:
			continue
		var text := FileAccess.get_file_as_string(path)
		for line: String in text.split("\n"):
			if line.strip_edges().begins_with("#"):
				continue  # prose may name it ("never user://..."); code may not
			assert_bool(line.contains(REAL_FILE) or line.contains(REAL_CONSTANT)) \
					.override_failure_message("%s names the real settings file: %s" % [path, line.strip_edges()]) \
					.is_false()
		for found: RegExMatch in regex.search_all(text):
			var value := found.get_string(1)
			assert_bool(value.is_empty() or value.begins_with("user://test_settings/")) \
					.override_failure_message("%s sets settings_path to %s" % [path, value]).is_true()


func _boot_main() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)


func _scanned_files() -> PackedStringArray:
	var files: PackedStringArray = []
	for root: String in SCANNED_ROOTS:
		_collect(root, files)
	assert_int(files.size()).is_greater(100)
	return files


func _collect(folder: String, into: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in SCANNED_EXTENSIONS:
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		if not sub.begins_with("."):
			_collect(folder.path_join(sub), into)
