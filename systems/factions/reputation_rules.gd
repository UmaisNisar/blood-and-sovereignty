class_name ReputationRules
extends RefCounted
## Pure: Adrian's four reputations (GDD §12.6, Q-43; TDD §10.1; M11 plan F9). Values only rise, from
## ADD_REPUTATION effects and from Civilian Harm by intent (CivilianHarmRules). Each value reads as a level by
## absolute thresholds (Politics.level_of), so several can be known at once. Content checks levels, never
## numbers.


## Adds `amount` (> 0) to reputation `id`. Anything else is an authoring error: reported, nothing changes.
static func add(state: PoliticsState, id: StringName, amount: int) -> void:
	if state == null or not Politics.REPUTATIONS.has(id) or amount <= 0:
		push_error("ReputationRules.add(%s, %d): needs a state, a reputation and an amount above 0; nothing changed."
				% [id, amount])
		return
	state.reputation[id] = int(state.reputation.get(id, 0)) + amount


static func value(state: PoliticsState, id: StringName) -> int:
	return int(state.reputation.get(id, 0)) if state != null else 0


static func level(state: PoliticsState, id: StringName) -> StringName:
	return Politics.level_of(value(state, id))


## Every reputation's level, in Politics.REPUTATIONS order.
static func levels(state: PoliticsState) -> Dictionary[StringName, StringName]:
	var result: Dictionary[StringName, StringName] = {}
	for id: StringName in Politics.REPUTATIONS:
		result[id] = level(state, id)
	return result


## The reputations at `wanted` (Politics.KNOWN by default), in Politics.REPUTATIONS order.
static func at_level(state: PoliticsState, wanted: StringName = Politics.KNOWN) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in Politics.REPUTATIONS:
		if level(state, id) == wanted:
			result.append(id)
	return result
