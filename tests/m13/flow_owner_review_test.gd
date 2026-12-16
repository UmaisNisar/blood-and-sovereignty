extends GdUnitTestSuite
## The owner-review build (M14 review; agent E): OwnerReviewGuard fails closed on the default or any
## Godot/app_userdata folder and on an empty or foreign one, passes on the review folder, and does nothing
## without the feature; the title calls it before anything reads saves or settings; project.godot carries the
## user-folder settings only under the `owner_review` feature suffix; the production preset has no such feature
## and the review preset exports to its own folder with the same exclusions. Nothing here opens a user folder:
## every path is a string.

const Guard := preload("res://core/main/owner_review_guard.gd")
const DEFAULT := "C:/Users/someone/AppData/Roaming/Godot/app_userdata/Blood & Sovereignty"
const REVIEW := "C:/Users/someone/AppData/Roaming/BloodAndSovereignty_OwnerReview"
const SANDBOX := "R:/repos/bas-review-sandbox/appdata/BloodAndSovereignty_OwnerReview"
const Flow := preload("res://tests/m13/flow_fixtures.gd")


## A SaveManager stand-in with a test folder, counting the slot reads.
class CountingSaves extends Node:
	var save_dir: String = "user://test_saves/m13_flow_review"
	var reads: int = 0

	func get_summary(slot: int) -> SaveSlotSummary:
		reads += 1
		var summary := SaveSlotSummary.new()
		summary.slot = slot
		return summary


func test_without_the_feature_it_does_nothing() -> void:
	for dir: String in [DEFAULT, REVIEW, ""]:
		assert_str(Guard.problem(false, dir, DEFAULT)).override_failure_message(dir).is_empty()
	# This test run has no such feature, so the running game's check passes.
	assert_bool(OS.has_feature(Guard.FEATURE)).is_false()
	assert_str(Guard.check_this_build()).is_empty()


func test_with_the_feature_it_passes_only_on_the_review_folder() -> void:
	assert_str(Guard.problem(true, REVIEW, DEFAULT)).is_empty()
	assert_str(Guard.problem(true, SANDBOX, DEFAULT)).is_empty()
	assert_str(Guard.problem(true, "c:\\users\\someone\\appdata\\roaming\\bloodandsovereignty_ownerreview\\",
			DEFAULT)).is_empty()


func test_with_the_feature_it_fails_closed_on_any_other_folder() -> void:
	for dir: String in [DEFAULT, DEFAULT + "/", DEFAULT.replace("/", "\\"), "",
			"C:/Users/someone/AppData/Roaming/Godot/app_userdata/BloodAndSovereignty_OwnerReview",
			"C:/Users/someone/AppData/Roaming/BloodAndSovereignty_OwnerReview_Old",
			"C:/Users/someone/AppData/Roaming/Elsewhere"]:
		assert_str(Guard.problem(true, dir, DEFAULT)).override_failure_message("passed: " + dir).is_not_empty()
	# The default folder itself, even if it were (oddly) named like the review folder.
	assert_str(Guard.problem(true, REVIEW, REVIEW)).is_not_empty()


func test_the_title_checks_before_it_reads_settings_or_saves() -> void:
	var text := FileAccess.get_file_as_string("res://ui/title/title_screen.gd")
	var ready := text.substr(text.find("func _ready() -> void:"))
	ready = ready.substr(0, ready.find("\n\n\n"))
	var guard_at := ready.find("_owner_review_allowed()")
	assert_int(guard_at).is_greater(0)
	for later: String in ["_use_real_audio_settings()", "refresh_saves()", "Audio."]:
		assert_int(ready.find(later)).override_failure_message(later).is_greater(guard_at)
	assert_bool(text.contains("OwnerReviewGuard.check_this_build()")).is_true()


## Review W2: a failing check stops the title for real: no menu, no slot read, no title music, quit(1), and no
## message box when headless (this run is).
func test_a_failing_check_stops_the_title_before_any_menu_save_or_setting() -> void:
	var flow := Flow.new()
	flow.begin()
	var saves := auto_free(CountingSaves.new()) as CountingSaves
	add_child(saves)
	Audio.stop_music(true)
	var alerts: Array[String] = []
	var quits: Array[int] = []
	var title := (load(Flow.TITLE_SCENE) as PackedScene).instantiate() as TitleScreen
	title.save_manager = saves
	title.new_game_data = Flow.data()
	title.review_check = func() -> String: return "wrong folder"
	title.review_alert = func(text: String) -> void: alerts.append(text)
	title.review_quit = func(code: int) -> void: quits.append(code)
	add_child(title)
	assert_array(quits).is_equal([1])
	assert_array(alerts).is_empty()
	assert_array(Array(title.get_item_texts())).is_empty()
	assert_int(saves.reads).is_equal(0)
	assert_str(String(Audio.current_music())).is_empty()
	assert_str(Audio.settings_path).is_equal(Flow.SETTINGS_PATH)
	title.free()
	# The same title with a passing check builds its menu and reads the (test) slots.
	title = (load(Flow.TITLE_SCENE) as PackedScene).instantiate() as TitleScreen
	title.save_manager = saves
	title.new_game_data = Flow.data()
	title.review_check = func() -> String: return ""
	title.review_quit = func(code: int) -> void: quits.append(code)
	add_child(title)
	assert_int(title.get_item_texts().size()).is_equal(3)
	assert_int(saves.reads).is_greater(0)
	assert_array(quits).is_equal([1])
	title.free()
	flow.end()


