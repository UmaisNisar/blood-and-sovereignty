extends Node
## QA M6 screenshots (QA harness, not game code). Boots the real main scene with SaveManager.save_dir set
## to user://test_saves/qa_capture (deleted before and after), plays it with injected keys
## (tests/m6/qa_driver.gd) and saves the 640×360 view at each beat: the save point's prompt, the save menu,
## "Saved.", the overwrite question, the pause menu, the load menu with real saves, the load menu with the
## hand-placed corruption files (and its "can't be loaded" message), the debug menu, and the save menu
## after a failed autosave.
##
## Run with a window (headless can't render):
##   & $env:GODOT_BIN --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m6/qa_capture.tscn [-- --out=<abs dir>]
## --out defaults to reports/m6/qa/screens in the project. Each shot is saved at 1× and as a ×3
## nearest-neighbour copy (`<name>_x3.png`). Prints `QA_CAPTURE <name> …` per shot, then QA_CAPTURE_DONE.
## Exit 0 every shot saved, 1 a step or a save failed.

const Driver := preload("res://tests/m6/qa_driver.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const SAVE_DIR := "user://test_saves/qa_capture"
const ZOOM: int = 3

var _out: String = ProjectSettings.globalize_path("res://reports/m6/qa/screens")
var _main: Node = null
var _d: Driver = null
var _failed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		if parts[0] == "out" and parts.size() > 1:
			_out = parts[1]
	DirAccess.make_dir_recursive_absolute(_out)
	Driver.delete_dir(SAVE_DIR)
	SaveManager.save_dir = SAVE_DIR
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_d = Driver.new(_main)
	await _run()
	if not _d.error.is_empty():
		_failed = true
		printerr("QA_CAPTURE step failed: ", _d.error)
	_d.dispose()
	get_tree().paused = false
	Driver.delete_dir(SAVE_DIR)
	print("QA_CAPTURE_%s %s" % ["FAILED" if _failed else "DONE", _out])
	get_tree().quit(1 if _failed else 0)


func _run() -> void:
	if not await _d.wait_settled() or not await _d.street_to_study() or not await _d.walk_to_save_point():
		return
	await _shot("01_study_save_point_rest_prompt")
	await _d.press(KEY_E)
	if not await _d.wait_until(_d.save_menu().is_open, "the save menu"):
		return
	await _shot("02_save_menu_over_the_study")
	await _d.press(KEY_E)
	await _shot("03_save_menu_saved")
	if not await _d.select_row(_d.save_menu(), 1) or not await _d.save_to_slot(2):
		return
	await _d.select_row(_d.save_menu(), 0)
	await _d.press(KEY_E)
	await _shot("04_save_menu_overwrite_confirm")
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_ESCAPE)

	await _d.press(KEY_ESCAPE)
	await _shot("05_pause_menu")
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	await _shot("06_load_menu_real_saves")
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_ESCAPE)

	Driver.delete_dir(SAVE_DIR)
	if not Driver.place_corruption_files(SAVE_DIR):
		_d.fail("could not place the corruption files")
		return
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	await _shot("07_load_menu_corruption_rows")
	await _d.select_row(_d.load_menu(), 1)
	await _d.press(KEY_E)
	await _shot("07b_load_menu_damaged_row_refused")
	await _d.select_row(_d.load_menu(), 3)
	await _shot("07c_load_menu_backup_row_selected")
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_ESCAPE)

	await _d.press(KEY_F1)
	if _d.debug_menu() == null or not _d.debug_menu().is_open():
		_d.fail("F1 did not open the debug menu")
		return
	await _shot("08_debug_menu")
	await _d.press(KEY_ENTER)
	(_d.debug_menu().get_node(^"ItemId") as LineEdit).grab_focus()
	await _d.type_text("item_qa_lantern")
	await _d.press(KEY_ENTER)
	await _shot("09_debug_menu_flag_set_item_added")
	await _d.press(KEY_ESCAPE)

	# A failed autosave (a folder in the place of autosave.json.tmp): what the save menu says about it.
	Driver.delete_dir(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR.path_join("autosave.json.tmp"))
	if not await _d.use_save_point():
		return
	await _shot("10_save_menu_after_a_failed_autosave")
	await _d.press(KEY_ESCAPE)


func _shot(shot_name: String) -> void:
	await _d.frames(3)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var ok: bool = image.save_png(_out.path_join(shot_name + ".png")) == OK
	var big: Image = image.duplicate() as Image
	big.resize(image.get_width() * ZOOM, image.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	ok = big.save_png(_out.path_join("%s_x%d.png" % [shot_name, ZOOM])) == OK and ok
	print("QA_CAPTURE %s %dx%d %s" % [shot_name, image.get_width(), image.get_height(), "saved" if ok else "FAILED"])
	if not ok:
		_failed = true
