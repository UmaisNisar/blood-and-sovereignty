extends SceneTree
## Checks a sprite, sprite sheet or tile image against the Art Bible's technical rules (see art_check.gd).
##
## godot --headless --path . -s res://tools/art/check_asset.gd -- --in=<png> --size=32x32 --baseline=30
##   --in=<png>          image to check. Required
##   --size=WxH          expected sprite (frame) size; a sheet must be an exact grid of frames
##   --grid=N            width and height must be multiples of N (default 16, the tile size; 0 = skip)
##   --baseline=N        row (0-based, in each frame) where the feet stand. Never inferred: without it
##                       (or "baseline" in --meta) the rule is reported as not checked
##   --max-bob=N         frames rule: largest allowed spread of the top opaque row across the frames of
##                       one sheet row (default 2)
##   --max-shift=N       frames rule: largest allowed spread of the horizontal centre across the frames
##                       of one sheet row (default 3)
##   --no-pixel-scale    do not check for upscaled art (mixels)
##   --no-frame-colours  do not check that a sheet row's frames only use its first frame's colours
##   --atlas             the image is a tileset or prop atlas (independent cells): skip the frames rule
##   --meta=<json>       optional settings file: {"frame_size": [32, 32], "grid": 16, "baseline": 30,
##                       "max_bob": 2, "max_shift": 3, "pixel_scale": true, "frame_colours": true,
##                       "atlas": false}.
##                       Options given on the command line win over the file
##   --palette=<gpl>     palette file (default res://art_source/palette/gravenholm.gpl)
## Exit codes: 0 valid, 1 invalid (a rule failed), 2 bad arguments or unreadable files.

const OPTIONS: PackedStringArray = ["in", "size", "grid", "baseline", "max-bob", "max-shift", "no-pixel-scale",
		"no-frame-colours", "atlas", "meta", "palette"]
const META_KEYS: Array[String] = ["frame_size", "grid", "baseline", "max_bob", "max_shift", "pixel_scale",
		"frame_colours", "atlas"]
const DEFAULT_GRID := 16


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	var parsed := ArtCli.parse_args(OS.get_cmdline_user_args(), OPTIONS)
	if not parsed["error"].is_empty():
		return _usage(parsed["error"])
	var o: Dictionary = parsed["options"]
	if not o.has("in") or not (o["in"] is String):
		return _usage("--in=... is required")

	var config: Dictionary = {"frame_size": Vector2i.ZERO, "grid": DEFAULT_GRID, "baseline": -1}
	if o.has("meta"):
		var meta_error := _read_meta(str(o["meta"]), config)
		if not meta_error.is_empty():
			return _usage(meta_error)
	if o.has("size"):
		config["frame_size"] = ArtCli.parse_size(str(o["size"]))
		if config["frame_size"] == Vector2i.ZERO:
			return _usage("--size must look like 32x32, got '%s'" % o["size"])
	if config["frame_size"] == Vector2i.ZERO:
		return _usage("the expected frame size is required: --size=WxH or \"frame_size\" in --meta")
	if o.has("grid"):
		var grid: Variant = ArtCli.parse_int(str(o["grid"]), 0, 4096)
		if grid == null:
			return _usage("--grid must be an integer from 0 to 4096")
		config["grid"] = grid
	if o.has("baseline"):
		var baseline: Variant = ArtCli.parse_int(str(o["baseline"]), 0, 4096)
		if baseline == null:
			return _usage("--baseline must be a row number (0 or more)")
		config["baseline"] = baseline
	for option: String in ["max-bob", "max-shift"]:
		if o.has(option):
			var limit: Variant = ArtCli.parse_int(str(o[option]), 0, 4096)
			if limit == null:
				return _usage("--%s must be an integer from 0 to 4096" % option)
			config[option.replace("-", "_")] = limit
	for flag: String in ["no-pixel-scale", "no-frame-colours"]:
		if o.has(flag):
			if not (o[flag] is bool):
				return _usage("--%s takes no value" % flag)
			config[flag.trim_prefix("no-").replace("-", "_")] = false
	if o.has("atlas"):
		if not (o["atlas"] is bool):
			return _usage("--atlas takes no value")
		config["atlas"] = true

	var palette := ArtPalette.load_file(str(o.get("palette", ArtPalette.DEFAULT_PATH)))
	if not palette.error.is_empty():
		return _usage("palette: " + palette.error)
	var image := Image.new()
	var load_error := image.load(ArtCli.global_path(o["in"]))
	if load_error != OK:
		return _usage("cannot read --in '%s' (%s)" % [o["in"], error_string(load_error)])

	var results := ArtCheck.check(image, palette, config)
	print("CHECK %s" % o["in"])
	for r: Dictionary in results:
		print("  %-7s %-17s %s" % [str(r["status"]).to_upper(), r["rule"], r["detail"]])
	var valid := ArtCheck.is_valid(results)
	print("CHECK_RESULT %s" % ("valid" if valid else "invalid"))
	return ArtCli.EXIT_OK if valid else ArtCli.EXIT_INVALID


func _read_meta(path: String, config: Dictionary) -> String:
	var file := FileAccess.open(ArtCli.global_path(path), FileAccess.READ)
	if file == null:
		return "cannot read --meta '%s' (%s)" % [path, error_string(FileAccess.get_open_error())]
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not (data is Dictionary):
		return "--meta '%s' is not a JSON object" % path
	var meta: Dictionary = data
	for key: String in meta:
		if not META_KEYS.has(key):
			return "--meta: unknown key '%s' (allowed: %s)" % [key, ", ".join(META_KEYS)]
	if meta.has("frame_size"):
		var fs: Variant = meta["frame_size"]
		if not (fs is Array) or (fs as Array).size() != 2 or (fs as Array).any(func(v: Variant) -> bool: return not (v is float or v is int) or v <= 0):
			return "--meta: frame_size must be [width, height] with positive numbers"
		config["frame_size"] = Vector2i(int(fs[0]), int(fs[1]))
	for key: String in ["grid", "baseline", "max_bob", "max_shift"]:
		if meta.has(key):
			var v: Variant = meta[key]
			if not (v is float or v is int) or v < 0:
				return "--meta: %s must be a number (0 or more)" % key
			config[key] = int(v)
	for key: String in ["pixel_scale", "frame_colours", "atlas"]:
		if meta.has(key):
			if not (meta[key] is bool):
				return "--meta: %s must be true or false" % key
			config[key] = meta[key]
	return ""


func _usage(message: String) -> int:
	ArtCli.print_error(message)
	printerr("Usage: see the comment at the top of res://tools/art/check_asset.gd")
	return ArtCli.EXIT_USAGE
