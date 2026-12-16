class_name VeilTrail
extends Node2D
## Blood Veil's flowing mist (M14 plan §4C G4, agent A2; owner: "elegant transformation into flowing crimson-black
## mist", "smooth directional movement and reformation", "strong visual feedback"). One per veil, added to the
## location beside the VeilMist puffs and freed once its last mote has gone. Code-drawn palette pixels, like
## FeedMotes (Art Bible §8.3: particles at 1x; whole pixels, never scaled, faded or blended):
## - **The dissolve** (`burst`): BURST_COUNT motes fly a few px out of his body column as he comes apart.
## - **The stream** (`follow`, every travel step): two motes every STREAM_SPACING px of the path, on two strands
##   that weave round the middle of his body (a sine of the distance travelled, RIBBON_*), each drifting back
##   against the travel and rising a little before it winks out, so the mist flows behind him as a ribbon instead
##   of being stamped. Night 3-4 (dark mist that still reads on a night floor; Night 1-2 vanished on Stone 1 in
##   the first capture) with a Crimson 3 vein and a rare Crimson 4 spark, in a fixed pattern (no random numbers:
##   the same veil always looks the same).
## - **The reform** (`gather`, as the reform frames begin): GATHER_COUNT motes start on a ring around where he
##   reforms and converge into his chest over the rest of the travel and a moment more (GATHER_OVERRUN): the mist
##   pulling back into a body as it takes shape.
## Game time, so hit-stop and a pause freeze it like everything else.

## Palette (Art Bible §3): Night 3, Night 4, Crimson 3, Crimson 4.
const COLOURS: Array[Color] = [Color("#1E2A44"), Color("#2B3B5C"), Color("#8C1A2B"), Color("#B8293D")]
## The colour of the n-th stream mote: black mist, a crimson vein, a rare spark.
const STREAM_PATTERN: Array[int] = [0, 1, 0, 2, 1, 0, 1, 2, 0, 3, 1, 0]
## Above the actors (as HitSparks and FeedMotes).
const Z_INDEX := 100
## His body column above the feet: the mist spans it.
const BODY_LOW := 3.0
const BODY_HIGH := 24.0
const CHEST := Vector2(0.0, -16.0)
const STREAM_SPACING := 1.5
## The ribbon: its middle above the feet, how far each strand swings from it, and the swing per px travelled.
const RIBBON_MID := 12.0
const RIBBON_SWING := 6.0
const RIBBON_WAVE := 0.22
const STREAM_LIFE := 0.34
## How far a stream mote drifts back against the travel, and up, over its life.
const DRIFT_BACK := 5.0
const DRIFT_UP := 4.0
const BURST_COUNT := 10
const BURST_DISTANCE := 7.0
const BURST_LIFE := 0.2
const GATHER_COUNT := 12
const GATHER_RADIUS := Vector2(12.0, 8.0)
## Seconds the reform's motes outlast the travel, landing just after he has re-formed.
const GATHER_OVERRUN := 0.05

var _age: float = 0.0
var _last: Vector2 = Vector2.INF
var _direction: Vector2 = Vector2.RIGHT
var _emitted: int = 0
var _travelled: float = 0.0
var _released: bool = false
var _from: PackedVector2Array = PackedVector2Array()
var _to: PackedVector2Array = PackedVector2Array()
var _born: PackedFloat32Array = PackedFloat32Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _colour: PackedInt32Array = PackedInt32Array()


## A trail under `parent` (the location).
static func spawn(parent: Node) -> VeilTrail:
	var made := VeilTrail.new()
	made.name = "VeilTrail"
	parent.add_child(made)
	return made


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = Z_INDEX
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


## He comes apart at `feet` (global), heading `direction`.
func burst(feet: Vector2, direction: Vector2) -> void:
	_direction = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	_last = feet
	for i: int in BURST_COUNT:
		var angle: float = TAU * float(i) / BURST_COUNT + 0.3
		var start: Vector2 = feet + Vector2(0.0, -lerpf(BODY_LOW, BODY_HIGH, float(i % 5) / 4.0))
		_add(start, start + Vector2.from_angle(angle) * BURST_DISTANCE, BURST_LIFE, 0 if i % 3 else 2)


