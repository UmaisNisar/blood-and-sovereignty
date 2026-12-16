class_name FeedMotes
extends Node2D
## Feeding's in-world feedback (M14 plan §4B F4; Q-37 "mature but restrained": a brief blood flash, no gore,
## nothing left on the ground). Code-drawn palette pixels, like HitSparks (Art Bible §8.3: particles at 1×):
## - **The bite:** BITE_FLECKS motes flick a few px out of the target's neck and are gone within BITE_SECONDS.
## - **The drink:** while it streams, a mote leaves the target's neck every EMIT_SECONDS and is drawn along a
##   shallow arc into Adrian's chest over TRAVEL_SECONDS, where it vanishes.
## - **The gain** (`gather`, when the drink finishes): GATHER_COUNT motes start on a ring around his chest and
##   converge into it over GATHER_SECONDS: the Health he took (since §4C G3 there is no Blood meter).
## - **The restore pulse** (`pulse`, with the gain; M14 §4D H5): once the gain's motes have arrived, PULSE_COUNT
##   motes burst out of his chest on a ring squashed to the ground plane, to PULSE_RADIUS px over PULSE_SECONDS:
##   the Health he took, seen on him as the HUD's heart and bar pulse too.
## Each mote is one whole pixel (floor(v + 0.5)) of Crimson 4 or Crimson 5, never scaled, faded or blended. The
## node is top-level, so it draws in global coordinates whatever it is a child of; it follows the source and the
## sink as they move and frees itself once the feed has ended (stop_stream) and the last mote has gone. Game time, so hit-stop and
## a pause freeze it like everything else.

## Above the actors (as HitSparks).
const Z_INDEX := 100
## Palette (Art Bible §3): Crimson 4 and Crimson 5.
const COLOURS: Array[Color] = [Color("#B8293D"), Color("#E04A5A")]
## The target's neck above its feet, and Adrian's chest above his sprite's origin (32 px figures).
const NECK := Vector2(0.0, -22.0)
const CHEST := Vector2(0.0, -18.0)
const BITE_FLECKS := 4
const BITE_SECONDS := 0.12
const BITE_DISTANCE := 4.0
const EMIT_SECONDS := 0.05
const TRAVEL_SECONDS := 0.18
## The drawn-in arc's bulge, in px, to one side of the straight line.
const ARC := 3.0
const GATHER_COUNT := 8
const GATHER_RADIUS := 11.0
const GATHER_SECONDS := 0.22
const PULSE_COUNT := 12
const PULSE_RADIUS := 13.0
const PULSE_SECONDS := 0.2
## The pulse ring's y over x.
const PULSE_FLATTEN := 0.6

var _source: Node2D = null
var _sink: Node2D = null
var _streaming: bool = false
## Set by stop_stream (the feed ended): from then on the node frees itself once the last mote has gone.
var _released: bool = false
var _since_emit: float = 0.0
var _emitted: int = 0
var _age: float = 0.0
## One entry per mote: its start (global), its fixed end (global; unused when it ends in the sink), whether it
## ends in the sink, when it was born, how long it lives, its arc's side and its colour.
var _from: PackedVector2Array = PackedVector2Array()
var _to: PackedVector2Array = PackedVector2Array()
var _into_sink: Array[bool] = []
var _outward: Array[bool] = []
var _born: PackedFloat32Array = PackedFloat32Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _side: PackedFloat32Array = PackedFloat32Array()
var _colour: PackedInt32Array = PackedInt32Array()


## A motes node under `parent`, from `source`'s neck (the target, at its feet) into `sink`'s chest (Adrian's
## sprite, whose origin is at his feet, drawn in toward the target).
static func attach(parent: Node, source: Node2D, sink: Node2D) -> FeedMotes:
	var motes := FeedMotes.new()
	motes.name = "FeedMotes"
	motes._source = source
	motes._sink = sink
	parent.add_child(motes)
	return motes


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = Z_INDEX
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


## The bite: a few motes flick out of the neck.
func bite() -> void:
	var neck: Vector2 = _neck()
	for i: int in BITE_FLECKS:
		var angle: float = -PI * 0.5 + (float(i) - (BITE_FLECKS - 1) * 0.5) * 0.7
		_add(neck, neck + Vector2.from_angle(angle) * BITE_DISTANCE, false, BITE_SECONDS, 0.0, i % 2)


func start_stream() -> void:
	_streaming = true
	_since_emit = EMIT_SECONDS  # the first mote leaves at once


