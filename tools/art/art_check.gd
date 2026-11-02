class_name ArtCheck
extends RefCounted
## Validates a sprite, sprite sheet or tile image against the Art Bible's technical rules (§2, §3, §4.1,
## §5.1). Pure: takes an Image and a configuration, returns one result per rule.
##
## Configuration keys:
##   frame_size: Vector2i   expected sprite (frame) size; a sheet must be an exact grid of these. Required.
##   grid: int              image width and height must be multiples of this (0 = not checked)
##   baseline: int          the row (0-based, inside each frame) where the feet stand: the lowest opaque
##                          row of every non-empty frame must be exactly this row. -1 = not checked.
##                          It is never guessed from the image.
##   pixel_scale: bool      check for upscaled art (mixels). Default true; false = not checked.
##   max_bob: int           frames rule: largest allowed spread of the top opaque row across one sheet
##                          row's frames (default 2)
##   max_shift: int         frames rule: largest allowed spread of the opaque-bbox horizontal centre
##                          across one sheet row's frames (default 3)
##   frame_colours: bool    frames rule: every frame of a sheet row may only use the RGB colours of that
##                          row's first non-empty frame (default true)
##   atlas: bool            the image is a tileset or prop atlas: its cells are independent images, not
##                          animation frames, so the frames rule is not checked (default false)
## A sheet's frames are the frame_size grid cells; each sheet row is one direction.

const PASS := "pass"
const FAIL := "fail"
const SKIPPED := "skipped"
const DEFAULT_MAX_BOB := 2
const DEFAULT_MAX_SHIFT := 3


## Returns an Array of {"rule": String, "status": PASS | FAIL | SKIPPED, "detail": String}.
static func check(source: Image, palette: ArtPalette, config: Dictionary) -> Array[Dictionary]:
	var image := ArtConvert.to_rgba(source)
	var results: Array[Dictionary] = []
	var frame: Vector2i = config.get("frame_size", Vector2i.ZERO)
	var size_ok := _check_size(image, frame, results)
	_check_grid(image, config.get("grid", 0), results)
	_check_pixels(image, palette, results)
	var baseline: int = config.get("baseline", -1)
	if baseline < 0:
		results.append(_result("baseline", SKIPPED, "not configured (the feet row is never inferred)"))
	elif not size_ok:
		results.append(_result("baseline", SKIPPED, "cannot check frames while the size rule fails"))
	else:
		_check_baseline(image, frame, baseline, results)
	if config.get("pixel_scale", true):
		_check_pixel_scale(image, results)
	else:
		results.append(_result("pixel_scale", SKIPPED, "turned off"))
	if config.get("atlas", false):
		results.append(_result("frames", SKIPPED, "atlas: cells are independent images, not animation frames"))
	elif not size_ok:
		results.append(_result("frames", SKIPPED, "cannot check frames while the size rule fails"))
	else:
		_check_frames(image, frame, config, results)
	return results


static func is_valid(results: Array[Dictionary]) -> bool:
	for r: Dictionary in results:
		if r["status"] == FAIL:
			return false
	return true


static func status_of(results: Array[Dictionary], rule: String) -> String:
	for r: Dictionary in results:
		if r["rule"] == rule:
			return r["status"]
	return ""


static func _check_size(image: Image, frame: Vector2i, results: Array[Dictionary]) -> bool:
	var w := image.get_width()
	var h := image.get_height()
	if frame.x <= 0 or frame.y <= 0:
		results.append(_result("size", FAIL, "no expected frame size configured"))
		return false
	if w % frame.x != 0 or h % frame.y != 0:
		results.append(_result("size", FAIL, "image is %dx%d, which is not a whole number of %dx%d frames"
				% [w, h, frame.x, frame.y]))
		return false
	var frames := floori(w / float(frame.x)) * floori(h / float(frame.y))
	results.append(_result("size", PASS, "%dx%d = %d frame(s) of %dx%d" % [w, h, frames, frame.x, frame.y]))
	return true


static func _check_grid(image: Image, grid: int, results: Array[Dictionary]) -> void:
	if grid <= 0:
		results.append(_result("grid", SKIPPED, "no grid configured"))
	elif image.get_width() % grid != 0 or image.get_height() % grid != 0:
		results.append(_result("grid", FAIL, "%dx%d is not a multiple of the %d px grid"
				% [image.get_width(), image.get_height(), grid]))
	else:
		results.append(_result("grid", PASS, "multiple of the %d px grid" % grid))


