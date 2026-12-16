extends Node
## Screenshots of the M9 screens at 640×360, in a real window (headless can't render), in the real Main with
## the real autoloads and demo content: the HUD's night row (opening night, dusk, night with the bar, first
## light with its notice), the dawn report (the opening night; a forced retreat with a failed autosave), the
## operations board (dusk, planned, night), the build prompt (can't afford, can afford) and the debug menu's
## Night page. Nothing is saved: NightCycle's autosave is replaced for the run and SaveManager points at
## `user://test_saves/m9_ui_capture/`, removed afterwards. Notoriety is set to 37 first, and every release
## screen's text is checked for that number.
##
##   & $env:GODOT_BIN --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m9/ui_capture.tscn -- --capture=<absolute dir>
##
## Each shot is saved at 1× and as a ×3 nearest-neighbour copy (`<name>_x3.png`). Prints `CAPTURE <path>` per
## shot, a `NOTORIETY_CHECK` line per release screen, then `CAPTURE_DONE`. Exit 0 done, 1 a shot or a check
## failed, 2 bad arguments.

const MAIN_SCENE := "res://core/main/main.tscn"
const SAVE_DIR := "user://test_saves/m9_ui_capture"
const ZOOM := 3
const TIMEOUT_FRAMES := 600
const NOTORIETY := 37

var _dir: String = ""
var _failed: bool = false
var _main: Node
var _saved_dir: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_dir = arg.trim_prefix("--capture=")
	if _dir.is_empty() or not _dir.is_absolute_path():
		printerr("ui_capture: --capture=<absolute dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	_saved_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	NightCycle.autosave_call = func(_location: StringName, _spawn: StringName) -> Error: return OK
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	GameState.reset()
	Headquarters.set_notoriety(NOTORIETY)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	await _settled()
	var board := _main.get_node_or_null(^"UI/OperationsBoard") as OperationsBoard
	var prompt := _main.get_node_or_null(^"UI/FacilityPrompt") as FacilityPrompt
	var report := _main.get_node_or_null(^"UI/DawnReport") as DawnReportScreen
	if board == null or prompt == null or report == null:
		_fail("an M9 screen is missing from main.tscn")
		_finish()
		return

	# The opening night: "Night", no bar. Then its dawn, at the HQ's dusk.
	await _shot("m9_hud_opening_night.png")
	NightCycle.run_dawn(false)
	await _shot("m9_dawn_report_opening_night.png")
	_check(report)
	report.close()
	SceneRouter.go_to(NightCycle.HQ_LOCATION, NightCycle.HQ_SPAWN)
	await _settled()
	await _shot("m9_hud_dusk.png")

	# The board at dusk, then with one of each kind planned.
	EventBus.operations_board_requested.emit()
	await _shot("m9_board_dusk.png")
	_check(board)
	board.choose()
	for id: StringName in board.get_note_ids():
		if not board.is_playable_note(id):
			board.select_note(id)
			board.choose()
			break
	await _shot("m9_board_planned.png")
	_check(board)
	board.close()

	# The build prompt: can't afford, then can.
	EventBus.facility_slot_used.emit(&"facility_map_room")
	await _shot("m9_build_prompt_cannot_afford.png")
	_check(prompt)
	prompt.close()
	Headquarters.set_money(55)
	EventBus.facility_slot_used.emit(&"facility_map_room")
	await _shot("m9_build_prompt_can_afford.png")
	_check(prompt)
	prompt.close()

	# The night: the bar full, part gone, first light with its notice; the board read-only.
	NightCycle.begin_night()
	await _shot("m9_hud_night_full.png")
	NightCycle.debug_set_seconds_left(250)
	await _shot("m9_hud_night_part.png")
	NightCycle.debug_set_seconds_left(NightCycle.FIRST_LIGHT_SECONDS)
	await _shot("m9_hud_first_light.png")
	EventBus.operations_board_requested.emit()
	await _shot("m9_board_night.png")
	_check(board)
	board.close()

	# A forced dawn with a failed autosave.
	NightCycle.autosave_call = func(_location: StringName, _spawn: StringName) -> Error: return ERR_FILE_CANT_WRITE
	NightCycle.run_dawn(true)
	await _shot("m9_dawn_report_forced_autosave_failed.png")
	_check(report)
	report.close()

	# The debug menu's Night page (numbers are fine there).
	var debug := _main.get_node_or_null(^"UI/DebugMenu") as DebugMenu
	if debug != null and debug.open():
		debug.show_page(DebugMenu.Page.NIGHT)
		await _shot("m9_debug_night.png")
		debug.close()
	else:
		_fail("the debug menu didn't open")
	_finish()


func _finish() -> void:
	NightCycle.autosave_call = Callable()
	SaveManager.save_dir = _saved_dir
	if _main != null:
		_main.queue_free()
	GameState.reset()
	_remove_dir(SAVE_DIR)
	print("CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


## A release screen must be open and must not show the notoriety number anywhere.
func _check(screen: HqScreen) -> void:
	var texts := screen.get_texts()
	var leaked: PackedStringArray = []
	for text: String in texts:
		if text.contains(str(NOTORIETY)) or (text.to_lower().contains("notoriety")
				and RegEx.create_from_string("[0-9]").search(text) != null):
			leaked.append(text)
	var ok: bool = screen.is_open() and leaked.is_empty()
	print("NOTORIETY_CHECK %s open=%s lines=%d leaked=%s ok=%s" % [screen.name, screen.is_open(), texts.size(),
			leaked, ok])
	print("  TEXT %s" % " | ".join(texts))
	if not ok:
		_failed = true


func _remove_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		dir.remove(file_name)
	DirAccess.remove_absolute(path)


func _settled() -> void:
	for i: int in TIMEOUT_FRAMES:
		await get_tree().process_frame
		if SceneRouter.current_location() != null and not SceneRouter.is_transitioning():
			break
	await _frames(4)


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _fail(why: String) -> void:
	printerr("ui_capture: " + why)
	_failed = true


func _shot(file_name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = _dir.path_join(file_name)
	var big: Image = image.duplicate()
	big.resize(image.get_width() * ZOOM, image.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	var ok: bool = image.save_png(path) == OK
	ok = big.save_png(path.get_basename() + "_x%d.png" % ZOOM) == OK and ok
	if not ok:
		_fail("could not save %s" % path)
		return
	print("CAPTURE %s %dx%d" % [path, image.get_width(), image.get_height()])
