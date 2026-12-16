class_name JournalIcon
extends Control
## A small item icon for the journal's Pocket (M14 §4B F7), drawn by code from palette pixels (the M3 pixel-map
## method; no image file): a key for KEY items, a sealed paper for EVIDENCE, a ruled page for DOCUMENT. One icon per
## kind until items have their own art. `pixel` scales it by whole pixels.

const MAP_SIZE := 12
## Pixel maps, 12×12, drawn in ink on the notebook's paper (addendum 3, G5): `#` Wood 2, `+` Wood 3, `c` Candle 2,
## `@` Crimson 3, `.` clear.
const MAPS: Dictionary[ItemData.Kind, PackedStringArray] = {
	ItemData.Kind.KEY: [
		"............", "...cccc.....", "..c....c....", "..c....c....", "..c....c....", "...cccc.....",
		".....c......", ".....c......", ".....cc.....", ".....c......", ".....ccc....", "............",
	],
	ItemData.Kind.EVIDENCE: [
		"............", ".#######....", ".#.....##...", ".#.+++..#...", ".#......#...", ".#.++++.#...",
		".#......#...", ".#.++...#...", ".#....@@#...", ".#....@@#...", ".########...", "............",
	],
	ItemData.Kind.DOCUMENT: [
		"............", ".#######....", ".#.....##...", ".#.+++..#...", ".#......#...", ".#.++++.#...",
		".#......#...", ".#.+++++#...", ".#......#...", ".#.+++..#...", ".########...", "............",
	],
}
const COLORS: Dictionary[String, Color] = {
	"#": Color("#4A3026"),
	"+": Color("#6B4636"),
	"c": Color("#8A4A1C"),
	"@": Color("#8C1A2B"),
}

var kind: ItemData.Kind = ItemData.Kind.EVIDENCE
var pixel: int = 1


## An icon for `kind` at `scale` pixels per map pixel.
static func make(item_kind: ItemData.Kind, scale: int = 1) -> JournalIcon:
	var icon := JournalIcon.new()
	icon.name = "Icon"
	icon.kind = item_kind
	icon.pixel = maxi(scale, 1)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(MAP_SIZE * icon.pixel, MAP_SIZE * icon.pixel)
	return icon


func _draw() -> void:
	var rows: PackedStringArray = MAPS.get(kind, MAPS[ItemData.Kind.EVIDENCE])
	for y: int in rows.size():
		for x: int in rows[y].length():
			var key: String = rows[y][x]
			if COLORS.has(key):
				draw_rect(Rect2(x * pixel, y * pixel, pixel, pixel), COLORS[key])
