class_name PaperArt
extends RefCounted
## Code-drawn palette art for paper surfaces (M14 addendum 3, G5; the M3 method: every pixel a palette colour, drawn by
## code, $0, nothing downloaded). Deterministic: the same size and seed always give the same pixels, and each
## texture is made once and cached. Used by Adrian's notebook (NotebookFrame) and the document page (DocumentPage).
## - **paper:** Bone 2 with a sparse Bone 1 and Bone 3 grain, a few small foxing spots, a Bone 1 edge and,
##   toward the binding, a dithered Bone 1 shade. `light` makes a loose sheet of better paper (Bone 3 based).
## - **leather:** the notebook's cover, Wood 1 with a Wood 2 grain, a Night 1 edge and a stitched Wood 3 line.
## - **ink marks** drawn straight onto a CanvasItem: a hand-ruled underline with a small jog, a ring round a mark.

enum Binding { NONE, LEFT, RIGHT }

const WOOD_1 := Color("#2E1E1A")
const WOOD_2 := Color("#4A3026")
const WOOD_3 := Color("#6B4636")
const NIGHT_1 := Color("#0B0E1A")
## Grain densities (share of pixels) and the shade's width toward the binding.
const GRAIN_DARK := 0.022
const GRAIN_LIGHT := 0.03
const SPOTS_PER_10K := 1.4
const BINDING_SHADE := 6

static var _cache: Dictionary[String, ImageTexture] = {}


## A paper sheet of `size` (see the class notes). `binding`: the side the sheet is bound on, shaded toward it.
static func paper(size: Vector2i, grain_seed: int, binding: Binding = Binding.NONE, light: bool = false) -> ImageTexture:
	var key: String = "paper:%s:%d:%d:%s" % [size, grain_seed, binding, light]
	if _cache.has(key):
		return _cache[key]
	var image := Image.create(maxi(size.x, 1), maxi(size.y, 1), false, Image.FORMAT_RGBA8)
	var base: Color = PaperInk.PAPER_LIGHT if light else PaperInk.PAPER
	var dark: Color = PaperInk.PAPER if light else PaperInk.PAPER_SHADE
	var highlight: Color = PaperInk.PAPER if light else PaperInk.PAPER_LIGHT
	image.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = grain_seed
	for y: int in size.y:
		for x: int in size.x:
			var roll: float = rng.randf()
			if roll < GRAIN_DARK:
				image.set_pixel(x, y, dark)
			elif roll < GRAIN_DARK + GRAIN_LIGHT:
				image.set_pixel(x, y, highlight)
	var spots: int = floori(size.x * size.y * SPOTS_PER_10K / 10000.0)
	for i: int in spots:  # foxing: a small cluster of the dark tone
		var at := Vector2i(rng.randi_range(4, maxi(size.x - 5, 4)), rng.randi_range(4, maxi(size.y - 5, 4)))
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 0)]:
			if rng.randf() < 0.7:
				_put(image, at + offset, PaperInk.PAPER_SHADE)
	for i: int in BINDING_SHADE:  # toward the binding: a dither that thickens to the edge
		var x: int = i if binding == Binding.LEFT else size.x - 1 - i
		if binding == Binding.NONE:
			break
		for y: int in size.y:
			if (x + y) % (i + 2) == 0:
				image.set_pixel(x, y, PaperInk.PAPER_SHADE)
	for x: int in size.x:  # the edge
		image.set_pixel(x, 0, dark)
		image.set_pixel(x, size.y - 1, dark)
	for y: int in size.y:
		image.set_pixel(0, y, dark)
		image.set_pixel(size.x - 1, y, dark)
	var made := ImageTexture.create_from_image(image)
	_cache[key] = made
	return made


## The notebook's leather cover of `size`.
static func leather(size: Vector2i, grain_seed: int = 7) -> ImageTexture:
	var key: String = "leather:%s:%d" % [size, grain_seed]
	if _cache.has(key):
		return _cache[key]
	var image := Image.create(maxi(size.x, 1), maxi(size.y, 1), false, Image.FORMAT_RGBA8)
	image.fill(WOOD_1)
	var rng := RandomNumberGenerator.new()
	rng.seed = grain_seed
	for y: int in size.y:  # a grain of short horizontal strokes
		var x: int = rng.randi_range(0, 6)
		while x < size.x:
			var run: int = rng.randi_range(2, 5)
			if rng.randf() < 0.35:
				for i: int in run:
					_put(image, Vector2i(x + i, y), WOOD_2)
			x += run + rng.randi_range(3, 12)
	for x: int in size.x:
		image.set_pixel(x, 0, NIGHT_1)
		image.set_pixel(x, size.y - 1, NIGHT_1)
		if x >= 3 and x < size.x - 3 and x % 3 != 0:  # the stitching
			image.set_pixel(x, 3, WOOD_3)
			image.set_pixel(x, size.y - 4, WOOD_3)
	for y: int in size.y:
		image.set_pixel(0, y, NIGHT_1)
		image.set_pixel(size.x - 1, y, NIGHT_1)
		if y >= 3 and y < size.y - 3 and y % 3 != 0:
			image.set_pixel(3, y, WOOD_3)
			image.set_pixel(size.x - 4, y, WOOD_3)
	var made := ImageTexture.create_from_image(image)
	_cache[key] = made
	return made


## A hand-ruled ink underline from `from`, `width` px long: 1 px, with a one-pixel jog a third of the way along and
## a lifted last pixel, as a pen draws it. Whole pixels.
static func underline(canvas: CanvasItem, from: Vector2, width: int, colour: Color) -> void:
	var start: Vector2 = from.floor()
	var jog: int = floori(width / 3.0)
	for x: int in width:
		var y: float = 0.0
		if x >= jog and x < jog + floori(width / 2.0):
			y = 1.0
		if x == width - 1:
			y = -1.0
		canvas.draw_rect(Rect2(start + Vector2(x, y), Vector2.ONE), colour)


## A small hand-drawn ring of `radius` round `centre` (the "new" mark on a note), left open at the top right as a pen
## lifts.
static func ring(canvas: CanvasItem, centre: Vector2, radius: float, colour: Color) -> void:
	var reach: int = ceili(radius) + 1
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			if absf(Vector2(x, y).length() - radius) <= 0.5 and not (x > 0 and y < 0 and x + y > -1):
				canvas.draw_rect(Rect2(centre.floor() + Vector2(x, y), Vector2.ONE), colour)


static func _put(image: Image, at: Vector2i, colour: Color) -> void:
	if at.x >= 0 and at.y >= 0 and at.x < image.get_width() and at.y < image.get_height():
		image.set_pixel(at.x, at.y, colour)