## His mist has reached `feet` (global): a mote every STREAM_SPACING px since the last call.
func follow(feet: Vector2) -> void:
	if not _last.is_finite():
		_last = feet
		return
	var step: Vector2 = feet - _last
	if step.length() < STREAM_SPACING:
		return
	_direction = step.normalized()
	var count: int = floori(step.length() / STREAM_SPACING)
	for i: int in count:
		var at: Vector2 = _last + _direction * STREAM_SPACING * float(i + 1)
		_travelled += STREAM_SPACING
		for strand: float in [1.0, -1.0]:
			var height: float = RIBBON_MID + strand * RIBBON_SWING * sin(_travelled * RIBBON_WAVE)
			# A fixed scatter of up to 1 px across and 2 px up or down, so the strands fray like mist, not a graph.
			var fray := Vector2(float((_emitted * 3) % 3 - 1), float((_emitted * 7) % 5 - 2))
			var start: Vector2 = at + Vector2(0.0, -clampf(height, BODY_LOW, BODY_HIGH)) + fray
			var end: Vector2 = start - _direction * DRIFT_BACK + Vector2(0.0, -DRIFT_UP)
			var life: float = STREAM_LIFE * (0.6 + 0.4 * float(_emitted % 4) / 3.0)
			_add(start, end, life, STREAM_PATTERN[_emitted % STREAM_PATTERN.size()])
			_emitted += 1
	_last += _direction * STREAM_SPACING * float(count)


## The mist pulls back into his body at `feet` (global), arriving `seconds` from now.
func gather(feet: Vector2, seconds: float) -> void:
	var chest: Vector2 = feet + CHEST
	for i: int in GATHER_COUNT:
		var angle: float = TAU * float(i) / GATHER_COUNT
		var start: Vector2 = chest + Vector2(cos(angle) * GATHER_RADIUS.x, sin(angle) * GATHER_RADIUS.y)
		_add(start, chest, maxf(seconds, 0.05), 2 if i % 4 == 0 else (i % 2))


## No more motes come: it frees itself once the last has gone.
func release() -> void:
	_released = true


## The motes showing now.
func live_count() -> int:
	var live: int = 0
	for i: int in _born.size():
		if _age - _born[i] < _life[i]:
			live += 1
	return live


## Where each live mote is drawn (global): always whole pixels (tests).
func drawn_positions() -> PackedVector2Array:
	var drawn := PackedVector2Array()
	for i: int in _born.size():
		var t: float = _age - _born[i]
		if t < _life[i]:
			drawn.append(_position_of(i, t))
	return drawn


## The palette indices (COLOURS) of the live motes (tests).
func live_colours() -> PackedInt32Array:
	var out := PackedInt32Array()
	for i: int in _born.size():
		if _age - _born[i] < _life[i]:
			out.append(_colour[i])
	return out


func _process(delta: float) -> void:
	_age += delta
	if _released and live_count() == 0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for i: int in _born.size():
		var t: float = _age - _born[i]
		if t < _life[i]:
			draw_rect(Rect2(_position_of(i, t), Vector2.ONE), COLOURS[_colour[i]])


func _add(from: Vector2, to: Vector2, life: float, colour: int) -> void:
	_from.append(from)
	_to.append(to)
	_born.append(_age)
	_life.append(life)
	_colour.append(colour)


## Mote `i`, `t` seconds after it was born: eased out toward its end, on a whole pixel.
func _position_of(i: int, t: float) -> Vector2:
	var p: float = clampf(t / _life[i], 0.0, 1.0)
	var eased: float = 1.0 - (1.0 - p) * (1.0 - p)
	return BloodVeilRules.whole_pixels(_from[i].lerp(_to[i], eased))
