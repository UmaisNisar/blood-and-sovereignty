class_name TurningRules
extends RefCounted
## Pure: whether a recruit can be turned now, and how an authored turning ends (GDD §10.5, TDD §10; M10 plan
## E6; Q-09, Q-10, Q-21). Reads only its arguments.
##
## Turning needs, in this order: a HUMAN who can be turned, recruited, whose turning never failed, who gave
## informed consent, at dusk, at the HQ, with the HQ's Blood reserve at least the cost. The result is
## authored: any `turning_fails_if` condition met fails it. Never random (Q-21), and a failure never kills
## (Q-09, Q-16): the recruit stays human and alive, and can never be turned again.


## "" when the turning may start, or why not, in words the recruitment screen can show.
static func problem(recruit: RecruitData, state: StringName, consent: bool, failed: bool, phase: StringName,
		location: StringName, hq_location: StringName, reserve: int, cost: int) -> String:
	if recruit == null:
		return "There is no such recruit."
	if recruit.kind != RecruitData.Kind.HUMAN:
		return "They are already a vampire."
	if not recruit.can_be_turned:
		return "Turning is not something they will ever be offered."
	if failed:
		return "Their turning failed. They can never be turned again."
	if state != RecruitState.RECRUITED:
		return "Only a recruit who has joined you, and is still human, can be turned."
	if not consent:
		return "They have not given their informed consent."
	if phase != NightPhase.DUSK:
		return "A turning can only be done at dusk."
	if location != hq_location:
		return "A turning can only be done at the HQ."
	if reserve < cost:
		return "The HQ's Blood reserve is too low for a turning."
	return ""


## True when the authored result is a failure: any of the recruit's `turning_fails_if` holds in `view`.
static func fails(recruit: RecruitData, view: WorldView) -> bool:
	return recruit != null and ConditionEvaluator.any_met(recruit.turning_fails_if, view)
