class_name ArtConvert
extends RefCounted
## Turns a reference image into a small palette-locked sprite (Art Bible §11.1, step "convert"). Every
## function returns a new Image and never modifies its input. Images are handled as RGBA8 bytes.

const RESIZE_MODES: PackedStringArray = ["area", "nearest"]
const FIT_MODES: PackedStringArray = ["contain", "stretch"]
const ANCHORS: PackedStringArray = ["bottom", "center"]


## Runs the whole pipeline. `settings` keys (validated by the caller, see convert_reference.gd):
##   size: Vector2i                    output canvas
##   resize: "area" | "nearest"
##   fit: "contain" | "stretch"        contain keeps the aspect ratio
##   anchor: "bottom" | "center"       where a contained image sits (bottom puts feet on the last row)
##   region: Rect2i                    optional source crop; size zero means the whole image
##   background: Color or null         remove this colour (only when explicitly given)
##   background_tolerance: int         0-255, largest per-channel difference still counted as background
##   trim: bool                        crop to the opaque pixels before resizing
##   alpha_threshold: int              1-255; at or above becomes opaque, below becomes transparent
##   outline: Color or null            1 px outline in this palette colour (reserves a 1 px margin)
## Returns {"image": Image or null, "error": String}.
static func convert_image(source: Image, palette: ArtPalette, settings: Dictionary) -> Dictionary:
	var image := to_rgba(source)
	var region: Rect2i = settings.get("region", Rect2i())
	if region.size != Vector2i.ZERO:
		if not Rect2i(Vector2i.ZERO, image.get_size()).encloses(region):
			return _fail("region %s lies outside the %dx%d image" % [region, image.get_width(), image.get_height()])
		image = image.get_region(region)
	if settings.get("background") != null:
		image = remove_background(image, settings["background"], settings.get("background_tolerance", 0))
	var threshold: int = settings.get("alpha_threshold", 128)
	if settings.get("trim", false):
		var bounds := opaque_bounds(image, threshold)
		if bounds.size == Vector2i.ZERO:
			return _fail("nothing is left to trim: every pixel is transparent (check the background colour and tolerance)")
		image = image.get_region(bounds)
	if opaque_bounds(image, threshold).size == Vector2i.ZERO:
		return _fail("the image has no opaque pixels at alpha threshold %d" % threshold)
	var outline: Variant = settings.get("outline")
	var margin := 1 if outline != null else 0
	var fitted := fit_into_canvas(image, settings["size"], settings.get("resize", "area"),
			settings.get("fit", "contain"), settings.get("anchor", "bottom"), margin)
	var result := quantize(fitted, palette, threshold)
	if outline != null:
		result = add_outline(result, outline)
	return {"image": result, "error": ""}


static func to_rgba(source: Image) -> Image:
	var copy := source.duplicate() as Image
	if copy.is_compressed():
		copy.decompress()
	if copy.get_format() != Image.FORMAT_RGBA8:
		copy.convert(Image.FORMAT_RGBA8)
	return copy


## Makes every pixel within `tolerance` of `background` (largest per-channel difference) transparent.
static func remove_background(source: Image, background: Color, tolerance: int) -> Image:
	var image := to_rgba(source)
	var data := image.get_data()
	var br := background.r8
	var bg := background.g8
	var bb := background.b8
	for i: int in range(0, data.size(), 4):
		if absi(data[i] - br) <= tolerance and absi(data[i + 1] - bg) <= tolerance and absi(data[i + 2] - bb) <= tolerance:
			data[i] = 0
			data[i + 1] = 0
			data[i + 2] = 0
			data[i + 3] = 0
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)


## The smallest rectangle holding every pixel whose alpha is at or above `threshold`.
static func opaque_bounds(source: Image, threshold: int) -> Rect2i:
	var image := to_rgba(source)
	var data := image.get_data()
	var w := image.get_width()
	var min_x := w
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for y: int in image.get_height():
		for x: int in w:
			if data[(y * w + x) * 4 + 3] >= threshold:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


## Nearest-neighbour resize: each output pixel copies the source pixel under its centre.
static func resize_nearest(source: Image, width: int, height: int) -> Image:
	var image := to_rgba(source)
	var data := image.get_data()
	var sw := image.get_width()
	var sh := image.get_height()
	var out := PackedByteArray()
	out.resize(width * height * 4)
	for y: int in height:
		var sy := mini(floori((y + 0.5) * sh / float(height)), sh - 1)
		for x: int in width:
			var sx := mini(floori((x + 0.5) * sw / float(width)), sw - 1)
			var s := (sy * sw + sx) * 4
			var o := (y * width + x) * 4
			out[o] = data[s]
			out[o + 1] = data[s + 1]
			out[o + 2] = data[s + 2]
			out[o + 3] = data[s + 3]
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, out)


