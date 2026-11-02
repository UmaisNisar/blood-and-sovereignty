extends SceneTree
## Renders a text pixel map (see art_pixel_map.gd) to a PNG sprite or sprite sheet.
##
## godot --headless --path . -s res://tools/art/render_pixel_map.gd -- --in=<txt> --out=<png>
##   --in=<txt>          pixel map (res:// or absolute path). Required
##   --out=<png>         sheet to write; must not be the input file. Required
##   --palette=<gpl>     palette file (default res://art_source/palette/gravenholm.gpl)
## Exit codes: 0 rendered, 1 the map is invalid, 2 bad arguments or unreadable files.

const OPTIONS: PackedStringArray = ["in", "out", "palette"]


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	var parsed := ArtCli.parse_args(OS.get_cmdline_user_args(), OPTIONS)
	if not parsed["error"].is_empty():
		return _usage(parsed["error"])
	var o: Dictionary = parsed["options"]
	if not (o.get("in") is String) or not (o.get("out") is String):
		return _usage("--in=... and --out=... are required")
	if ArtCli.same_file(o["in"], o["out"]):
		return _usage("--out must not be the input file")
	var palette := ArtPalette.load_file(str(o.get("palette", ArtPalette.DEFAULT_PATH)))
	if not palette.error.is_empty():
		return _usage("palette: " + palette.error)
	if not FileAccess.file_exists(ArtCli.global_path(o["in"])):
		return _usage("cannot read --in '%s'" % o["in"])
	var map := ArtPixelMap.load_file(o["in"], palette)
	if not map["error"].is_empty():
		ArtCli.print_error("%s: %s" % [o["in"], map["error"]])
		return ArtCli.EXIT_INVALID
	var sheet := ArtPixelMap.render_sheet(map)
	var save_error := sheet.save_png(ArtCli.global_path(o["out"]))
	if save_error != OK:
		return _usage("cannot write --out '%s' (%s)" % [o["out"], error_string(save_error)])
	print("RENDERED %s -> %s (%d frame(s), %dx%d)" % [o["in"], o["out"], (map["frames"] as Array).size(),
			sheet.get_width(), sheet.get_height()])
	return ArtCli.EXIT_OK


func _usage(message: String) -> int:
	ArtCli.print_error(message)
	printerr("Usage: see the comment at the top of res://tools/art/render_pixel_map.gd")
	return ArtCli.EXIT_USAGE
