class_name ArtPalette
extends RefCounted
## The master palette (Art Bible §3), read from a GIMP .gpl file. Used by the art tools only; nothing in
## the game depends on it. Colours are compared as 8-bit RGB keys (0xRRGGBB).

const DEFAULT_PATH := "res://art_source/palette/gravenholm.gpl"
const SWATCH_PATH := "res://art_source/palette/gravenholm_swatch.png"

var colors: Array[Color] = []
var names: PackedStringArray = []
## Empty when the palette loaded correctly; otherwise a message saying what is wrong.
var error: String = ""

var _index_by_key: Dictionary = {}
var _nearest_cache: Dictionary = {}


static func load_file(path: String) -> ArtPalette:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		var failed := ArtPalette.new()
		failed.error = "cannot open palette '%s' (%s)" % [path, error_string(FileAccess.get_open_error())]
		return failed
	return parse_gpl(file.get_as_text())


## Parses the text of a .gpl file. Check `error` on the result before using it.
static func parse_gpl(text: String) -> ArtPalette:
	var palette := ArtPalette.new()
	var lines := text.replace("\r", "").split("\n")
	if lines.is_empty() or lines[0].strip_edges() != "GIMP Palette":
		palette.error = "not a GIMP palette: the first line must be 'GIMP Palette'"
		return palette
	for n: int in range(1, lines.size()):
		var line := lines[n].strip_edges()
		if line.is_empty() or line.begins_with("#") or line.begins_with("Name:") or line.begins_with("Columns:"):
			continue
		var fields := line.replace("\t", " ").split(" ", false)
		if fields.size() < 3 or not (fields[0].is_valid_int() and fields[1].is_valid_int() and fields[2].is_valid_int()):
			palette.error = "line %d: expected 'R G B name', got '%s'" % [n + 1, line]
			return palette
		var rgb: Array[int] = [fields[0].to_int(), fields[1].to_int(), fields[2].to_int()]
		for v: int in rgb:
			if v < 0 or v > 255:
				palette.error = "line %d: channel value %d is outside 0-255" % [n + 1, v]
				return palette
		var color := Color8(rgb[0], rgb[1], rgb[2])
		var key := rgb_key(color)
		if palette._index_by_key.has(key):
			palette.error = "line %d: duplicate colour #%s" % [n + 1, color.to_html(false)]
			return palette
		palette._index_by_key[key] = palette.colors.size()
		palette.colors.append(color)
		palette.names.append(" ".join(fields.slice(3)))
	if palette.colors.is_empty():
		palette.error = "the palette has no colours"
	return palette


static func rgb_key(color: Color) -> int:
	return (color.r8 << 16) | (color.g8 << 8) | color.b8


static func key_from_bytes(r: int, g: int, b: int) -> int:
	return (r << 16) | (g << 8) | b


func size() -> int:
	return colors.size()


func has_key(key: int) -> bool:
	return _index_by_key.has(key)


func has_color(color: Color) -> bool:
	return _index_by_key.has(rgb_key(color))


## The palette colour closest to an 8-bit RGB key, as a key. Uses the "redmean" weighted RGB distance,
## a cheap approximation of perceived difference. Deterministic: ties go to the earlier palette entry.
func nearest_key(key: int) -> int:
	if _index_by_key.has(key):
		return key
	if _nearest_cache.has(key):
		return _nearest_cache[key]
	var r := (key >> 16) & 0xFF
	var g := (key >> 8) & 0xFF
	var b := key & 0xFF
	var best_key := 0
	var best_distance := INF
	for c: Color in colors:
		var mean_r := (r + c.r8) / 2.0
		var dr := float(r - c.r8)
		var dg := float(g - c.g8)
		var db := float(b - c.b8)
		var distance := (2.0 + mean_r / 256.0) * dr * dr + 4.0 * dg * dg + (2.0 + (255.0 - mean_r) / 256.0) * db * db
		if distance < best_distance:
			best_distance = distance
			best_key = rgb_key(c)
	_nearest_cache[key] = best_key
	return best_key


func nearest(color: Color) -> Color:
	var key := nearest_key(rgb_key(color))
	return Color8((key >> 16) & 0xFF, (key >> 8) & 0xFF, key & 0xFF)


## A reference swatch: one square cell per colour, in file order, left to right then top to bottom.
func make_swatch(cell: int = 16, columns: int = 8) -> Image:
	var rows := ceili(float(colors.size()) / columns)
	var image := Image.create_empty(columns * cell, rows * cell, false, Image.FORMAT_RGBA8)
	for i: int in colors.size():
		image.fill_rect(Rect2i((i % columns) * cell, floori(i / float(columns)) * cell, cell, cell), colors[i])
	return image
