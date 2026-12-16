class_name SensesThreat
extends SensesMark
## A danger in the surroundings Adrian's senses pick out (M14 §4G F1; owner brief §4 "nearby threats"): a loose board
## that will creak, a window someone is watching from, a dog's chain, a lamp that would light him up. Enemies are
## already outlined through walls in their stance colour (SensesFigures); this marks the **place**. A SensesMark:
## shown only with Senses on, near enough and with every condition met.
##
## The area is an ellipse of `extent` (half-sizes, px) on the ground at this node, drawn as a dashed 1 px ring
## (DASH on, GAP off) in Crimson 3 with every fourth dash Crimson 4, and a small "!" at its top: a place to avoid,
## never a number. The dashes creep slowly round (CREEP px a second), so it reads as live without flashing. What
## the threat does is the game's (a noise source, a guard's post): this only shows it. Deterministic, whole pixels.

const CRIMSON_3 := Color("#8C1A2B")
const CRIMSON_4 := Color("#B8293D")
const DASH := 3
const GAP := 2
const CREEP := 4.0
## A 1×4 exclamation mark's pixels, from its top.
const BANG: Array[Vector2] = [Vector2(0, 0), Vector2(0, 1), Vector2(0, 3)]

## The ground area's half-sizes, px (an ellipse; Vector2(12, 6) is a small patch of floor).
@export var extent: Vector2 = Vector2(12.0, 6.0)


func _marks(time_now: float) -> Array[Array]:
	var made: Array[Array] = []
	var size := Vector2(maxf(extent.x, 2.0), maxf(extent.y, 2.0))
	var perimeter: float = TAU * sqrt((size.x * size.x + size.y * size.y) * 0.5)
	var count: int = maxi(8, floori(perimeter))
	var shift: int = floori(time_now * CREEP)
	var seen: Dictionary[Vector2, bool] = {}
	for i: int in count:
		var slot: int = posmod(i + shift, DASH + GAP)
		if slot >= DASH:
			continue
		var angle: float = TAU * float(i) / float(count)
		var at: Vector2 = SensesMark.px(Vector2(cos(angle) * size.x, sin(angle) * size.y))
		if seen.has(at):
			continue
		seen[at] = true
		var dash: int = floori(float(posmod(i + shift, count)) / float(DASH + GAP))
		made.append([Rect2(at, Vector2.ONE), CRIMSON_4 if dash % 4 == 0 else CRIMSON_3])
	for at: Vector2 in BANG:
		made.append([Rect2(Vector2(0.0, -size.y - 6.0) + at, Vector2.ONE), CRIMSON_4])
	return made
