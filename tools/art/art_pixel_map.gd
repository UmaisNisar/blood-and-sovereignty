class_name ArtPixelMap
extends RefCounted
## Text pixel maps: hand-placed pixel art stored as text, one character per pixel, so every pixel is
## reviewable and diffable. Colours are named from the master palette, so a map can only produce
## palette colours. Format (see art_source/characters/adrian/*.txt):
##
##   # comment
##   frame_size: 32x32
##   columns: 6                 frames per sheet row (default: all frames in one row)
##   legend:
##   O = Night 1                one symbol per palette colour name; "." is always transparent
##   frame: walk_down_0         then exactly frame_size.y rows of frame_size.x symbols
##   ................
##
## Blank lines are ignored. Errors name the line, so a broken map is never rendered silently.

const TRANSPARENT := "."


## Returns {"frame_size": Vector2i, "columns": int, "legend": {symbol: Color}, "frames": Array of
## {"name": String, "rows": PackedStringArray}, "error": String}.
static func parse(text: String, palette: ArtPalette) -> Dictionary:
	var map := {"frame_size": Vector2i.ZERO, "columns": 0, "legend": {}, "frames": [], "error": ""}
	var in_legend := false
	var current: Dictionary = {}
	var names: Dictionary = {}
	var lines := text.split("\n")
	for i: int in lines.size():
		var line := lines[i].strip_edges(false, true)
		var where := "line %d" % (i + 1)
		if line.strip_edges().is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("frame:"):
			in_legend = false
			if map["frame_size"] == Vector2i.ZERO:
				return _fail(map, "%s: frame_size must come before the first frame" % where)
			var frame_error := _finish(current, map)
			if not frame_error.is_empty():
				return _fail(map, frame_error)
			var name := line.trim_prefix("frame:").strip_edges()
			if name.is_empty() or names.has(name):
				return _fail(map, "%s: frame name '%s' is empty or used twice" % [where, name])
			names[name] = true
			current = {"name": name, "rows": PackedStringArray(), "line": i + 1}
			continue
		if not current.is_empty():
			var row := line.strip_edges()
			if row.length() != map["frame_size"].x:
				return _fail(map, "%s: row is %d pixels wide, expected %d" % [where, row.length(), map["frame_size"].x])
			for ch: String in row:
				if ch != TRANSPARENT and not map["legend"].has(ch):
					return _fail(map, "%s: symbol '%s' is not in the legend" % [where, ch])
			# Packed arrays are copied out of a Dictionary, so append to a local and store it back.
			var rows: PackedStringArray = current["rows"]
			rows.append(row)
			current["rows"] = rows
			continue
		if line.begins_with("frame_size:"):
			map["frame_size"] = ArtCli.parse_size(line.trim_prefix("frame_size:").strip_edges())
			if map["frame_size"] == Vector2i.ZERO:
				return _fail(map, "%s: frame_size must look like 32x32" % where)
		elif line.begins_with("columns:"):
			var columns: Variant = ArtCli.parse_int(line.trim_prefix("columns:").strip_edges(), 1, 256)
			if columns == null:
				return _fail(map, "%s: columns must be an integer from 1 to 256" % where)
			map["columns"] = columns
		elif line.strip_edges() == "legend:":
			in_legend = true
		elif in_legend and line.contains("="):
			var parts := line.split("=", true, 1)
			var symbol := parts[0].strip_edges()
			var colour_name := parts[1].strip_edges()
			if symbol.length() != 1 or symbol == TRANSPARENT or symbol == "#":
				return _fail(map, "%s: a legend symbol is one character other than '.' and '#'" % where)
			if map["legend"].has(symbol):
				return _fail(map, "%s: symbol '%s' is defined twice" % [where, symbol])
			var index := _find_colour(palette, colour_name)
			if index < 0:
				return _fail(map, "%s: '%s' is not a colour name in the palette" % [where, colour_name])
			map["legend"][symbol] = palette.colors[index]
		else:
			return _fail(map, "%s: unexpected text '%s'" % [where, line.strip_edges()])
	var last_error := _finish(current, map)
	if not last_error.is_empty():
		return _fail(map, last_error)
	if (map["frames"] as Array).is_empty():
		return _fail(map, "the map has no frames")
	if map["columns"] == 0:
		map["columns"] = (map["frames"] as Array).size()
	return map


static func load_file(path: String, palette: ArtPalette) -> Dictionary:
	var file := FileAccess.open(ArtCli.global_path(path), FileAccess.READ)
	if file == null:
		return _fail({"frames": []}, "cannot open '%s' (%s)" % [path, error_string(FileAccess.get_open_error())])
	return parse(file.get_as_text(), palette)


static func render_frame(map: Dictionary, index: int) -> Image:
	var size: Vector2i = map["frame_size"]
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var rows: PackedStringArray = map["frames"][index]["rows"]
	for y: int in size.y:
		for x: int in size.x:
			var ch := rows[y][x]
			if ch != TRANSPARENT:
				image.set_pixel(x, y, map["legend"][ch])
	return image


## All frames on one sheet, left to right, wrapping after `columns` frames.
static func render_sheet(map: Dictionary) -> Image:
	var size: Vector2i = map["frame_size"]
	var count := (map["frames"] as Array).size()
	var columns: int = map["columns"]
	var sheet := Image.create_empty(size.x * columns, size.y * ceili(count / float(columns)), false, Image.FORMAT_RGBA8)
	for i: int in count:
		var cell := Vector2i(i % columns, floori(i / float(columns))) * size
		sheet.blit_rect(render_frame(map, i), Rect2i(Vector2i.ZERO, size), cell)
	return sheet


## A palette name matches exactly, or without the " #RRGGBB" suffix that gravenholm.gpl names carry
## ("Night 1" finds "Night 1 #0B0E1A").
static func _find_colour(palette: ArtPalette, colour_name: String) -> int:
	for i: int in palette.names.size():
		var candidate: String = palette.names[i]
		if candidate == colour_name or (candidate.begins_with(colour_name + " #") and candidate.length() == colour_name.length() + 8):
			return i
	return -1


static func _finish(current: Dictionary, map: Dictionary) -> String:
	if current.is_empty():
		return ""
	var rows: PackedStringArray = current["rows"]
	if rows.size() != map["frame_size"].y:
		return "frame '%s' (line %d) has %d rows, expected %d" % [current["name"], current["line"], rows.size(), map["frame_size"].y]
	(map["frames"] as Array).append({"name": current["name"], "rows": rows})
	return ""


static func _fail(map: Dictionary, message: String) -> Dictionary:
	map["error"] = message
	return map
