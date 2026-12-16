class_name StrikeTelegraph
extends Node2D
## The wind-up's own tell (M8 plan D11; Art Bible §7 "Wind-ups are mandatory"), readable without Enhanced
## Senses: a 1 px outline of the area the coming strike will hit, shown only during the wind-up, alongside the
## raised-arm pose. A shape as well as a colour (Art Bible §9). Whole-pixel rects, so it stays crisp with
## pixel snapping on.
##
## **M14 §4G F1 (owner brief §4, "enemy attack telegraphs and punishable openings"):**
## - **The last moment** (`time_left` at or under LATE_SECONDS): the outline turns Crimson 5 and its corners
##   close in by CORNER px, so the instant to veil or step out reads as its own beat, not a guess along a steady box.
## - **The strike** (`slash`, while the strike is out): the outline goes and a 1 px Bone 3 slash crosses the area
##   along the strike (its contact), with a Crimson 4 tail behind it. The node stays visible from the wind-up
##   into the strike, so the tell never blinks off and on between them.

## Bone 2: light on the dark night floor.
const COLOUR := Color("#E8DCC4")
## Crimson 5: the strike is about to land.
const LATE_COLOUR := Color("#E04A5A")
## Bone 3 slash, Crimson 4 tail.
const SLASH_COLOUR := Color("#F6F0E2")
const SLASH_TAIL := Color("#B8293D")
## §4G F1: drawn above the characters (the stage y-sorts, and the area is where Adrian stands, so his figure hid the
## slash and part of the outline; the 2026-11-11 capture showed it); below the hit effects (z 100).
const Z_INDEX := 90
## Seconds before the strike when the outline turns to its last-moment look.
const LATE_SECONDS := 0.15
## px each corner bracket reaches along an edge in the last moment.
const CORNER := 4

## The strike area, relative to this node (the enemy's feet).
var area: Rect2i = Rect2i():
	set(value):
		area = value
		queue_redraw()
## Seconds until the strike (the wind-up's remaining time). INF: not counting (the steady outline).
var time_left: float = INF:
	set(value):
		var was_late: bool = is_late()
		time_left = value
		if is_late() != was_late:
			queue_redraw()
## The strike is out: the slash instead of the outline, along `slash_direction` (unit).
var slash: bool = false:
	set(value):
		slash = value
		queue_redraw()
var slash_direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	z_index = Z_INDEX


## Whether the outline shows its last-moment look now.
func is_late() -> bool:
	return not slash and time_left <= LATE_SECONDS


## Shows the outline of `strike_area` for a wind-up (steady until `time_left` is set).
func show_outline(strike_area: Rect2i) -> void:
	slash = false
	time_left = INF
	area = strike_area
	visible = true


## Shows the strike's slash across `strike_area` along `direction`.
func show_slash(strike_area: Rect2i, direction: Vector2) -> void:
	area = strike_area
	slash_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	time_left = INF
	slash = true
	visible = true


func _draw() -> void:
	if not area.has_area():
		return
	if slash:
		_draw_slash()
		return
	var p := Vector2(area.position)
	var s := Vector2(area.size)
	if not is_late():
		draw_rect(Rect2(p, Vector2(s.x, 1.0)), COLOUR)
		draw_rect(Rect2(p + Vector2(0.0, s.y - 1.0), Vector2(s.x, 1.0)), COLOUR)
		draw_rect(Rect2(p, Vector2(1.0, s.y)), COLOUR)
		draw_rect(Rect2(p + Vector2(s.x - 1.0, 0.0), Vector2(1.0, s.y)), COLOUR)
		return
	# The last moment: the full outline in Crimson 5, plus a second bracket CORNER px long inside each corner.
	draw_rect(Rect2(p, Vector2(s.x, 1.0)), LATE_COLOUR)
	draw_rect(Rect2(p + Vector2(0.0, s.y - 1.0), Vector2(s.x, 1.0)), LATE_COLOUR)
	draw_rect(Rect2(p, Vector2(1.0, s.y)), LATE_COLOUR)
	draw_rect(Rect2(p + Vector2(s.x - 1.0, 0.0), Vector2(1.0, s.y)), LATE_COLOUR)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var inner := Vector2(p.x + 1.0 + corner.x * (s.x - 3.0), p.y + 1.0 + corner.y * (s.y - 3.0))
		var along_x: float = -1.0 if corner.x > 0.0 else 1.0
		var along_y: float = -1.0 if corner.y > 0.0 else 1.0
		draw_rect(Rect2(Vector2(minf(inner.x, inner.x + along_x * (CORNER - 1)), inner.y), Vector2(CORNER, 1.0)),
				LATE_COLOUR)
		draw_rect(Rect2(Vector2(inner.x, minf(inner.y, inner.y + along_y * (CORNER - 1))), Vector2(1.0, CORNER)),
				LATE_COLOUR)


## The slash: whole pixels along a diagonal across the area, tilted to the strike, the tail third darker.
func _draw_slash() -> void:
	for mark: Array in slash_pixels():
		draw_rect(Rect2(mark[0] as Vector2, Vector2.ONE), mark[1] as Color)


## The slash's pixels (relative to the node) and their colours, [Vector2, Color] pairs: a line through the area's
## centre at right angles to the strike, tilted, from tail to head (tests).
func slash_pixels() -> Array[Array]:
	var made: Array[Array] = []
	var centre: Vector2 = Vector2(area.position) + Vector2(area.size) * 0.5
	var across: Vector2 = slash_direction.orthogonal().rotated(0.45)
	var half: int = floori(minf(area.size.x, area.size.y) * 0.45)
	var seen: Dictionary[Vector2, bool] = {}
	for step: int in range(-half, half + 1):
		var at: Vector2 = centre + across * float(step) + slash_direction * 2.0
		var pixel := Vector2(floorf(at.x + 0.5), floorf(at.y + 0.5))
		if seen.has(pixel):
			continue
		seen[pixel] = true
		var tail: bool = step < -half + floori((2 * half + 1) / 3.0)
		made.append([pixel, SLASH_TAIL if tail else SLASH_COLOUR])
	return made
