class_name ArtCli
extends RefCounted
## Shared command-line helpers for the art tools. The tools run headless with
## `godot --headless --path . -s res://tools/art/<tool>.gd -- --option=value ...`.

const EXIT_OK := 0
const EXIT_INVALID := 1  # the conversion failed, or the checked asset broke a rule
const EXIT_USAGE := 2    # bad arguments or unreadable files


## Parses `--name=value` and bare `--flag` arguments. Unknown names are an error, so a typo is never
## silently ignored. Returns {"options": Dictionary, "error": String}.
static func parse_args(args: PackedStringArray, allowed: PackedStringArray) -> Dictionary:
	var options: Dictionary = {}
	for raw: String in args:
		if not raw.begins_with("--"):
			return {"options": options, "error": "unexpected argument '%s' (options look like --name=value)" % raw}
		var parts := raw.trim_prefix("--").split("=", true, 1)
		if not allowed.has(parts[0]):
			return {"options": options, "error": "unknown option --%s. Allowed: --%s" % [parts[0], ", --".join(allowed)]}
		options[parts[0]] = parts[1] if parts.size() > 1 else true
	return {"options": options, "error": ""}


## "32x32" -> Vector2i(32, 32). Returns Vector2i.ZERO when the text is not two positive integers.
static func parse_size(text: String) -> Vector2i:
	var parts := text.to_lower().split("x")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return Vector2i.ZERO
	var size := Vector2i(parts[0].to_int(), parts[1].to_int())
	return size if size.x > 0 and size.y > 0 else Vector2i.ZERO


## "#RRGGBB" or "RRGGBB" -> Color. Returns null for anything else (no named colours, no alpha).
static func parse_color(text: String) -> Variant:
	var hex := text.trim_prefix("#")
	if hex.length() != 6 or not hex.is_valid_hex_number():
		return null
	return Color8(hex.substr(0, 2).hex_to_int(), hex.substr(2, 2).hex_to_int(), hex.substr(4, 2).hex_to_int())


## An integer in [low, high], or null.
static func parse_int(text: String, low: int, high: int) -> Variant:
	if not text.is_valid_int():
		return null
	var value := text.to_int()
	return value if value >= low and value <= high else null


static func global_path(path: String) -> String:
	return ProjectSettings.globalize_path(path).simplify_path()


static func same_file(a: String, b: String) -> bool:
	return global_path(a).to_lower() == global_path(b).to_lower()


static func print_error(message: String) -> void:
	printerr("ERROR: ", message)
