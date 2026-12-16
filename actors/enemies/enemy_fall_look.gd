class_name EnemyFallLook
extends RefCounted
## How an enemy goes down (M14 §4G F1; owner brief §4: "enemy recoil, stagger, loss of balance, recovery and death
## reactions", "clear differentiation between ordinary hits, stagger, incapacitation and death"). Two different falls,
## pure and table-tested; EnemyVisuals puts them on the sprite from the moment it is defeated:
##
## - **Killed in a fight (DEATH):** the killing blow throws him back along it. He reels with his upper body flung
##   the blow's way (THROW_PIXELS, a row shear, as the stagger leans), his legs go (BUCKLE), and he drops flat with
##   his head along the blow, knocked SLIDE_PIXELS on along it, and lands with a 1 px bounce (`landed` turns true on
##   the landing frame, for a dust puff and the fall's sound). Then he lies still.
## - **Drained by a feed (DRAIN):** no blow, no throw. Released from the embrace he sags where he stood: knees first
##   (SAG_PIXELS), a slow fold forward toward Adrian, and down with his head toward Adrian. He lies drained of colour
##   (drained_image: the pale DRAIN_RAMP; QA S3) and senseless, a 1 px breath every BREATH_PERIOD: out of the fight, not
##   dead. Silent, as the takedown is (M14 G8).
##
## Every offset is whole pixels (`floor(v + 0.5)`); the lean is in px at the top row (EnemyStaggerLook.leaned).
## Restrained (Q-37): no blood, nothing left on the ground.

enum Kind { DEATH, DRAIN }
enum Stage { REEL, BUCKLE, DOWN }

const DEATH_REEL := 0.1
const DEATH_BUCKLE := 0.1
const DRAIN_SAG := 0.22
const DRAIN_FOLD := 0.2
const THROW_PIXELS := 5
const BUCKLE_PIXELS := 3
const SLIDE_PIXELS := 3
const SAG_PIXELS := 3
const FOLD_LEAN := 3
## The landing bounce: up this many px for BOUNCE_SECONDS after the drop.
const BOUNCE_SECONDS := 0.06
## The drained body's breath: a 1 px rise for BREATH_SECONDS every BREATH_PERIOD.
const BREATH_PERIOD := 2.2
const BREATH_SECONDS := 0.5
## Stone 5 (Art Bible §3), FeedingEmbrace's pallor during the drink.
const DRAINED := Color("#B4B8BF")
## QA S3 (the drained body didn't read as pale at 1×: a Stone 5 multiply only darkened it): the drained body is drawn
## in this pale ramp instead, every coloured pixel taken to the step of its brightness lifted by DRAIN_LIFT, the Night 1
## outline kept. Palette colours only (Art Bible §3: Stone 2–5, Bone 2), drained of colour, no blood (Q-37).
const DRAIN_RAMP: Array[Color] = [Color("#3F424C"), Color("#5C606B"), Color("#858A94"), Color("#B4B8BF"),
		Color("#E8DCC4")]
const DRAIN_LIFT := 1
const OUTLINE := Color("#0B0E1A")


## `source` with every opaque pixel but the outline moved onto DRAIN_RAMP by its brightness, lifted DRAIN_LIFT steps.
## Same size, RGBA8; transparent pixels stay transparent.
static func drained_image(source: Image) -> Image:
	var image: Image = source.duplicate()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a < 0.5 or pixel.is_equal_approx(OUTLINE):
				continue
			var light: float = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b
			var step: int = clampi(floori(light * DRAIN_RAMP.size()) + DRAIN_LIFT, 0, DRAIN_RAMP.size() - 1)
			image.set_pixel(x, y, DRAIN_RAMP[step])
	return image


## Seconds from the defeat until he lies on the ground.
static func fall_seconds(kind: Kind) -> float:
	return DEATH_REEL + DEATH_BUCKLE if kind == Kind.DEATH else DRAIN_SAG + DRAIN_FOLD


