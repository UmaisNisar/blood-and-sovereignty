class_name EnemyStaggerLook
extends RefCounted
## How a staggered enemy's body reads (M14 plan §4D H6, owner: "when an enemy is staggered, I cannot easily tell"): a
## timeline over the stagger window the player can exploit, and the pixel-true lean that shows it. Pure; EnemyVisuals
## puts it on the sprite and Enemy feeds it the brain's stagger timer (so it holds still while he is fed on).
##
## - **Impact** (IMPACT_SECONDS): the blow knocks the figure KNOCK_PIXELS back along it (eased out), the upper body
##   thrown LEAN_PIXELS the same way, the knees giving 1 px.
## - **Reeling** (the rest of the window): off balance where the blow left him, the upper body swaying from side to
##   side (SWAY_PIXELS, SWAY_HZ) over knees buckled SINK_PIXELS. The body never goes down: the lying figure is death or
##   a finished feed only.
## - **Recovery** (the last RECOVER_SECONDS of the window, still inside it): he straightens, steps back to his place
##   and rises a pixel as he finds his feet; then the stagger ends and his normal stance returns.
##
## The lean is a row shear in whole pixels (each row shifted by its height above the feet), so no pixel is rotated,
## scaled or blended (Art Bible: whole pixels only).

enum Phase { IMPACT, REEL, RECOVER }

const IMPACT_SECONDS := 0.16
const RECOVER_SECONDS := 0.45
const KNOCK_PIXELS := 4
const LEAN_PIXELS := 4
const SWAY_PIXELS := 3
const SWAY_HZ := 1.6
const SINK_PIXELS := 2


## The pose `elapsed` seconds into a stagger with `left` seconds still to run, for a blow along `blow` (screen
## space; ZERO: straight back from `facing`). Returns {phase: Phase, offset: Vector2 (whole px, added to the figure),
## lean: int (px the top row moves along x; + right)}.
static func pose(elapsed: float, left: float, blow: Vector2, facing: Vector2) -> Dictionary:
	var push: Vector2 = blow.normalized() if blow != Vector2.ZERO else -facing.normalized()
	if push == Vector2.ZERO:
		push = Vector2.UP
	var side: float = signf(push.x) if absf(push.x) > 0.01 else (-1.0 if facing.x > 0.0 else 1.0)
	var phase: Phase = Phase.REEL
	var knock: float = 1.0
	var lean: float = 0.0
	var sink: float = SINK_PIXELS
	var rise: float = 0.0
	if left <= RECOVER_SECONDS:
		phase = Phase.RECOVER
		var r: float = clampf(1.0 - left / RECOVER_SECONDS, 0.0, 1.0)
		knock = 1.0 - r
		lean = _sway(elapsed) * side * (1.0 - r)
		sink = SINK_PIXELS * (1.0 - r)
		rise = 1.0 if r > 0.55 and r < 0.9 else 0.0
	elif elapsed < IMPACT_SECONDS:
		phase = Phase.IMPACT
		var e: float = clampf(elapsed / IMPACT_SECONDS, 0.0, 1.0)
		knock = 1.0 - (1.0 - e) * (1.0 - e)
		lean = LEAN_PIXELS * side
		sink = 1.0
	else:
		lean = _sway(elapsed) * side
	var knock_px := Vector2(push.x * KNOCK_PIXELS * knock, push.y * KNOCK_PIXELS * 0.5 * knock)
	var offset := Vector2(floorf(knock_px.x + 0.5), floorf(knock_px.y + 0.5) + floorf(sink + 0.5) - rise)
	return {"phase": phase, "offset": offset, "lean": int(floorf(lean + 0.5))}


## The reeling sway (px, before the side's sign): from the impact's full lean it swings across and back.
static func _sway(elapsed: float) -> float:
	var t: float = maxf(0.0, elapsed - IMPACT_SECONDS)
	return SWAY_PIXELS * cos(TAU * SWAY_HZ * t) + (LEAN_PIXELS - SWAY_PIXELS) * exp(-t * 4.0)


## `source` with each row moved along x by `lean` px scaled by its height above the feet row `feet_y` (the feet stay,
## the top moves the full `lean`). Same size; pixels pushed past an edge are dropped. RGBA8.
static func leaned(source: Image, lean: int, feet_y: int) -> Image:
	var image: Image = source.duplicate()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if lean == 0:
		return image
	var out := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	var width: int = image.get_width()
	for y: int in image.get_height():
		var shift: int = floori(lean * float(maxi(0, feet_y - 1 - y)) / maxf(1.0, feet_y - 1) + 0.5) if lean > 0 \
				else -floori(-lean * float(maxi(0, feet_y - 1 - y)) / maxf(1.0, feet_y - 1) + 0.5)
		for x: int in width:
			var to: int = x + shift
			if to >= 0 and to < width:
				out.set_pixel(to, y, image.get_pixel(x, y))
	return out