## Palette membership, pure black and white, and alpha, in one pass over the pixels.
static func _check_pixels(image: Image, palette: ArtPalette, results: Array[Dictionary]) -> void:
	var data := image.get_data()
	var w := image.get_width()
	var off_palette := 0
	var black_white := 0
	var soft_alpha := 0
	var first_off := ""
	var first_bw := ""
	var first_alpha := ""
	for i: int in range(0, data.size(), 4):
		var a := data[i + 3]
		if a != 0 and a != 255:
			soft_alpha += 1
			if first_alpha.is_empty():
				first_alpha = "%s alpha %d" % [_pos(i, w), a]
		if a == 0:
			continue
		var key := ArtPalette.key_from_bytes(data[i], data[i + 1], data[i + 2])
		if key == 0x000000 or key == 0xFFFFFF:
			black_white += 1
			if first_bw.is_empty():
				first_bw = "%s #%06x" % [_pos(i, w), key]
		if not palette.has_key(key):
			off_palette += 1
			if first_off.is_empty():
				first_off = "%s #%06x" % [_pos(i, w), key]
	results.append(_result("palette", FAIL, "%d pixel(s) not in the master palette; first at %s" % [off_palette, first_off])
			if off_palette > 0 else _result("palette", PASS, "every visible pixel is a palette colour"))
	results.append(_result("pure_black_white", FAIL, "%d pure black or white pixel(s); first at %s" % [black_white, first_bw])
			if black_white > 0 else _result("pure_black_white", PASS, "no pure black or white"))
	results.append(_result("alpha", FAIL, "%d semi-transparent pixel(s); first at %s" % [soft_alpha, first_alpha])
			if soft_alpha > 0 else _result("alpha", PASS, "alpha is only 0 or 255"))


static func _check_baseline(image: Image, frame: Vector2i, baseline: int, results: Array[Dictionary]) -> void:
	if baseline >= frame.y:
		results.append(_result("baseline", FAIL, "baseline row %d is outside the %d px frame height" % [baseline, frame.y]))
		return
	var data := image.get_data()
	var w := image.get_width()
	var wrong: PackedStringArray = []
	var checked := 0
	for fy: int in range(0, image.get_height(), frame.y):
		for fx: int in range(0, w, frame.x):
			var lowest := -1
			for y: int in range(fy, fy + frame.y):
				for x: int in range(fx, fx + frame.x):
					if data[(y * w + x) * 4 + 3] != 0:
						lowest = y - fy
			if lowest < 0:
				continue
			checked += 1
			if lowest != baseline:
				wrong.append("frame at (%d,%d) ends on row %d" % [fx, fy, lowest])
	if not wrong.is_empty():
		results.append(_result("baseline", FAIL, "expected the feet on row %d: %s" % [baseline, "; ".join(wrong)]))
	else:
		results.append(_result("baseline", PASS, "%d non-empty frame(s) end on row %d" % [checked, baseline]))


## Mixels: art scaled up by N has every run of identical visible pixels, across and down, a multiple of N.
## Runs of fully transparent pixels are left out (a margin of any width says nothing about scale); a run
## ends at any change of RGBA, including to or from transparent. Fully transparent pixels count as one
## value whatever RGB they hide. An image of one flat colour passes, but a flat-colour block on
## transparency, or a large tile of a few flat colours, can still trip the rule: use --no-pixel-scale (or
## "pixel_scale": false) for greybox.
static func _check_pixel_scale(image: Image, results: Array[Dictionary]) -> void:
	var data := image.get_data()
	var w := image.get_width()
	var h := image.get_height()
	var keys := PackedInt64Array()
	keys.resize(w * h)
	var distinct: Dictionary = {}
	for p: int in w * h:
		var i := p * 4
		var key := 0 if data[i + 3] == 0 else (data[i] << 24) | (data[i + 1] << 16) | (data[i + 2] << 8) | data[i + 3]
		keys[p] = key
		distinct[key] = true
	var scale := 0
	for y: int in h:
		scale = _visible_run_gcd(keys, y * w, 1, w, scale)
	for x: int in w:
		scale = _visible_run_gcd(keys, x, w, h, scale)
	if distinct.size() >= 2 and scale >= 2:
		results.append(_result("pixel_scale", FAIL,
				"looks upscaled by %d: every run of identical pixels is a multiple of %d" % [scale, scale]))
	else:
		results.append(_result("pixel_scale", PASS, "no sign of upscaling"))


