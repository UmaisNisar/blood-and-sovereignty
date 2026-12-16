extends GdUnitTestSuite
## Guard (M13 plan H1; agent E), the title screen's sibling of tests/m12/director_settings_guard_test.gd. Since M13
## the title is the project's main scene, and as the started scene it points Audio at the player's real settings
## file and reads it. No test or tool may make it the started scene, and none can start the game through it:
## 1. a title a test instances leaves Audio.settings_path as it was (empty stays empty, a test path stays);
## 2. without a scene_switcher, a title that is not the current scene refuses to start a game: no Main is made the
##    current scene or left in the tree;
## 3. statically: no file under tests/ or tools/ that names the title scene uses the started-scene calls; the title,
##    GameStart and the end card never save settings; the project's main scene is the title;
## 4. (review) no runner under tests/ or tools/ (.py, .ps1, .cmd, .bat, .sh) launches `--path` without `--scene` or
##    names the title scene; the exceptions are the two export scripts, and only on their `--export-release` lines;
## 5. (review) no script outside ui/title/ changes scene to the title, by path or through a constant;
## 6. (review) a title that is not the started scene reads no save slot and starts nothing unless the SaveManager's
##    folder is under user://test_saves/ (enforced by the title itself, TitleScreen.may_use_saves).
## The M12 guard still covers main.tscn and every Python runner. The real settings file is never opened here.

const Flow := preload("res://tests/m13/flow_fixtures.gd")
const SCANNED_ROOTS: Array[String] = ["res://tests", "res://tools"]
const SCANNED_EXTENSIONS: Array[String] = ["gd", "tscn", "tres", "py", "cfg", "ps1", "cmd", "bat", "sh"]
const RUNNER_EXTENSIONS: Array[String] = ["py", "ps1", "cmd", "bat", "sh"]
const SELF := "res://tests/m13/flow_title_settings_guard_test.gd"
## Never written as one literal here, so this file's own text stays out of its scan's meaning.
const TITLE_NAME := "ui/title/" + "title_screen"
const STARTED_CALLS: Array[String] = ["current_" + "scene", "change_" + "scene_to"]
## The only runners allowed `--path` without `--scene`: they export the game, they never run it from the project.
const EXPORT_SCRIPT := "res://tools/build/export_windows.ps1"
const REVIEW_EXPORT_SCRIPT := "res://tools/build/export_owner_review.ps1"
const EXPORT_SCRIPTS: Array[String] = [EXPORT_SCRIPT, REVIEW_EXPORT_SCRIPT]
## The production build (review W): no runner launches it; it shares the player's user folder. Only its export script
## names it, as its output, and that script never starts a process.
const PRODUCTION_NAMES: Array[String] = ["builds/windows", "builds\\windows", "BloodAndSovereignty.exe"]
const LAUNCH_WORDS: Array[String] = ["Start-Process", "Invoke-Item", "subprocess", "start \"\"", "& $outPath"]
const PATH_FLAG := "--" + "path"
const SCENE_FLAG := "--" + "scene"
const EXPORT_FLAG := "--" + "export-release"
## A scene change whose argument mentions the title (its path, TITLE_SCENE_PATH, any title constant).
const TITLE_CHANGE := "change_" + "scene_to_(file|packed|node)\\s*\\(([^)]*(?i:title)[^)]*)\\)"


## A SaveManager stand-in: a save folder that is not a test folder (and is never read), and a READY summary for
## every slot, with the reads counted.
class FakeSaves extends Node:
	var save_dir: String = "user://m13_flow_not_a_test_folder"
	var reads: int = 0

	func get_summary(slot: int) -> SaveSlotSummary:
		reads += 1
		var summary := SaveSlotSummary.new()
		summary.slot = slot
		summary.status = SaveSlotSummary.Status.READY
		summary.saved_at_unix = 100 + slot
		return summary


var _flow := Flow.new()
var _title: TitleScreen = null


func before_test() -> void:
	_flow.begin()


func after_test() -> void:
	if is_instance_valid(_title):
		_title.free()
	_title = null
	_flow.end()


func test_a_title_instanced_by_a_test_leaves_an_empty_path_empty() -> void:
	Audio.settings_path = ""
	_add_title()
	assert_str(Audio.settings_path).is_empty()


func test_a_title_instanced_by_a_test_keeps_the_tests_own_path() -> void:
	_add_title()
	assert_str(Audio.settings_path).is_equal(Flow.SETTINGS_PATH)


