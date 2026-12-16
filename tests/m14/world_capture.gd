extends Node2D
## M14 world (agent W): renders whole slice locations with the real renderer and lighting, for before/after
## composition reviews. Not a test suite. Touches no user data: it never instances Main, sets the save folder and
## the audio settings to test paths before anything else, and only writes PNGs under `--out`.
## Run it only hidden and silent, through tools/qa/hidden_run.py (never a visible window):
##   python tools/qa/hidden_run.py --timeout 240 -- --path . --scene res://tests/m14/world_capture.tscn --
##       --out=<absolute dir> [--prefix=after] [--only=hq,docks]
## For each shot below it instances the location, sets the shot's flags, sweeps a 640 x 360 camera over the
## bounds and stitches the views into `<out>/<prefix>_<shot>.png` (1x, the bounds' size). Prints
## WORLD_CAPTURE <file> per image and WORLD_CAPTURE_DONE, then quits (exit 0; 1 on a failure).

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const VIEW := Vector2i(640, 360)
## name -> [location id, flags set before entering, Senses on].
const SHOTS: Dictionary[String, Array] = {
	"hq": [&"loc_demo_hq", [&"flag_slice_active", &"flag_slice_work_pending"], false],
	"hq_demo": [&"loc_demo_hq", [], false],
	"docks": [&"loc_slice_docks", [&"flag_slice_active"], false],
	"docks_hatch": [&"loc_slice_docks", [&"flag_slice_active", &"flag_slice_found_hatch", &"flag_slice_captives_freed"],
			false],
	"warehouse": [&"loc_slice_warehouse", [&"flag_slice_active"], false],
}

var _out: String = ""
var _prefix: String = "capture"
var _only: PackedStringArray = []


func _init() -> void:
	# Data safety first (CLAUDE.md "The owner's personal saves"): nothing here saves, but make sure.
	SaveManager.save_dir = "user://test_saves/m14_world_capture"
	Audio.settings_path = "user://test_settings/m14_world_capture.cfg"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--prefix="):
			_prefix = arg.trim_prefix("--prefix=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",", false)
	if _out.is_empty():
		printerr("WORLD_CAPTURE: --out=<absolute dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var registry := load(REGISTRY_PATH) as LocationRegistry
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	camera.make_current()
	var failed: bool = false
	for shot: String in SHOTS:
		if not _only.is_empty() and not shot in _only:
			continue
		var entry: Array = SHOTS[shot]
		GameState.reset()
		for flag: StringName in entry[1]:
			GameState.set_flag(flag)
		var location := (load(registry.scene_path(entry[0] as StringName)) as PackedScene).instantiate() as Location
		add_child(location)
		move_child(location, 0)
		for _i: int in 6:
			await get_tree().process_frame
		var bounds: Rect2i = location.bounds
		var image := Image.create_empty(bounds.size.x, bounds.size.y, false, Image.FORMAT_RGBA8)
		var y: int = bounds.position.y
		while y < bounds.end.y:
			var x: int = bounds.position.x
			while x < bounds.end.x:
				var at := Vector2i(mini(x, bounds.end.x - VIEW.x), mini(y, bounds.end.y - VIEW.y))
				camera.position = Vector2(at)
				for _i: int in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var view := get_viewport().get_texture().get_image()
				view.convert(Image.FORMAT_RGBA8)
				image.blit_rect(view, Rect2i(Vector2i.ZERO, view.get_size()), at - bounds.position)
				x += VIEW.x
			y += VIEW.y
		var path: String = _out.path_join("%s_%s.png" % [_prefix, shot])
		if image.save_png(path) != OK:
			printerr("WORLD_CAPTURE: could not save ", path)
			failed = true
		else:
			print("WORLD_CAPTURE ", path)
		remove_child(location)
		location.free()
	GameState.reset()
	print("WORLD_CAPTURE_DONE")
	get_tree().quit(1 if failed else 0)