## Per sheet row (one direction), compares its non-empty frames: top-row bob, horizontal centre shift and
## colours not used by the row's first non-empty frame.
static func _check_frames(image: Image, frame: Vector2i, config: Dictionary, results: Array[Dictionary]) -> void:
	var max_bob: int = config.get("max_bob", DEFAULT_MAX_BOB)
	var max_shift: int = config.get("max_shift", DEFAULT_MAX_SHIFT)
	var check_colours: bool = config.get("frame_colours", true)
	var data := image.get_data()
	var w := image.get_width()
	var problems: PackedStringArray = []
	var rows_checked := 0
	for row: int in floori(image.get_height() / float(frame.y)):
		var frames: Array[Dictionary] = []
		for column: int in floori(w / float(frame.x)):
			var info := _frame_info(data, w, Rect2i(column * frame.x, row * frame.y, frame.x, frame.y))
			if not info.is_empty():
				info["index"] = column
				frames.append(info)
		if frames.size() < 2:
			continue
		rows_checked += 1
		var spread := _spread(frames, "top")
		if spread["max"] - spread["min"] > max_bob:
			problems.append("row %d: bob %d px > %d (frame %d top row %d, frame %d top row %d)" % [row,
					spread["max"] - spread["min"], max_bob, spread["min_index"], spread["min"], spread["max_index"], spread["max"]])
		spread = _spread(frames, "centre")
		if spread["max"] - spread["min"] > max_shift:
			problems.append("row %d: shift %d px > %d (frame %d centre x %d, frame %d centre x %d)" % [row,
					spread["max"] - spread["min"], max_shift, spread["min_index"], spread["min"], spread["max_index"], spread["max"]])
		if not check_colours:
			continue
		var first: Dictionary = frames[0]
		for n: int in range(1, frames.size()):
			var extra: PackedStringArray = []
			for key: int in frames[n]["colours"]:
				if not first["colours"].has(key):
					extra.append("#%06x" % key)
			if not extra.is_empty():
				problems.append("row %d frame %d: colour(s) %s not in frame %d" % [row, frames[n]["index"],
						", ".join(extra), first["index"]])
	if rows_checked == 0:
		results.append(_result("frames", SKIPPED, "no sheet row has 2 or more non-empty frames"))
	elif not problems.is_empty():
		results.append(_result("frames", FAIL, "; ".join(problems)))
	else:
		results.append(_result("frames", PASS, "%d row(s): bob <= %d, shift <= %d, colours %s" % [rows_checked,
				max_bob, max_shift, "consistent" if check_colours else "not checked"]))


## {"top": first opaque row, "centre": floor of the opaque-bbox horizontal centre (both inside the frame),
## "colours": {rgb key: true}}, or {} for an empty frame.
static func _frame_info(data: PackedByteArray, width: int, cell: Rect2i) -> Dictionary:
	var top := -1
	var min_x := cell.size.x
	var max_x := -1
	var colours: Dictionary = {}
	for y: int in cell.size.y:
		for x: int in cell.size.x:
			var i := ((cell.position.y + y) * width + cell.position.x + x) * 4
			if data[i + 3] == 0:
				continue
			if top < 0:
				top = y
			min_x = mini(min_x, x)
			max_x = maxi(max_x, x)
			colours[ArtPalette.key_from_bytes(data[i], data[i + 1], data[i + 2])] = true
	if top < 0:
		return {}
	return {"top": top, "centre": floori((min_x + max_x) / 2.0), "colours": colours}


## The smallest and largest value of `key` across `frames`, with the frame index holding each.
static func _spread(frames: Array[Dictionary], key: String) -> Dictionary:
	var spread := {"min": frames[0][key], "max": frames[0][key], "min_index": frames[0]["index"],
			"max_index": frames[0]["index"]}
	for info: Dictionary in frames:
		if info[key] < spread["min"]:
			spread["min"] = info[key]
			spread["min_index"] = info["index"]
		if info[key] > spread["max"]:
			spread["max"] = info[key]
			spread["max_index"] = info["index"]
	return spread


## Folds into `scale` the length of every run of identical, not fully transparent (key 0) values along
## one line of `count` keys starting at `start`, `stride` apart.
static func _visible_run_gcd(keys: PackedInt64Array, start: int, stride: int, count: int, scale: int) -> int:
	var run := 1
	for n: int in range(1, count + 1):
		if n < count and keys[start + n * stride] == keys[start + (n - 1) * stride]:
			run += 1
			continue
		if keys[start + (n - 1) * stride] != 0:
			scale = _gcd(scale, run)
		run = 1
	return scale


static func _gcd(a: int, b: int) -> int:
	while b != 0:
		var t := a % b
		a = b
		b = t
	return a


static func _pos(byte_index: int, width: int) -> String:
	var pixel := floori(byte_index / 4.0)
	return "(%d,%d)" % [pixel % width, floori(pixel / float(width))]


static func _result(rule: String, status: String, detail: String) -> Dictionary:
	return {"rule": rule, "status": status, "detail": detail}
