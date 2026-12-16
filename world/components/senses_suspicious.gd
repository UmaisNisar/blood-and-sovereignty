class_name SensesSuspicious
extends SensesMark
## Something here is not what it seems (M14 §4G F1; owner brief §4 "suspicious objects"): a crate stacked to hide a
## hatch, a cart with too-fresh mud, a lamp left lit. A SensesMark on the object: while it shows, the parent's sprites
## are rimmed in the SUSPICIOUS colour (amber, Candle 3 toward Candle 4) and a small pixel "?" sits above it, bobbing
## a pixel, so it reads as "look closer" without colour alone. What it means comes from the story: pair it with a
## `senses_line` or an Inspectable, gated by the same conditions. Shown only with Senses on, near enough and with
## every condition met.

const CANDLE_4 := Color("#F0A033")
const NIGHT_1 := Color("#0B0E1A")
## A 3×5 question mark, from its top-left.
const GLYPH: Array[Vector2] = [
	Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(2, 1), Vector2(1, 2), Vector2(1, 4),
]
const BOB_PERIOD := 1.0

## The glyph's lift above this node's origin (place the node on the object's base).
@export var glyph_lift: float = 26.0


func _marks(time_now: float) -> Array[Array]:
	var made: Array[Array] = []
	var bob: float = 1.0 if fmod(time_now, BOB_PERIOD) >= BOB_PERIOD * 0.5 else 0.0
	var top := Vector2(-1.0, -glyph_lift - bob)
	# A Night 1 backing pixel to the right and below each glyph pixel keeps it legible on a pale wall.
	for at: Vector2 in GLYPH:
		made.append([Rect2(SensesMark.px(top + at + Vector2(1, 1)), Vector2.ONE), NIGHT_1])
	for at: Vector2 in GLYPH:
		made.append([Rect2(SensesMark.px(top + at), Vector2.ONE), CANDLE_4])
	return made


func _rim_kind() -> int:
	return SensesRim.Kind.SUSPICIOUS