## Stops emitting for good (the feed ended); motes already on their way still arrive, then the node frees itself.
func stop_stream() -> void:
	_streaming = false
	_released = true


func is_streaming() -> bool:
	return _streaming


## The gain: a ring of motes converging into his chest.
func gather() -> void:
	for i: int in GATHER_COUNT:
		var offset: Vector2 = Vector2.from_angle(TAU * float(i) / GATHER_COUNT) * GATHER_RADIUS
		_add(_chest() + offset, Vector2.ZERO, true, GATHER_SECONDS, 0.0, i % 2)


## The restore pulse: a ring bursting out of his chest as the gain arrives (after GATHER_SECONDS).
func pulse() -> void:
	for i: int in PULSE_COUNT:
		var angle: float = TAU * float(i) / PULSE_COUNT
		var out := Vector2(cos(angle), sin(angle) * PULSE_FLATTEN) * PULSE_RADIUS
		_add(Vector2.ZERO, out, false, PULSE_SECONDS, 0.0, 1 - i % 2, GATHER_SECONDS, true)


## Whether the restore pulse's ring shows now (tests, captures).
func is_pulsing() -> bool:
	for i: int in _born.size():
		var t: float = _age - _born[i]
		if _outward[i] and t >= 0.0 and t < _life[i]:
			return true
	return false


## The motes showing now (not ones still waiting to start).
func live_count() -> int:
	var live: int = 0
	for i: int in _born.size():
		var t: float = _age - _born[i]
		if t >= 0.0 and t < _life[i]:
			live += 1
	return live


## Where each live mote is drawn (global): always whole pixels (tests).
func drawn_positions() -> PackedVector2Array:
	var drawn := PackedVector2Array()
	for i: int in _born.size():
		var t: float = _age - _born[i]
		if t >= 0.0 and t < _life[i]:
			drawn.append(_position_of(i, t))
	return drawn


## How many motes the drink has sent so far (tests).
func emitted() -> int:
	return _emitted


func _process(delta: float) -> void:
	_age += delta
	if _streaming:
		_since_emit += delta
		while _since_emit >= EMIT_SECONDS:
			_since_emit -= EMIT_SECONDS
			_add(_neck(), Vector2.ZERO, true, TRAVEL_SECONDS, ARC if _emitted % 2 == 0 else -ARC, _emitted % 2)
			_emitted += 1
	if _released and live_count() == 0 and not _waiting():
		queue_free()
	queue_redraw()


func _draw() -> void:
	for i: int in _born.size():
		var t: float = _age - _born[i]
		if t >= 0.0 and t < _life[i]:
			draw_rect(Rect2(_position_of(i, t), Vector2.ONE), COLOURS[_colour[i]])


## Whether any mote is still waiting for its delayed start.
func _waiting() -> bool:
	for born: float in _born:
		if born > _age:
			return true
	return false


## A mote; `outward` (the pulse): `from` and `to` are offsets from his chest, followed as he moves; `delay` seconds
## before it shows.
func _add(from: Vector2, to: Vector2, into_sink: bool, life: float, side: float, colour: int,
		delay: float = 0.0, outward: bool = false) -> void:
	_from.append(from)
	_to.append(to)
	_into_sink.append(into_sink)
	_outward.append(outward)
	_born.append(_age + delay)
	_life.append(life)
	_side.append(side)
	_colour.append(colour)


## Mote `i`, `t` seconds after it was born: eased toward its end (fast, then settling in), bulging to its side.
func _position_of(i: int, t: float) -> Vector2:
	var p: float = clampf(t / _life[i], 0.0, 1.0)
	if _outward[i]:
		var ring: Vector2 = _chest() + _from[i].lerp(_to[i], 1.0 - (1.0 - p) * (1.0 - p))
		return (ring + Vector2(0.5, 0.5)).floor()
	var end: Vector2 = _chest() if _into_sink[i] else _to[i]
	var eased: float = p * p * (3.0 - 2.0 * p)
	var line: Vector2 = end - _from[i]
	var normal: Vector2 = line.orthogonal().normalized() if line != Vector2.ZERO else Vector2.ZERO
	var at: Vector2 = _from[i] + line * eased + normal * _side[i] * sin(p * PI)
	return (at + Vector2(0.5, 0.5)).floor()


func _neck() -> Vector2:
	return (_source.global_position if is_instance_valid(_source) else global_position) + NECK


func _chest() -> Vector2:
	return (_sink.global_position if is_instance_valid(_sink) else global_position) + CHEST