## The fall `elapsed` seconds after the defeat. `toward` is screen space: the killing blow's direction (DEATH), or
## from the body toward Adrian (DRAIN); ZERO falls back on `facing`'s back (DEATH) or front (DRAIN).
## Returns {stage: Stage, offset: Vector2 (whole px, added to the figure), lean: int (px at the top row, + right),
## lying: bool (the lying figure shows), head_right: bool (a lying head points right), landed: bool (the landing
## frame or after)}.
static func pose(kind: Kind, elapsed: float, toward: Vector2, facing: Vector2) -> Dictionary:
	var way: Vector2 = toward.normalized() if toward != Vector2.ZERO else Vector2.ZERO
	if way == Vector2.ZERO:
		way = (-facing if kind == Kind.DEATH else facing).normalized()
	if way == Vector2.ZERO:
		way = Vector2.LEFT if kind == Kind.DEATH else Vector2.RIGHT
	var side: float = signf(way.x) if absf(way.x) > 0.01 else (1.0 if facing.x < 0.0 else -1.0)
	var head_right: bool = side > 0.0
	if kind == Kind.DEATH:
		return _death(elapsed, way, side, head_right)
	return _drain(elapsed, side, head_right)


static func _death(elapsed: float, way: Vector2, side: float, head_right: bool) -> Dictionary:
	var stage: Stage = Stage.DOWN
	var lean: float = 0.0
	var sink: float = 0.0
	var slide: float = 1.0
	var bounce: float = 0.0
	if elapsed < DEATH_REEL:
		stage = Stage.REEL
		var e: float = elapsed / DEATH_REEL
		lean = THROW_PIXELS * (1.0 - (1.0 - e) * (1.0 - e)) * side
		slide = e * 0.5
	elif elapsed < DEATH_REEL + DEATH_BUCKLE:
		stage = Stage.BUCKLE
		var b: float = (elapsed - DEATH_REEL) / DEATH_BUCKLE
		lean = THROW_PIXELS * side
		sink = BUCKLE_PIXELS * b
		slide = 0.5 + 0.4 * b
	else:
		bounce = 1.0 if elapsed - DEATH_REEL - DEATH_BUCKLE < BOUNCE_SECONDS else 0.0
	var slid: Vector2 = Vector2(way.x * SLIDE_PIXELS * slide, way.y * SLIDE_PIXELS * 0.5 * slide)
	var offset := Vector2(floorf(slid.x + 0.5), floorf(slid.y + 0.5) + floorf(sink + 0.5) - bounce)
	return {"stage": stage, "offset": offset, "lean": int(floorf(lean + 0.5)), "lying": stage == Stage.DOWN,
			"head_right": head_right, "landed": stage == Stage.DOWN}


static func _drain(elapsed: float, side: float, head_right: bool) -> Dictionary:
	var stage: Stage = Stage.DOWN
	var lean: float = 0.0
	var sink: float = 0.0
	var breath: float = 0.0
	if elapsed < DRAIN_SAG:
		stage = Stage.REEL
		var s: float = elapsed / DRAIN_SAG
		sink = SAG_PIXELS * s * s
	elif elapsed < DRAIN_SAG + DRAIN_FOLD:
		stage = Stage.BUCKLE
		var f: float = (elapsed - DRAIN_SAG) / DRAIN_FOLD
		sink = SAG_PIXELS
		lean = FOLD_LEAN * f * side
	else:
		var since: float = elapsed - DRAIN_SAG - DRAIN_FOLD
		breath = 1.0 if fmod(since, BREATH_PERIOD) >= BREATH_PERIOD - BREATH_SECONDS else 0.0
	var offset := Vector2(0.0, floorf(sink + 0.5) - breath)
	return {"stage": stage, "offset": offset, "lean": int(floorf(lean + 0.5)), "lying": stage == Stage.DOWN,
			"head_right": head_right, "landed": stage == Stage.DOWN}