func test_without_a_switcher_a_title_that_is_not_the_started_scene_starts_nothing() -> void:
	_add_title()
	var before: Node = get_tree().current_scene
	_title.start_new_game()
	assert_bool(_title.is_starting()).is_false()
	assert_object(get_tree().current_scene).is_same(before)
	assert_int(get_tree().root.find_children("Main", "", false, false).size()).is_equal(0)


func test_a_title_outside_the_test_folder_reads_no_slot_and_starts_nothing() -> void:
	var fake := auto_free(FakeSaves.new()) as FakeSaves
	add_child(fake)
	var switched: Array[Node] = []
	_title = (load(Flow.TITLE_SCENE) as PackedScene).instantiate() as TitleScreen
	_title.new_game_data = Flow.data()
	_title.save_manager = fake
	_title.quit_handler = func() -> void: pass
	_title.scene_switcher = func(main: Node) -> void: switched.append(main)
	add_child(_title)
	assert_bool(_title.may_use_saves()).is_false()
	assert_int(fake.reads).is_equal(0)
	assert_bool(_title.can_continue()).is_false()
	GameState.set_flag(&"flag_m13_flow_kept")
	_title.start_new_game()
	_title.continue_game()
	assert_array(switched).is_empty()
	assert_bool(GameState.has_flag(&"flag_m13_flow_kept")).override_failure_message("New Game reset the state") \
			.is_true()
	# The same title with a test folder may use them.
	fake.save_dir = Flow.SAVE_DIR
	assert_bool(_title.may_use_saves()).is_true()
	_title.refresh_saves()
	assert_int(fake.reads).is_greater(0)
	assert_int(_title.get_continue_slot()).is_equal(3)


func test_no_test_or_tool_makes_the_title_the_started_scene() -> void:
	var naming: PackedStringArray = []
	for path: String in _scanned_files(SCANNED_EXTENSIONS, 100):
		if path == SELF:
			continue
		var text := FileAccess.get_file_as_string(path)
		if not text.contains(TITLE_NAME):
			continue
		naming.append(path)
		for call: String in STARTED_CALLS:
			assert_bool(text.contains(call)) \
					.override_failure_message("%s names the title scene and uses %s" % [path, call]).is_false()
	# The scan really finds the flow tests that instance the title.
	assert_bool(naming.has("res://tests/m13/flow_fixtures.gd")).override_failure_message(str(naming)).is_true()


func test_no_runner_launches_the_game_without_a_scene_or_names_the_title() -> void:
	var runners: PackedStringArray = []
	for path: String in _scanned_files(RUNNER_EXTENSIONS, 5):
		runners.append(path)
		var text := FileAccess.get_file_as_string(path)
		assert_bool(text.contains(TITLE_NAME)).override_failure_message(path + " names the title scene").is_false()
		var problems := runner_problems(path, text)
		problems.append_array(production_launches(path, text))
		assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()
	assert_bool(runners.has(EXPORT_SCRIPT)).override_failure_message(str(runners)).is_true()
	assert_bool(runners.has(REVIEW_EXPORT_SCRIPT)).override_failure_message(str(runners)).is_true()
	assert_bool(runners.has("res://tests/m6/qa_restart/run_restart_test.py")).is_true()
	assert_bool(runners.has("res://tests/m4_playthrough/window_capture.ps1")).is_true()
	# The rule itself: a bare launch fails; one with a scene passes; the export script passes only on export lines.
	var bare := "& $Godot " + PATH_FLAG + " ."
	assert_array(Array(runner_problems("res://tools/x.ps1", bare))).is_not_empty()
	assert_array(Array(runner_problems("res://tools/x.ps1", bare + " " + SCENE_FLAG + " res://a.tscn"))).is_empty()
	assert_array(Array(runner_problems(EXPORT_SCRIPT, bare + " " + EXPORT_FLAG + " x"))).is_empty()
	assert_array(Array(runner_problems(EXPORT_SCRIPT, bare + " " + EXPORT_FLAG + " x\n" + bare))).is_not_empty()
	assert_array(Array(runner_problems("res://tools/y.ps1", bare + " " + EXPORT_FLAG + " x"))).is_not_empty()
	assert_array(Array(production_launches("res://tools/z.ps1", "Start-Process builds\\windows\\x.exe"))).is_not_empty()
	assert_array(Array(production_launches("res://tools/z.py", "run(['BloodAndSovereignty.exe'])"))).is_not_empty()
	assert_array(Array(production_launches(REVIEW_EXPORT_SCRIPT,
			"Start-Process builds/owner_review/BloodAndSovereignty_OwnerReview.exe"))).is_empty()
	assert_array(Array(production_launches(EXPORT_SCRIPT, "Start-Process $outPath"))).is_not_empty()


