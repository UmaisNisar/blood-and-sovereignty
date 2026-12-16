class_name SensesFootprints
extends SensesMark
## Footprints only Enhanced Senses shows (M14 §4G F1; owner brief §4 "footprints and disturbances"): someone's
## steps along a path, which way they went, and how fresh they are. A SensesMark: shown only with Senses on, near
## enough (`radius`) and with every condition met; see that base for the shared rules.
##
## - `points` is the walk, in this node's space, in walking order. A print is laid every `stride` px, alternating
##   left and right of the path by GAIT px: each print a 2×1 heel and a 1 px toe ahead of it along the walk, so the
##   direction reads without colour.
## - **Freshness:** the newest prints (toward the end of the walk) are Bone 2; older ones fade to Bone 1, and with
##   `fading` the oldest third to Stone 4. A cold trail is shorter and dimmer, never a number.
## Restrained, deterministic, whole pixels.

const BONE_2 := Color("#E8DCC4")
const BONE_1 := Color("#B9AE98")
const STONE_4 := Color("#858A94")
## px either side of the path.
const GAIT := 2.0

## The walk, in this node's space, in walking order (at least two points).
@export var points: PackedVector2Array = PackedVector2Array():
	set(value):
		points = value
		_prints.clear()
## px between prints along the walk.
@export_range(3.0, 32.0, 1.0) var stride: float = 7.0:
	set(value):
		stride = value
		_prints.clear()
## The oldest prints fade to Stone 4 (an older trail).
@export var fading: bool = true

var _prints: Array[Array] = []


func _marks(_time_now: float) -> Array[Array]:
	if _prints.is_empty():
		_prints = build_prints(points, stride, fading)
	return _prints


## The prints along `path` every `step` px: [Rect2, Color] pairs, oldest first.
static func build_prints(path: PackedVector2Array, step: float, fade: bool) -> Array[Array]:
	var made: Array[Array] = []
	if path.size() < 2 or step <= 0.0:
		return made
	var placed: Array[Array] = []  # [at, direction, side]
	var index: int = 0
	var carried: float = 0.0
	for i: int in path.size() - 1:
		var from: Vector2 = path[i]
		var to: Vector2 = path[i + 1]
		var length: float = from.distance_to(to)
		if length <= 0.0:
			continue
		var direction: Vector2 = (to - from) / length
		var at: float = 0.0 if i == 0 else step - carried
		while at <= length:
			placed.append([from + direction * at, direction, 1.0 if index % 2 == 0 else -1.0])
			index += 1
			at += step
		carried = length - (at - step)
	var count: int = placed.size()
	for k: int in count:
		var entry: Array = placed[k]
		var direction: Vector2 = entry[1]
		var heel: Vector2 = SensesMark.px((entry[0] as Vector2) + direction.orthogonal() * GAIT * float(entry[2]))
		var age: float = 1.0 - float(k) / maxf(1.0, float(count - 1))  # 1 the oldest, 0 the newest
		var colour: Color = BONE_2 if age < 0.4 else (STONE_4 if fade and age > 0.67 else BONE_1)
		var across: Vector2 = Vector2(1, 0) if absf(direction.y) > absf(direction.x) else Vector2(0, 1)
		made.append([Rect2(heel, Vector2.ONE), colour])
		made.append([Rect2(heel + across, Vector2.ONE), colour])
		made.append([Rect2(SensesMark.px(heel + direction * 2.0), Vector2.ONE), colour])
	return made