func test_stop_alerts_once_unless_headless_and_always_quits_with_one() -> void:
	Guard._alerted = false
	var alerts: Array[String] = []
	var quits: Array[int] = []
	var alert := func(text: String) -> void: alerts.append(text)
	var quit := func(code: int) -> void: quits.append(code)
	Guard.stop("a", true, alert, quit)
	assert_array(alerts).is_empty()
	Guard.stop("b", false, alert, quit)
	Guard.stop("c", false, alert, quit)
	assert_array(alerts).is_equal(["b"])
	assert_array(quits).is_equal([1, 1, 1])
	Guard._alerted = false


func test_the_first_autoload_enforces_the_guard() -> void:
	var text := FileAccess.get_file_as_string("res://core/autoload/event_bus.gd")
	assert_bool(text.contains("OwnerReviewGuard.enforce(get_tree())")).is_true()
	var autoloads := FileAccess.get_file_as_string("res://project.godot")
	autoloads = autoloads.substr(autoloads.find("[autoload]") + "[autoload]".length()).strip_edges()
	assert_bool(autoloads.begins_with("EventBus=")).override_failure_message(autoloads.left(40)).is_true()
	# Inert here (no feature): the running EventBus did not stop this test run.
	assert_str(Guard.enforce(get_tree())).is_empty()


func test_project_godot_overrides_the_user_folder_only_under_the_feature() -> void:
	var lines := FileAccess.get_file_as_string("res://project.godot").split("\n")
	var feature_lines: PackedStringArray = []
	for line: String in lines:
		var key := line.split("=")[0].strip_edges()
		assert_bool(key == "config/use_custom_user_dir" or key == "config/custom_user_dir_name") \
				.override_failure_message("unconditional user folder setting: " + line).is_false()
		if line.contains(Guard.FEATURE):
			feature_lines.append(line.strip_edges())
	assert_array(Array(feature_lines)).is_equal([
		"config/use_custom_user_dir.owner_review=true",
		"config/custom_user_dir_name.owner_review=\"%s\"" % Guard.DIR_NAME,
	])
	# Without the feature (here) no override applies, and the project uses Godot's default folder for itself.
	assert_bool(bool(ProjectSettings.get_setting_with_override("application/config/use_custom_user_dir"))).is_false()
	assert_bool(OS.get_user_data_dir().replace("\\", "/").to_lower().ends_with(Guard.DIR_NAME.to_lower())).is_false()


func test_the_production_preset_has_no_review_feature_and_the_review_preset_its_own_folder() -> void:
	var presets := ConfigFile.new()
	assert_int(presets.load("res://export_presets.cfg")).is_equal(OK)
	assert_str(str(presets.get_value("preset.0", "name"))).is_equal("Windows Desktop")
	assert_str(str(presets.get_value("preset.0", "custom_features"))).is_empty()
	assert_str(str(presets.get_value("preset.0", "export_path"))).is_equal("builds/windows/BloodAndSovereignty.exe")
	assert_str(str(presets.get_value("preset.1", "name"))).is_equal("Windows Owner Review")
	assert_str(str(presets.get_value("preset.1", "custom_features"))).is_equal(Guard.FEATURE)
	assert_str(str(presets.get_value("preset.1", "export_path"))) \
			.is_equal("builds/owner_review/BloodAndSovereignty_OwnerReview.exe")
	for key: String in ["export_filter", "exclude_filter", "include_filter", "script_export_mode"]:
		assert_str(str(presets.get_value("preset.1", key))).override_failure_message(key) \
				.is_equal(str(presets.get_value("preset.0", key)))
	for section: String in presets.get_sections():
		if section != "preset.1":
			assert_bool(str(presets.get_value(section, "custom_features", "")).contains(Guard.FEATURE)) \
					.override_failure_message(section).is_false()
	assert_bool(presets.has_section("preset.2")).is_false()
