extends Node
## Screenshots of the M6 menus at 640×360 (the viewport's own size), in a real window, with a fake
## SaveManager (no files are read or written). Drives the menus with input actions, as a player would.
##
##   & $env:GODOT_BIN --path . --scene res://tests/m6/ui_capture.tscn -- --capture=<absolute dir>
##
## Prints `CAPTURE <path>` per shot, then `CAPTURE_DONE`. Exit 0 done, 1 a shot failed, 2 bad arguments.

const FakeSaves := preload("res://tests/m6/fixtures/ui_fake_save_manager.gd")
const PAUSE_SCENE := "res://ui/menus/pause_menu.tscn"
const SAVE_SCENE := "res://ui/menus/save_menu.tscn"
const BACKGROUND := "res://world/locations/demo/study.tscn"
## 2026-11-02 21:04 and 2026-10-30 18:40 UTC; shown in this machine's local time.
const TIME_A := 1_793_653_440
const TIME_B := 1_793_472_000

var _dir: String = ""
var _failed: bool = false
var _saves: FakeSaves


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_dir = arg.trim_prefix("--capture=")
	if _dir.is_empty():
		printerr("ui_capture: --capture=<absolute dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	_add_background()
	_saves = FakeSaves.new()
	add_child(_saves)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var pause := (load(PAUSE_SCENE) as PackedScene).instantiate() as PauseMenu
	pause.save_manager = _saves
	pause.quit_handler = func() -> void: pass
	layer.add_child(pause)
	var save := (load(SAVE_SCENE) as PackedScene).instantiate() as SaveMenu
	save.save_manager = _saves
	layer.add_child(save)
	var registry := LocationRegistry.new()
	registry.names = {&"loc_demo_study": "Study", &"loc_demo_street": "Street", &"loc_demo_yard": "Yard",
			&"loc_long": "The Chapel of the Drowned Saints beneath the Old Bridge"}
	pause.get_load_menu().registry = registry
	save.registry = registry

	_set_summaries([
		FakeSaves.make(0, SaveSlotSummary.Status.READY, &"loc_demo_study", TIME_A, 3725),
		FakeSaves.make(1, SaveSlotSummary.Status.BACKUP, &"loc_demo_street", TIME_B, 1510),
		FakeSaves.make(2, SaveSlotSummary.Status.EMPTY),
		FakeSaves.make(3, SaveSlotSummary.Status.DAMAGED),
	])
	await _frames(3)
	pause.open()
	await _shot("m6_pause_menu.png")
	await _act(&"move_down")
	await _act(&"interact")
	await _act(&"move_down")
	await _shot("m6_load_menu_statuses.png")

	_set_summaries([
		FakeSaves.make(0, SaveSlotSummary.Status.READY, &"loc_long", TIME_A, 36000 + 59 * 60),
		FakeSaves.make(1, SaveSlotSummary.Status.TOO_NEW),
		FakeSaves.make(2, SaveSlotSummary.Status.READY, &"loc_demo_yard", TIME_B, 59),
		FakeSaves.make(3, SaveSlotSummary.Status.EMPTY),
	])
	_saves.load_result = ERR_FILE_CORRUPT
	await _act(&"cancel")
	await _act(&"interact")
	await _act(&"interact")  # the autosave: the fake refuses it
	await _shot("m6_load_menu_error.png")
	await _act(&"cancel")
	await _act(&"move_down")
	await _act(&"interact")
	await _shot("m6_pause_quit_confirm.png")
	await _act(&"cancel")
	await _act(&"cancel")

	_set_summaries([FakeSaves.make(1, SaveSlotSummary.Status.READY, &"loc_demo_study", TIME_B, 1510)])
	await _frames(2)
	EventBus.save_point_used.emit(&"loc_demo_study", &"rest", OK)
	await _shot("m6_save_menu.png")
	await _act(&"interact")
	await _shot("m6_save_menu_overwrite_confirm.png")
	await _act(&"move_up")
	await _act(&"interact")
	await _shot("m6_save_menu_saved.png")
	await _act(&"cancel")
	await _frames(2)
	EventBus.save_point_used.emit(&"loc_demo_study", &"rest", ERR_FILE_CANT_WRITE)
	await _shot("m6_save_menu_autosave_failed.png")
	print("CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


func _set_summaries(list: Array[SaveSlotSummary]) -> void:
	_saves.summaries.clear()
	for summary: SaveSlotSummary in list:
		_saves.summaries[summary.slot] = summary


func _add_background() -> void:
	var scene := load(BACKGROUND) as PackedScene
	if scene == null:
		var fill := ColorRect.new()
		fill.color = Color("#1E2A44")
		fill.size = Vector2(640, 360)
		add_child(fill)
		return
	var world := scene.instantiate()
	add_child(world)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	camera.make_current()


## One tap of `action` in a later frame, then a frame for it to show.
func _act(action: StringName) -> void:
	await _frames(1)
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_tree().root.push_input(event)
	var release := InputEventAction.new()
	release.action = action
	get_tree().root.push_input(release)
	await _frames(1)


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _shot(file_name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = _dir.path_join(file_name)
	var error: Error = image.save_png(path)
	if error != OK:
		printerr("ui_capture: could not save %s (%s)" % [path, error_string(error)])
		_failed = true
		return
	print("CAPTURE %s %dx%d" % [path, image.get_width(), image.get_height()])
