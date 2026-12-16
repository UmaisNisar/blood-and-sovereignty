class_name OperationResolver
extends RefCounted
## Pure: how an operation ended (GDD §12.2, TDD §8.3; M9 plan D7). Static, no state, and **no randomness**:
## fail forward (Q-21) rules out hidden random failure, and the board shows an assignment's expected result
## in words before the player commits, so the same inputs always give the same result.

## A loyalty band's change to an assignee's score (GDD §10.4's bands). Until the Roster exists (M10) the
## only assignee is the demo stand-in, band steady (plan D8).
const BAND_WAVERING := &"wavering"
const BAND_STEADY := &"steady"
const BAND_DEVOTED := &"devoted"
const BAND_MODIFIERS: Dictionary[StringName, int] = {
	BAND_WAVERING: -1,
	BAND_STEADY: 0,
	BAND_DEVOTED: 1,
}


## A playable operation's result from its authored conditions, already evaluated at dawn: failure wins over
## everything (a failed quest stays failed whatever else happened), then success, then progress (partial);
## nothing met is a failure.
static func resolve_playable(succeeded: bool, failed: bool, progressed: bool) -> StringName:
	if failed:
		return OperationResult.FAILURE
	if succeeded:
		return OperationResult.SUCCESS
	if progressed:
		return OperationResult.PARTIAL
	return OperationResult.FAILURE


## An assignment's result: score = rating + intel + the band's modifier. A score of at least `difficulty`
## succeeds, one short is a partial success, anything lower fails. An unknown band is reported and counts as
## steady.
static func resolve_assignment(difficulty: int, rating: int, loyalty_band: StringName, intel: int) -> StringName:
	var score := rating + intel + band_modifier(loyalty_band)
	if score >= difficulty:
		return OperationResult.SUCCESS
	if score == difficulty - 1:
		return OperationResult.PARTIAL
	return OperationResult.FAILURE


## The band's modifier; an unknown band is reported and gives 0 (steady).
static func band_modifier(loyalty_band: StringName) -> int:
	if not BAND_MODIFIERS.has(loyalty_band):
		push_error("OperationResolver: '%s' is not a loyalty band; counted as steady." % loyalty_band)
		return 0
	return BAND_MODIFIERS[loyalty_band]