func test_no_script_outside_the_title_changes_scene_to_the_title() -> void:
	var scanned := 0
	for path: String in _project_scripts("res://"):
		if path == SELF or path.begins_with("res://ui/title/"):
			continue
		scanned += 1
		var text := FileAccess.get_file_as_string(path)
		assert_str(title_change(text)).override_failure_message(path + " changes scene to the title").is_empty()
	assert_int(scanned).is_greater(300)
	# The rule itself.
	assert_str(title_change("get_tree().change_scene_to_file(SliceEndCard.TITLE_SCENE_PATH)")).is_not_empty()
	assert_str(title_change("tree.change_scene_to_file(TITLE_SCENE_PATH)")).is_not_empty()
	assert_str(title_change("change_scene_to_packed(load(\"res://" + TITLE_NAME + ".tscn\"))")).is_not_empty()
	assert_str(title_change("get_tree().change_scene_to_node(main)")).is_empty()


func test_the_title_flow_never_saves_settings_and_the_title_is_the_main_scene() -> void:
	for path: String in ["res://ui/title/title_screen.gd", "res://ui/title/game_start.gd",
			"res://ui/title/slice_end_card.gd"]:
		var text := FileAccess.get_file_as_string(path)
		assert_bool(text.is_empty()).override_failure_message("could not read " + path).is_false()
		assert_bool(text.contains("save_settings")).override_failure_message(path + " saves settings").is_false()
	assert_str(str(ProjectSettings.get_setting("application/run/main_scene"))) \
			.is_equal("res://" + TITLE_NAME + ".tscn")


## One runner file's problems: a line that launches `--path` while the file has no `--scene`. The export scripts are
## the exception only on lines that also say `--export-release`, and only while they have no `--scene` at all.
static func runner_problems(path: String, text: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	var has_scene := text.contains(SCENE_FLAG)
	for line: String in text.split("\n"):
		if not line.contains(PATH_FLAG):
			continue
		if path in EXPORT_SCRIPTS:
			if not line.contains(EXPORT_FLAG) or has_scene:
				problems.append("%s: only export lines may use %s here: %s" % [path, PATH_FLAG, line.strip_edges()])
		elif not has_scene:
			problems.append("%s launches the game without %s: %s" % [path, SCENE_FLAG, line.strip_edges()])
	return problems


## A runner that names the production build (any but its export script), or an export script that starts a process.
static func production_launches(path: String, text: String) -> PackedStringArray:
	var problems: PackedStringArray = []
	if path == EXPORT_SCRIPT:
		for word: String in LAUNCH_WORDS:
			if text.contains(word):
				problems.append("%s starts a process (%s)" % [path, word])
		return problems
	for name: String in PRODUCTION_NAMES:
		if text.contains(name):
			problems.append("%s names the production build (%s)" % [path, name])
	return problems


## The first scene change to the title in `text`, or "".
static func title_change(text: String) -> String:
	var found := RegEx.create_from_string(TITLE_CHANGE).search(text)
	return found.get_string() if found != null else ""


func _add_title() -> void:
	_title = (load(Flow.TITLE_SCENE) as PackedScene).instantiate() as TitleScreen
	_title.new_game_data = Flow.data()
	_title.quit_handler = func() -> void: pass
	add_child(_title)


func _scanned_files(extensions: Array[String], at_least: int) -> PackedStringArray:
	var files: PackedStringArray = []
	for root: String in SCANNED_ROOTS:
		_collect(root, files, extensions)
	assert_int(files.size()).is_greater(at_least)
	return files


func _collect(folder: String, into: PackedStringArray, extensions: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in extensions:
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		if not sub.begins_with("."):
			_collect(folder.path_join(sub), into, extensions)


## Every .gd in the project outside addons/ and hidden folders.
func _project_scripts(folder: String) -> PackedStringArray:
	var files: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "gd":
			files.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		if not sub.begins_with(".") and not (folder == "res://" and sub == "addons"):
			files.append_array(_project_scripts(folder.path_join(sub)))
	return files
