class_name BetrayalRules
extends RefCounted
## Pure: whether a recruit betrays at dawn (GDD §10.3, TDD §10; M10 plan E7; Q-60). Reads only its arguments.
##
## Only a DEFECTOR, recruited or active, already `warned` (wavering at the previous dawn: the warning sign
## comes a dawn first, lead decision W3), whose `betrayal_conditions` are non-empty and all hold. A HUMAN never
## betrays, whatever its data says; no conditions never betrays (all_met of nothing would be met); low
## loyalty alone is never enough (the content lint requires another condition). No randomness.

const CAN_BETRAY: Array[StringName] = [RecruitState.RECRUITED, RecruitState.ACTIVE]


static func betrays(recruit: RecruitData, state: StringName, warned: bool, view: WorldView) -> bool:
	if not warned or recruit == null or recruit.kind != RecruitData.Kind.DEFECTOR or not CAN_BETRAY.has(state):
		return false
	if recruit.betrayal_conditions.is_empty():
		return false
	return ConditionEvaluator.all_met(recruit.betrayal_conditions, view)
