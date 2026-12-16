class_name SensesLead
extends SensesMark
## "This bears on a lead you are following" (M14 §4G F1; owner brief §4 "relevant investigative leads", §7 "Enhanced
## Senses helps discover investigative leads"). A SensesMark on an object or a spot: it shows **only while
## `lead_quest` is active** (a quest the player already has: a lead begun from a rumour, `QuestData.kind` LEAD, or a
## story quest), on top of its own `conditions`. So it never points at anything Adrian hasn't been told to look for
## (Q-51), and it stops once the lead is done.
##
## While it shows: the parent's sprites are rimmed in the LEAD colour (Bone 3 toward Crimson 5) and a 5 px diamond pip
## (Bone 3 edge, Crimson 5 heart) floats above it, bobbing a pixel. Its sensed hook (`sensed_consequence`, once) is how
## sensing it can move the lead on: author that consequence with the lead (F4's content).

const BONE_3 := Color("#F6F0E2")
const CRIMSON_5 := Color("#E04A5A")
const NIGHT_1 := Color("#0B0E1A")
## The diamond's edge and heart, from its centre.
const EDGE: Array[Vector2] = [Vector2(0, -2), Vector2(1, -1), Vector2(2, 0), Vector2(1, 1), Vector2(0, 2),
		Vector2(-1, 1), Vector2(-2, 0), Vector2(-1, -1)]
const HEART: Array[Vector2] = [Vector2(0, -1), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)]
const BOB_PERIOD := 1.2

## The lead (or quest) this bears on: shown only while its status is active.
@export var lead_quest: StringName = &""
## The pip's lift above this node's origin.
@export var pip_lift: float = 28.0

var _lead_condition: ConditionData = null


func all_conditions() -> Array[ConditionData]:
	var all: Array[ConditionData] = conditions.duplicate()
	all.append(lead_condition())
	return all


## The condition a lead adds: `lead_quest` active. With no quest named it can never hold, so a misplaced mark shows
## nothing rather than everything.
func lead_condition() -> ConditionData:
	if _lead_condition == null or _lead_condition.subject != lead_quest:
		_lead_condition = ConditionData.new()
		_lead_condition.type = ConditionData.Type.QUEST_STATUS_IN
		_lead_condition.subject = lead_quest if lead_quest != &"" else &"quest_none"
		var active: Array[StringName] = [QuestStatus.ACTIVE]
		_lead_condition.values = active
	return _lead_condition


func _marks(time_now: float) -> Array[Array]:
	var made: Array[Array] = []
	var bob: float = 1.0 if fmod(time_now, BOB_PERIOD) >= BOB_PERIOD * 0.5 else 0.0
	var centre := Vector2(0.0, -pip_lift - bob)
	for at: Vector2 in EDGE:
		made.append([Rect2(SensesMark.px(centre + at + Vector2(0, 1)), Vector2.ONE), NIGHT_1])
	for at: Vector2 in EDGE:
		made.append([Rect2(SensesMark.px(centre + at), Vector2.ONE), BONE_3])
	for at: Vector2 in HEART:
		made.append([Rect2(SensesMark.px(centre + at), Vector2.ONE), CRIMSON_5])
	return made


func _rim_kind() -> int:
	return SensesRim.Kind.LEAD
