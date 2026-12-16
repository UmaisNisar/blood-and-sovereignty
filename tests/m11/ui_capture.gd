extends Node
## Screenshots of the M11 screens at 640×360, in a real window (headless can't render), in the real Main with the
## real autoloads and politics content: the HQ with the map table, the politics screen at limited and at
## excellent intelligence (scrolled to the last family too), the dawn report with political lines, and the debug
## menu's Factions page. Every attribute is set away from zero first, and no release screen may show a digit
## (Q-51). Nothing is saved: NightCycle's autosave is replaced and SaveManager points at
## `user://test_saves/m11_ui_capture/`, removed afterwards; Factions and GameState are reset at the end.
##
##   & $env:GODOT_BIN --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m11/ui_capture.tscn -- --capture=<absolute dir>
##
## Each shot is saved at 1× and ×3 (nearest). Prints `CAPTURE <path>` per shot, `CHECK <what> ok=<bool>` per
## check, then `CAPTURE_DONE`. Exit 0 done, 1 a shot or a check failed, 2 bad arguments.

const MAIN_SCENE := "res://core/main/main.tscn"
const SAVE_DIR := "user://test_saves/m11_ui_capture"
const ZOOM := 3
const TIMEOUT_FRAMES := 600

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
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	await _settled()
	var screen := _main.get_node_or_null(^"UI/PoliticsScreen") as PoliticsScreen
	var report := _main.get_node_or_null(^"UI/DawnReport") as DawnReportScreen
	if screen == null or report == null:
		_fail("an M11 screen is missing from main.tscn")
		_finish()
		return
	report.close()
	SceneRouter.go_to(NightCycle.HQ_LOCATION, NightCycle.HQ_SPAWN)
	await _settled()
	var table := SceneRouter.current_location().find_children("*", "MapTable", true, false)
	_check(table.size() == 1, "the HQ has one map table")
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null and table.size() == 1:
		player.global_position = (table[0] as Node2D).global_position + Vector2(0, 6)
	await _shot("m11_hq_map_table.png")
	for i: int in Politics.FAMILIES.size():
		for attribute: StringName in Politics.ATTRIBUTES:
			Factions.debug_set_attribute(Politics.FAMILIES[i], attribute, [1, 2, 4, 5][i])
	Factions.debug_add_reputation(Politics.BUTCHER, 7)

	if table.size() == 1:
		(table[0] as MapTable).interact(null)  # M14: the map opens; its family reports are the politics screen
	EventBus.politics_requested.emit()
	await _shot("m11_politics_limited.png")
	_check_words(screen, "politics limited")
	screen.close()
	(_main.get_node(^"UI/MapScreen") as MapScreen).close()
	var effects: Array[PoliticalEffectData] = []
	for family: StringName in Politics.FAMILIES:
		var effect := PoliticalEffectData.new()
		effect.type = PoliticalEffectData.Type.SET_DOUBLE_AGENT
		effect.family = family
		effect.amount = 1
		effects.append(effect)
	Factions.apply_effects(effects, &"capture")
	EventBus.politics_requested.emit()
	await _shot("m11_politics_excellent.png")
	_check_words(screen, "politics excellent")
	for i: int in 3:
		screen.jump(1)
	await _shot("m11_politics_excellent_last.png")
	screen.close()

	var dawn := DawnReport.new()
	dawn.night = 2
	dawn.political_lines = PackedStringArray(["House Draven blames House Sable for the fire (greybox).",
			"In the Docks they say no one sees him come or go (greybox)."])
	dawn.roster_lines = PackedStringArray(["A roster line (greybox)."])
	report.show_report(dawn)
	await _shot("m11_dawn_political_lines.png")
	print("  TEXT %s" % " | ".join(report.get_lines()))
	report.close()

	var debug := _main.get_node_or_null(^"UI/DebugMenu") as DebugMenu
	if debug != null and debug.open():
		debug.show_page(DebugMenu.Page.FACTIONS)
		await _shot("m11_debug_factions.png")
		print("  TEXT %s" % " | ".join(debug.get_factions_section().get_lines()))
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
	Factions.reset()
	_remove_dir(SAVE_DIR)
	print("CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


## A release screen must be open and must not show a digit.
func _check_words(screen: HqScreen, what: String) -> void:
	var texts := screen.get_texts()
	var digits := RegEx.create_from_string("[0-9]")
	var leaked: PackedStringArray = []
	for text: String in texts:
		if digits.search(text) != null:
			leaked.append(text)
	print("  TEXT %s" % " | ".join(texts))
	_check(screen.is_open() and leaked.is_empty(), "%s: open, no digit %s" % [what, leaked])


func _check(ok: bool, what: String) -> void:
	print("CHECK %s ok=%s" % [what, ok])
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
