extends SceneTree
## Converts a reference image into a palette-locked pixel-art candidate (Art Bible §11.1, step "convert").
## The input file is only read, never written. Cleanup by hand comes afterwards; the output is a starting
## point, not a finished asset.
##
## godot --headless --path . -s res://tools/art/convert_reference.gd -- --in=<png> --out=<png> --size=32x32
##   --in=<png>                     source image (res:// or absolute path). Required
##   --out=<png>                    converted image; must not be the input file. Required
##   --size=WxH                     output canvas in pixels. Required
##   --resize=area|nearest          resize mode (default area)
##   --fit=contain|stretch          contain keeps the aspect ratio (default contain)
##   --anchor=bottom|center         where a contained image sits (default bottom: feet on the last row)
##   --region=X,Y,W,H               use only this part of the source (for one view on a reference sheet)
##   --background=#RRGGBB           make this colour transparent. Never guessed: without it, nothing is removed
##   --background-tolerance=N       0-255 per channel (default 0); needs --background
##   --trim                         crop to the opaque pixels before resizing
##   --alpha-threshold=N            1-255 (default 128): at or above becomes opaque, below transparent
##   --outline=#RRGGBB              add a 1 px outline in this colour, which must be in the palette
##   --sheet=<png>                  also write a comparison sheet: area and nearest results at 1x, 2x, 4x
##   --palette=<gpl>                palette file (default res://art_source/palette/gravenholm.gpl)
## Exit codes: 0 converted, 1 conversion failed, 2 bad arguments or unreadable files.

const OPTIONS: PackedStringArray = ["in", "out", "size", "resize", "fit", "anchor", "region", "background",
	"background-tolerance", "trim", "alpha-threshold", "outline", "sheet", "palette"]


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	var parsed := ArtCli.parse_args(OS.get_cmdline_user_args(), OPTIONS)
	if not parsed["error"].is_empty():
		return _usage(parsed["error"])
	var o: Dictionary = parsed["options"]
	for required: String in ["in", "out", "size"]:
		if not o.has(required) or not (o[required] is String):
			return _usage("--%s=... is required" % required)
	if ArtCli.same_file(o["in"], o["out"]) or (o.has("sheet") and ArtCli.same_file(o["in"], str(o["sheet"]))):
		return _usage("the output must not overwrite the input file")

	var settings: Dictionary = {}
	settings["size"] = ArtCli.parse_size(o["size"])
	if settings["size"] == Vector2i.ZERO:
		return _usage("--size must look like 32x32, got '%s'" % o["size"])
	settings["resize"] = str(o.get("resize", "area"))
	settings["fit"] = str(o.get("fit", "contain"))
	settings["anchor"] = str(o.get("anchor", "bottom"))
	if not ArtConvert.RESIZE_MODES.has(settings["resize"]):
		return _usage("--resize must be one of %s" % ", ".join(ArtConvert.RESIZE_MODES))
	if not ArtConvert.FIT_MODES.has(settings["fit"]):
		return _usage("--fit must be one of %s" % ", ".join(ArtConvert.FIT_MODES))
	if not ArtConvert.ANCHORS.has(settings["anchor"]):
		return _usage("--anchor must be one of %s" % ", ".join(ArtConvert.ANCHORS))
	settings["region"] = Rect2i()
	if o.has("region"):
		var nums := str(o["region"]).split(",")
		if nums.size() != 4 or not Array(nums).all(func(n: String) -> bool: return n.is_valid_int()):
			return _usage("--region must look like X,Y,W,H, got '%s'" % o["region"])
		settings["region"] = Rect2i(nums[0].to_int(), nums[1].to_int(), nums[2].to_int(), nums[3].to_int())
		if settings["region"].size.x <= 0 or settings["region"].size.y <= 0:
			return _usage("--region width and height must be positive")
	settings["background"] = null
	if o.has("background"):
		settings["background"] = ArtCli.parse_color(str(o["background"]))
		if settings["background"] == null:
			return _usage("--background must be a colour like #E8E4DC, got '%s'" % o["background"])
	if o.has("background-tolerance") and not o.has("background"):
		return _usage("--background-tolerance needs --background")
	settings["background_tolerance"] = ArtCli.parse_int(str(o.get("background-tolerance", "0")), 0, 255)
	if settings["background_tolerance"] == null:
		return _usage("--background-tolerance must be an integer from 0 to 255")
	settings["alpha_threshold"] = ArtCli.parse_int(str(o.get("alpha-threshold", "128")), 1, 255)
	if settings["alpha_threshold"] == null:
		return _usage("--alpha-threshold must be an integer from 1 to 255")
	settings["trim"] = o.has("trim")

	var palette := ArtPalette.load_file(str(o.get("palette", ArtPalette.DEFAULT_PATH)))
	if not palette.error.is_empty():
		return _usage("palette: " + palette.error)
	settings["outline"] = null
	if o.has("outline"):
		var outline: Variant = ArtCli.parse_color(str(o["outline"]))
		if outline == null:
			return _usage("--outline must be a colour like #0B0E1A, got '%s'" % o["outline"])
		if not palette.has_color(outline):
			return _usage("--outline #%s is not in the palette" % (outline as Color).to_html(false))
		settings["outline"] = outline

	var source := Image.new()
	var load_error := source.load(ArtCli.global_path(o["in"]))
	if load_error != OK:
		return _usage("cannot read --in '%s' (%s)" % [o["in"], error_string(load_error)])
	if settings["background"] == null and not source.detect_alpha():
		print("NOTE: the input has no transparency and no --background was given, so nothing is removed.")

	var result := ArtConvert.convert_image(source, palette, settings)
	if result["image"] == null:
		ArtCli.print_error(result["error"])
		return ArtCli.EXIT_INVALID
	var image: Image = result["image"]
	var save_error := image.save_png(ArtCli.global_path(o["out"]))
	if save_error != OK:
		return _usage("cannot write --out '%s' (%s)" % [o["out"], error_string(save_error)])
	print("CONVERTED %s -> %s (%dx%d, %s, %s, %d colours)" % [o["in"], o["out"], image.get_width(),
			image.get_height(), settings["resize"], settings["fit"], _count_colors(image)])

	if o.has("sheet"):
		var rows: Array[Image] = []
		for mode: String in ["area", "nearest"]:
			var variant := settings.duplicate()
			variant["resize"] = mode
			rows.append(ArtConvert.convert_image(source, palette, variant)["image"])
		var sheet_error := ArtConvert.comparison_sheet(rows).save_png(ArtCli.global_path(str(o["sheet"])))
		if sheet_error != OK:
			return _usage("cannot write --sheet '%s' (%s)" % [o["sheet"], error_string(sheet_error)])
		print("SHEET %s (rows: area, nearest; columns: 1x, 2x, 4x)" % o["sheet"])
	return ArtCli.EXIT_OK


func _count_colors(image: Image) -> int:
	var seen: Dictionary = {}
	var data := image.get_data()
	for i: int in range(0, data.size(), 4):
		if data[i + 3] == 255:
			seen[ArtPalette.key_from_bytes(data[i], data[i + 1], data[i + 2])] = true
	return seen.size()


func _usage(message: String) -> int:
	ArtCli.print_error(message)
	printerr("Usage: see the comment at the top of res://tools/art/convert_reference.gd")
	return ArtCli.EXIT_USAGE
