class_name SensesPulse
extends Node2D
## Enhanced Senses' activation (M14 plan §4C G4, agent A2; owner: "a distinctive activation effect", "subtle but
## satisfying", "must not obscure the normal game view"). One node on the Senses rim layer (world coordinates).
## When the player turns Senses on, a ripple runs out from Adrian's feet:
## - **Two dotted rings** of whole palette pixels (Crimson 4 leading, Crimson 3 a few px behind), squashed to the
##   ground plane (FLATTEN), growing from START_RADIUS to the Senses enemy radius over `seconds` with an ease-out.
##   A dot every DOT_SPACING px, so the ring is a sparse 1 px trace, never a band; in its last THIN_FROM of travel
##   every other dot drops out, then the rest (thinning, not alpha: Art Bible §8.3 pixels at 1x).
## - **The reveal follows it:** `reached(at)` says whether the ripple has passed a point. EnhancedSenses gates the
##   world's dimming (the shader's reveal uniforms), the clue rims and the enemy outlines on it, so the sensed world
##   spreads out from Adrian instead of fading in everywhere at once.
## Fires once per activation (`pulsed`); resuming after a menu, a conversation or a door doesn't pulse again.
## Game time, processed while paused like EnhancedSenses (a ripple started as a menu opens finishes).

## The ripple started at `origin` (global feet).
signal pulsed(origin: Vector2)

## Palette (Art Bible §3): Crimson 4 and Crimson 3.
const LEAD := Color("#B8293D")
const TRAIL := Color("#8C1A2B")
const START_RADIUS := 6.0
## The trailing ring sits this many px inside the leading one.
const TRAIL_GAP := 5.0
## y over x of the ring: the ground plane seen from the game's 3/4 view (the Veil's ring is 7 by 3).
const FLATTEN := 0.55
const DOT_SPACING := 3.0
## The fraction of the travel after which the dots thin out.
const THIN_FROM := 0.6
## Above the rims' particles.
const Z_INDEX := 10

## Seconds for the ripple to reach `radius` (`[PROPOSED]`, by eye: a heartbeat long).
var seconds: float = 0.55
## px it reaches: the Senses enemy radius, so the ring ends where outlines stop.
var radius: float = 128.0

var _origin: Vector2 = Vector2.ZERO
var _age: float = 0.0
var _running: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = Z_INDEX
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


## Starts a ripple at `origin` (global feet); one already running restarts there.
func fire(origin: Vector2) -> void:
	_origin = BloodVeilRules.whole_pixels(origin)
	_age = 0.0
	_running = true
	pulsed.emit(_origin)
	queue_redraw()


func is_running() -> bool:
	return _running


func origin() -> Vector2:
	return _origin


## How far the leading ring is (px along x), or INF when no ripple runs (everything revealed).
func current_radius() -> float:
	if not _running:
		return INF
	var p: float = clampf(_age / maxf(seconds, 0.001), 0.0, 1.0)
	return lerpf(START_RADIUS, radius, 1.0 - pow(1.0 - p, 3.0))


## How far through the ripple it is, 0 to 1 (1 when none runs).
func progress() -> float:
	return clampf(_age / maxf(seconds, 0.001), 0.0, 1.0) if _running else 1.0


## How strongly the look shows beyond the ring: 0 for the first half, then up to 1 at the end (the rest of the view
## settles in as the ring finishes, instead of popping).
func outer_reveal() -> float:
	return smoothstep(0.5, 1.0, progress())


## Whether the ripple has passed `at` (global): always true when none runs.
func reached(at: Vector2) -> bool:
	return ground_distance(at) <= current_radius()


## Distance from the origin on the ground plane (y unsquashed by FLATTEN), the ring's own measure.
func ground_distance(at: Vector2) -> float:
	var d: Vector2 = at - _origin
	return Vector2(d.x, d.y / FLATTEN).length()


## The dots drawn now, relative to the node (tests, captures): whole pixels.
func dots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if not _running:
		return out
	var p: float = clampf(_age / maxf(seconds, 0.001), 0.0, 1.0)
	var keep_every: int = 1 if p < THIN_FROM else (2 if p < 0.85 else 4)
	var lead: float = current_radius()
	for ring_radius: float in [lead, lead - TRAIL_GAP]:
		if ring_radius < START_RADIUS:
			continue
		var count: int = maxi(8, floori(TAU * ring_radius / DOT_SPACING))
		for i: int in count:
			if i % keep_every != 0:
				continue
			var angle: float = TAU * float(i) / count
			out.append(BloodVeilRules.whole_pixels(_origin + Vector2(cos(angle), sin(angle) * FLATTEN) * ring_radius))
	return out


func _process(delta: float) -> void:
	if not _running:
		return
	_age += delta
	if _age >= seconds:
		_running = false
	queue_redraw()


func _draw() -> void:
	if not _running:
		return
	var all: Array[Vector2] = dots()
	var lead_count: int = _lead_count()
	for i: int in all.size():
		draw_rect(Rect2(all[i] - global_position, Vector2.ONE), LEAD if i < lead_count else TRAIL)


## How many of dots() belong to the leading ring.
func _lead_count() -> int:
	var p: float = clampf(_age / maxf(seconds, 0.001), 0.0, 1.0)
	var keep_every: int = 1 if p < THIN_FROM else (2 if p < 0.85 else 4)
	var count: int = maxi(8, floori(TAU * current_radius() / DOT_SPACING))
	return ceili(count / float(keep_every))
