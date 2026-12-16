class_name ReserveUse
extends RefCounted
## Whether the HQ's Blood reserve means anything in the current game (M14 addendum 4, H8). The reserve only
## pays for a turning (Roster.TURNING_COST) and only operation outcomes refill it. In the slice nothing does either,
## so the screens would show a number the player can neither change nor spend. They show it only when it is in
## play:
## - a recruit Adrian knows could still be turned (Roster.can_turn_someone);
## - an operation on offer tonight changes it;
## - or it has already changed from its starting value, so the player has seen it move.
## Sources are the autoloads' stand-ins (any may be null in tests): a Headquarters, a Roster, a NightCycle.

const HeadquartersScript := preload("res://systems/headquarters/headquarters.gd")


static func in_play(headquarters: Node, roster: Node, night_cycle: Node) -> bool:
	if headquarters != null and int(headquarters.call(&"get_blood_reserve")) != HeadquartersScript.START_BLOOD_RESERVE:
		return true
	if roster != null and roster.has_method(&"can_turn_someone") and bool(roster.call(&"can_turn_someone")):
		return true
	if night_cycle != null and night_cycle.has_method(&"available_operations"):
		for operation: OperationData in night_cycle.call(&"available_operations"):
			if changes_reserve(operation):
				return true
	return false


## True when any outcome of `operation` adds to or takes from the reserve.
static func changes_reserve(operation: OperationData) -> bool:
	if operation == null:
		return false
	for outcome: OutcomeData in operation.outcomes:
		if outcome != null and outcome.blood_reserve != 0:
			return true
	return false
