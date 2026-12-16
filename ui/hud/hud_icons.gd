class_name HudIcons
extends RefCounted
## The HUD's tiny icons (M14 addendum 2, F1; addendum 3, G3 removed the Blood drop): a heart for Health, a crescent
## for the night.
## Drawn by code from the pixel maps below in palette colours (the M3 pixel-map method, no file on disk), each with
## a 1 px Night 1 drop shadow (PixelUi.SHADE) so it reads over any part of the town. 8×8 textures; the map is 7×7.

const SIZE := 8
const HEART: PackedStringArray = [
	".XX.XX.",
	"XXXXXXX",
	"XXXXXXX",
	".XXXXX.",
	"..XXX..",
	"...X...",
	".......",
]
const MOON: PackedStringArray = [
	"..XXX..",
	".XX....",
	"XX.....",
	"XX.....",
	"XX.....",
	".XX....",
	"..XXX..",
]

static var _cache: Dictionary[String, Texture2D] = {}


## The icon for `map` in `color`, cached by both.
static func make(map: PackedStringArray, color: Color) -> Texture2D:
	var key := "%s:%s" % [map[0] + map[3], color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for pass_index: int in 2:  # the shadow first, then the icon over it
		var offset: int = 1 - pass_index
		var ink: Color = PixelUi.SHADE if pass_index == 0 else color
		for y: int in map.size():
			for x: int in map[y].length():
				if map[y][x] == "X":
					image.set_pixel(x + offset, y + offset, ink)
	var texture := ImageTexture.create_from_image(image)
	_cache[key] = texture
	return texture
