class_name ImpactBurst
extends Node2D
## The bigger hits' own marks (M14 §4G F1; owner brief §4: "distinct attack animations and impact effects", "clear
## differentiation between ordinary hits, stagger, incapacitation and death"). Code-drawn whole palette pixels, like
## HitSparks and ClawImpact (Art Bible §8.3: particles at 1×, no bloom, no blur). CombatFeedback spawns one by the
## hit's `DamageInfo.outcome`; an ordinary hit and a heavy one keep the M14 F9 rake and sparks alone.
##
## - **STAGGER** (his guard breaks): a broken ring of RING_DASHES short dashes bursting out from the struck point to
##   RING_RADIUS (past the body, so the white hit flash never hides it), squashed to the ground plane, Crimson 5 then
##   Crimson 4. Reads as "something gave".
## - **KILL** (the last blow): four streaks flung out along and across the blow (the longest along it, away from
##   Adrian) to KILL_REACH, Crimson 5 then Crimson 3, around a 2×2 Bone 3 core for the first frames.
## - **DUST** (a body landing after a death, EnemyFallLook): a low puff of Stone 4 pixels either side of the body,
##   drifting out and gone. The drained fall makes none: it sinks.
## - **EVADE** (a blow passing through Blood Veil's mist, BloodVeil): the mist parts around it, EVADE_MOTES motes a
##   side flung out at right angles to the blow and drifting along it, Crimson 5 then Crimson 3: the defensive window
##   seen working.
## - **BREAK** (a feed torn off by a blow, FeedingEmbrace): the drawn-in stream snaps: two short broken strands of
##   Crimson 4 then Crimson 3 motes whip away from the bite along `direction` (from Adrian toward the victim) and are
##   gone. The victim jolts free and Adrian's figure snaps back with it.
##
## Restrained (Q-37): nothing stays on the ground; everything is gone within LIFE. Unshaded so it reads in a dark
## room; game time, so hit-stop holds it.

enum Kind { STAGGER, KILL, DUST, EVADE, BREAK }

const LIFE: Dictionary[Kind, float] = {
	Kind.STAGGER: 0.2, Kind.KILL: 0.26, Kind.DUST: 0.3, Kind.EVADE: 0.24, Kind.BREAK: 0.22,
}
## Seconds the bright first colour shows before the second.
const FLASH_SECONDS := 0.06
const RING_DASHES := 10
const RING_RADIUS := 15.0
const RING_FLATTEN := 0.7
const DASH_LENGTH := 3
const KILL_REACH := 18.0
const DUST_SPREAD := 9.0
const EVADE_MOTES := 4
const EVADE_SPREAD := 9.0
const Z_INDEX := 100
## Palette (Art Bible §3): Bone 3, Crimson 4, Crimson 5, Crimson 3, Stone 4.
const BONE_3 := Color("#F6F0E2")
const CRIMSON_4 := Color("#B8293D")
const CRIMSON_5 := Color("#E04A5A")
const CRIMSON_3 := Color("#8C1A2B")
const STONE_4 := Color("#858A94")

var kind: Kind = Kind.STAGGER
var direction: Vector2 = Vector2.RIGHT
var _age: float = 0.0


## A burst of `burst_kind` at `at` (global) for a blow along `blow` (unit; ZERO: from the left).
static func spawn(parent: Node, at: Vector2, blow: Vector2, burst_kind: Kind) -> ImpactBurst:
	var made := ImpactBurst.new()
	made.name = "ImpactBurst"
	made.kind = burst_kind
	made.direction = blow.normalized() if blow != Vector2.ZERO else Vector2.RIGHT
	parent.add_child(made)
	made.global_position = PixelCamera.px(at)
	return made


func _ready() -> void:
	z_index = Z_INDEX
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE[kind]:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _age >= LIFE[kind]:
		return
	var colour: Color = colour_at(_age)
	for at: Vector2 in pixels(_age):
		draw_rect(Rect2(at, Vector2.ONE), colour)
	if kind == Kind.KILL and _age < FLASH_SECONDS:
		draw_rect(Rect2(Vector2(-1, -1), Vector2(2, 2)), BONE_3)


## The colour `age` seconds in.
func colour_at(age: float) -> Color:
	match kind:
		Kind.STAGGER:
			return CRIMSON_5 if age < FLASH_SECONDS else CRIMSON_4
		Kind.BREAK:
			return CRIMSON_4 if age < FLASH_SECONDS else CRIMSON_3
		Kind.KILL, Kind.EVADE:
			return CRIMSON_5 if age < FLASH_SECONDS else CRIMSON_3
	return STONE_4


## The pixels drawn `age` seconds in, relative to the node: whole pixels, no repeats (tests).
func pixels(age: float) -> PackedVector2Array:
	var t: float = clampf(age / LIFE[kind], 0.0, 1.0)
	var out := 1.0 - (1.0 - t) * (1.0 - t)  # fast out, slowing
	var drawn := PackedVector2Array()
	match kind:
		Kind.STAGGER:
			for i: int in RING_DASHES:
				var way := Vector2.from_angle(TAU * float(i) / RING_DASHES + 0.2)
				way.y *= RING_FLATTEN
				for step: int in DASH_LENGTH:
					_add(drawn, way * (RING_RADIUS * out + float(step) - 1.0))
		Kind.KILL:
			var lines: Array[Array] = [[direction, 1.0], [-direction, 0.45], [direction.orthogonal(), 0.6],
					[-direction.orthogonal(), 0.6]]
			for line: Array in lines:
				var way: Vector2 = line[0]
				var reach: float = KILL_REACH * float(line[1])
				var head: float = reach * out
				var tail: float = maxf(2.0, head - 5.0)
				var at: float = tail
				while at <= head:
					_add(drawn, way * at)
					at += 1.0
		Kind.DUST:
			for i: int in 6:
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var row: float = float(floori(i / 2.0))
				_add(drawn, Vector2(side * (3.0 + DUST_SPREAD * out * (0.6 + 0.2 * row)), -row * 0.8 - out))
		Kind.EVADE:
			var across: Vector2 = direction.orthogonal()
			for i: int in EVADE_MOTES * 2:
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var rank: float = float(floori(i / 2.0))
				var spread: float = (2.0 + EVADE_SPREAD * out) * (1.0 - 0.18 * rank)
				_add(drawn, across * side * spread + direction * (rank * 2.0 - 3.0 + 4.0 * out) + Vector2(0.0, -rank))
		Kind.BREAK:
			var across: Vector2 = direction.orthogonal()
			for strand: float in [-1.0, 1.0]:
				var root: Vector2 = across * strand * 2.0 + direction * (2.0 + 7.0 * out)
				for k: int in 3:
					_add(drawn, root + direction * float(k) + across * strand * float(k) * 0.6 + Vector2(0.0, out * 2.0))
	return drawn


static func _add(into: PackedVector2Array, at: Vector2) -> void:
	var pixel := Vector2(floorf(at.x + 0.5), floorf(at.y + 0.5))
	if not into.has(pixel):
		into.append(pixel)
