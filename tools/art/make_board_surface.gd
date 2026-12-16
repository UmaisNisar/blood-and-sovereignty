extends SceneTree
## Writes `assets/ui/hq/board_surface.png` (M14 addendum 3, G6): the operations board's dark cork, a 32x32 tile in
## palette colours only (the M3 pixel-map method: pixels chosen by code, no reference image, no download).
## Deterministic: each pixel comes from a fixed integer hash of its position, so a re-run writes the same bytes.
## Dark on purpose: the board's information is light writing straight on it (PixelUi roles with a shadow), and
## its choices are paper cards that stand out against it.
##
##     & $env:GODOT_BIN --headless --path . -s res://tools/art/make_board_surface.gd

const OUT := "res://assets/ui/hq/board_surface.png"
const SIZE := 32
const BASE := Color("#2E1E1A")  # Wood 1
## Speckles by hash bucket (out of 100): Sable charcoal pits, Wood 2 and Candle 1 grains, rare Wood 3 flecks.
const SPECKS: Array[Array] = [[8, Color("#1C1A1F")], [26, Color("#4A3026")], [34, Color("#4A2A14")],
		[36, Color("#6B4636")]]


func _initialize() -> void:
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y: int in SIZE:
		for x: int in SIZE:
			image.set_pixel(x, y, colour_at(x, y))
	var error := image.save_png(ProjectSettings.globalize_path(OUT))
	print("BOARD_SURFACE %s: %s" % [OUT, error_string(error)])
	quit(0 if error == OK else 1)


static func colour_at(x: int, y: int) -> Color:
	var bucket: int = _hash(x, y) % 100
	for speck: Array in SPECKS:
		if bucket < int(speck[0]):
			return speck[1] as Color
	return BASE


static func _hash(x: int, y: int) -> int:
	var h: int = (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 16)