## Area-sampling resize: each output pixel averages the source area it covers, weighted by overlap.
## Colour is averaged by alpha (premultiplied), so transparent pixels do not darken the edges.
static func resize_area(source: Image, width: int, height: int) -> Image:
	var image := to_rgba(source)
	var data := image.get_data()
	var sw := image.get_width()
	var sh := image.get_height()
	var fx := sw / float(width)
	var fy := sh / float(height)
	var out := PackedByteArray()
	out.resize(width * height * 4)
	for y: int in height:
		var y0 := y * fy
		var y1 := (y + 1) * fy
		for x: int in width:
			var x0 := x * fx
			var x1 := (x + 1) * fx
			var sum_w := 0.0
			var sum_a := 0.0
			var sum_r := 0.0
			var sum_g := 0.0
			var sum_b := 0.0
			for sy: int in range(floori(y0), mini(ceili(y1), sh)):
				var wy := minf(sy + 1.0, y1) - maxf(sy, y0)
				for sx: int in range(floori(x0), mini(ceili(x1), sw)):
					var weight := (minf(sx + 1.0, x1) - maxf(sx, x0)) * wy
					var s := (sy * sw + sx) * 4
					var a := data[s + 3] / 255.0 * weight
					sum_w += weight
					sum_a += a
					sum_r += data[s] * a
					sum_g += data[s + 1] * a
					sum_b += data[s + 2] * a
			var o := (y * width + x) * 4
			if sum_a > 0.0:
				out[o] = clampi(roundi(sum_r / sum_a), 0, 255)
				out[o + 1] = clampi(roundi(sum_g / sum_a), 0, 255)
				out[o + 2] = clampi(roundi(sum_b / sum_a), 0, 255)
			out[o + 3] = clampi(roundi(sum_a / sum_w * 255.0), 0, 255) if sum_w > 0.0 else 0
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, out)


## Scales `source` onto a transparent canvas. "contain" keeps the aspect ratio inside the canvas minus
## `margin` on every side; "stretch" fills that box. "bottom" puts the lowest row on the last row inside
## the margin; "center" centres it. Horizontal placement is always centred.
static func fit_into_canvas(source: Image, canvas: Vector2i, resize_mode: String, fit: String,
		anchor: String, margin: int) -> Image:
	var box := canvas - Vector2i(margin * 2, margin * 2)
	var target := box
	if fit == "contain":
		var scale := minf(box.x / float(source.get_width()), box.y / float(source.get_height()))
		target = Vector2i(clampi(roundi(source.get_width() * scale), 1, box.x),
				clampi(roundi(source.get_height() * scale), 1, box.y))
	var scaled := resize_nearest(source, target.x, target.y) if resize_mode == "nearest" \
			else resize_area(source, target.x, target.y)
	var out := Image.create_empty(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
	var x := floori((canvas.x - target.x) / 2.0)
	var y := canvas.y - margin - target.y if anchor == "bottom" else floori((canvas.y - target.y) / 2.0)
	out.blit_rect(scaled, Rect2i(Vector2i.ZERO, target), Vector2i(x, y))
	return out


## Hard edges and palette colours only: alpha at or above `alpha_threshold` becomes fully opaque and its
## colour becomes the nearest palette colour; everything else becomes fully transparent. No dithering.
static func quantize(source: Image, palette: ArtPalette, alpha_threshold: int) -> Image:
	var image := to_rgba(source)
	var data := image.get_data()
	for i: int in range(0, data.size(), 4):
		if data[i + 3] >= alpha_threshold:
			var key := palette.nearest_key(ArtPalette.key_from_bytes(data[i], data[i + 1], data[i + 2]))
			data[i] = (key >> 16) & 0xFF
			data[i + 1] = (key >> 8) & 0xFF
			data[i + 2] = key & 0xFF
			data[i + 3] = 255
		else:
			data[i] = 0
			data[i + 1] = 0
			data[i + 2] = 0
			data[i + 3] = 0
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)


## A 1 px outline: every transparent pixel that touches an opaque pixel (left, right, up, down) becomes
## `color`. Only the shape's own pixels count, so the outline never grows from itself.
static func add_outline(source: Image, color: Color) -> Image:
	var image := to_rgba(source)
	var data := image.get_data()
	var out := data.duplicate()
	var w := image.get_width()
	var h := image.get_height()
	for y: int in h:
		for x: int in w:
			var i := (y * w + x) * 4
			if data[i + 3] != 0:
				continue
			var touches := (x > 0 and data[i - 4 + 3] == 255) or (x < w - 1 and data[i + 4 + 3] == 255) \
					or (y > 0 and data[i - w * 4 + 3] == 255) or (y < h - 1 and data[i + w * 4 + 3] == 255)
			if touches:
				out[i] = color.r8
				out[i + 1] = color.g8
				out[i + 2] = color.b8
				out[i + 3] = 255
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out)


## A review sheet: one row per image, each shown at every scale (nearest), on a grey checkerboard that
## makes transparency visible. The sheet is a review aid, not a game asset.
static func comparison_sheet(images: Array[Image], scales: Array[int] = [1, 2, 4], gap: int = 4) -> Image:
	var max_w := 0
	var max_h := 0
	for image: Image in images:
		max_w = maxi(max_w, image.get_width())
		max_h = maxi(max_h, image.get_height())
	var largest: int = scales.max()
	var width := gap
	for scale: int in scales:
		width += max_w * scale + gap
	var height := gap + images.size() * (max_h * largest + gap)
	var sheet := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y: int in height:
		for x: int in width:
			var light := (floori(x / 4.0) + floori(y / 4.0)) % 2 == 0
			sheet.set_pixel(x, y, Color8(74, 74, 74) if light else Color8(58, 58, 58))
	var row_y := gap
	for image: Image in images:
		var col_x := gap
		for scale: int in scales:
			var big := to_rgba(image)
			big.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
			sheet.blend_rect(big, Rect2i(Vector2i.ZERO, big.get_size()), Vector2i(col_x, row_y))
			col_x += max_w * scale + gap
		row_y += max_h * largest + gap
	return sheet


static func _fail(message: String) -> Dictionary:
	return {"image": null, "error": message}
