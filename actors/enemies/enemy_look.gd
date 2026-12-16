class_name EnemyLook
extends RefCounted
## The demo enemies' greybox figures (M8 plan D15): whole-pixel palette rectangles drawn into an `Image` at run
## time, so the Senses rim (SensesRim reads a Sprite2D's texture) can outline them. Greybox, never art: no
## image file exists and none is written. Each pose is a 32×32 frame with the feet on the bottom row and the
## body's centre on column 16, so a Sprite2D with `centered = false` and `offset = (-16, -32)` puts the feet
## on its origin. The figure faces right; the node flips it for the left.
##
## Poses (Art Bible §7 "Wind-ups are mandatory": each one has its own silhouette, never colour alone):
## - IDLE: head and a 12×23 body, like the greybox NPCs, in the enemy's own colours;
## - WIND_UP: the same with the striking arm raised above the shoulder (fist up beside the head);
## - STRIKE: the arm thrust straight out in front;
## - STAGGERED: hunched and lowered (28 px tall), head forward, arms hanging;
## - DEFEATED: lying on the ground, 7 px tall.

const IDLE := &"idle"
const WIND_UP := &"wind_up"
const STRIKE := &"strike"
const STAGGERED := &"staggered"
const DEFEATED := &"defeated"
const POSES: Array[StringName] = [IDLE, WIND_UP, STRIKE, STAGGERED, DEFEATED]

const FRAME := Vector2i(32, 32)
## The feet, in frame pixels: bottom row, centre column.
const FEET := Vector2i(16, 32)
## Night 1, the palette's darkest colour (as the NPCs' outline).
const OUTLINE := Color("#0B0E1A")

static var _cache: Dictionary[String, Dictionary] = {}


## The textures of every pose for these colours, made once and shared: {pose: ImageTexture}.
static func textures(head: Color, body: Color, hands: Color) -> Dictionary:
	var key := "%s|%s|%s" % [head.to_html(), body.to_html(), hands.to_html()]
	if not _cache.has(key):
		var made: Dictionary = {}
		for pose: StringName in POSES:
			made[pose] = ImageTexture.create_from_image(image(pose, head, body, hands))
		_cache[key] = made
	return _cache[key]


## One pose as an RGBA8 image. Unknown poses draw IDLE.
static func image(pose: StringName, head: Color, body: Color, hands: Color) -> Image:
	var img := Image.create_empty(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	match pose:
		WIND_UP:
			_box(img, Rect2i(-6, -23, 12, 23), body)
			_box(img, Rect2i(-4, -32, 8, 9), head)
			_box(img, Rect2i(5, -30, 4, 14), body)  # the raised arm
			_box(img, Rect2i(5, -32, 5, 5), hands)  # the fist above the shoulder
		STRIKE:
			_box(img, Rect2i(-6, -23, 12, 23), body)
			_box(img, Rect2i(-4, -32, 8, 9), head)
			_box(img, Rect2i(5, -19, 8, 4), body)  # the arm, thrust forward
			_box(img, Rect2i(12, -20, 4, 6), hands)
		STAGGERED:
			_box(img, Rect2i(-6, -19, 12, 19), body)
			_box(img, Rect2i(-2, -28, 8, 9), head)  # dropped forward
			_box(img, Rect2i(-8, -15, 3, 9), body)  # arms hanging
			_box(img, Rect2i(5, -15, 3, 9), body)
		DEFEATED:
			_box(img, Rect2i(-8, -7, 21, 7), body)
			_box(img, Rect2i(-15, -8, 8, 8), head)
		_:
			_box(img, Rect2i(-6, -23, 12, 23), body)
			_box(img, Rect2i(-4, -32, 8, 9), head)
	return img


## A rect relative to the feet, outlined in OUTLINE 1 px and filled with `fill`. The fill is snapped to whole
## 8-bit channels first, so a colour typed with too few decimals in a scene still lands on its palette entry.
static func _box(img: Image, feet_rect: Rect2i, fill: Color) -> void:
	var rect := Rect2i(feet_rect.position + FEET, feet_rect.size)
	img.fill_rect(rect, OUTLINE)
	img.fill_rect(rect.grow(-1), Color8(fill.r8, fill.g8, fill.b8))
