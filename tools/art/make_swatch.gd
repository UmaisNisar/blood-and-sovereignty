extends SceneTree
## Regenerates the palette swatch from the .gpl file, so the two never drift apart.
##
## godot --headless --path . -s res://tools/art/make_swatch.gd
##   --palette=<gpl>   default res://art_source/palette/gravenholm.gpl
##   --out=<png>       default res://art_source/palette/gravenholm_swatch.png
## One 16x16 cell per colour, 8 per row, in file order. Exit codes: 0 written, 2 failure.

const OPTIONS: PackedStringArray = ["palette", "out"]


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	var parsed := ArtCli.parse_args(OS.get_cmdline_user_args(), OPTIONS)
	if not parsed["error"].is_empty():
		ArtCli.print_error(parsed["error"])
		return ArtCli.EXIT_USAGE
	var o: Dictionary = parsed["options"]
	var palette := ArtPalette.load_file(str(o.get("palette", ArtPalette.DEFAULT_PATH)))
	if not palette.error.is_empty():
		ArtCli.print_error("palette: " + palette.error)
		return ArtCli.EXIT_USAGE
	var out := str(o.get("out", ArtPalette.SWATCH_PATH))
	var save_error := palette.make_swatch().save_png(ArtCli.global_path(out))
	if save_error != OK:
		ArtCli.print_error("cannot write '%s' (%s)" % [out, error_string(save_error)])
		return ArtCli.EXIT_USAGE
	print("SWATCH %s (%d colours)" % [out, palette.size()])
	return ArtCli.EXIT_OK
