class_name SensesDisturbance
extends SensesMark
## Something was disturbed here (M14 §4G F1; owner brief §4 "footprints and disturbances"): a scuffle's scrapes on the
## floor, a latch or lock that was forced, or an item dropped where it doesn't belong. A SensesMark: shown only with
## Senses on, near enough and with every condition met.
##
## `style`:
## - **SCUFF:** scrape marks on the floor at this node: SCUFF_MARKS short parallel streaks along `along` (the way the
##   struggle went), Bone 1 with a Bone 2 head. No rim.
## - **FORCED:** pry marks: a jagged 1 px Bone 3 scratch at this node (place it on the latch or the lock), and the
##   parent's sprite rimmed in the DISTURBANCE colour (pale), so the forced door or shutter reads.
## - **DROPPED:** the parent (the dropped item's Prop or Sprite2D) rimmed in the DISTURBANCE colour, and a 1 px glint
##   blinking above it. Put the item in the world yourself; this only marks it.
## Deterministic, whole pixels, nothing over a character.

enum Style { SCUFF, FORCED, DROPPED }

const BONE_1 := Color("#B9AE98")
const BONE_2 := Color("#E8DCC4")
const BONE_3 := Color("#F6F0E2")
const SCUFF_MARKS := 4
const SCUFF_LENGTH := 5
## The DROPPED glint: px above this node, and its blink.
const GLINT_LIFT := 10.0
const GLINT_PERIOD := 1.2
## A jagged pry scratch: whole-pixel steps from this node.
const PRY: Array[Vector2] = [
	Vector2(-3, -1), Vector2(-2, 0), Vector2(-1, -1), Vector2(0, 0), Vector2(1, -1), Vector2(2, 0), Vector2(3, 1),
	Vector2(-1, 1), Vector2(1, 1),
]

@export var style: Style = Style.SCUFF
## SCUFF: the way the scrapes run (any length; ZERO: across the screen).
@export var along: Vector2 = Vector2.RIGHT


func _marks(time_now: float) -> Array[Array]:
	var made: Array[Array] = []
	match style:
		Style.SCUFF:
			var way: Vector2 = along.normalized() if along != Vector2.ZERO else Vector2.RIGHT
			var across: Vector2 = way.orthogonal()
			for m: int in SCUFF_MARKS:
				var start: Vector2 = across * (float(m) * 2.0 - float(SCUFF_MARKS - 1)) + way * float((m * 3) % 4 - 2)
				for step: int in SCUFF_LENGTH:
					var colour: Color = BONE_2 if step == SCUFF_LENGTH - 1 else BONE_1
					made.append([Rect2(SensesMark.px(start + way * float(step)), Vector2.ONE), colour])
		Style.FORCED:
			for at: Vector2 in PRY:
				made.append([Rect2(at, Vector2.ONE), BONE_3])
		Style.DROPPED:
			if fmod(time_now, GLINT_PERIOD) < GLINT_PERIOD * 0.6:
				made.append([Rect2(Vector2(0, -GLINT_LIFT), Vector2.ONE), BONE_3])
				made.append([Rect2(Vector2(0, -GLINT_LIFT - 2.0), Vector2.ONE), BONE_2])
	return made


func _rim_kind() -> int:
	return -1 if style == Style.SCUFF else SensesRim.Kind.DISTURBANCE
