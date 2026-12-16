class_name MusicRules
extends RefCounted
## Which music plays (M12 plan G4): pure rules the AudioDirector asks every time something that matters
## changes. No nodes, so they are table-tested.
##
## In priority order:
## 1. the dawn report is open and its sting hasn't finished: `mus_dawn` (a short, resolving cue that doesn't
##    loop; first light and leaving the HQ are effects, not music). Once it has ended, a report left open
##    falls through to the rules below, so the location's music fades back in instead of silence;
## 2. combat: any enemy engaged, and for COMBAT_RELEASE_SECONDS after the last one disengaged, `mus_combat`;
## 3. otherwise the location's own music (&"" when the location has none: the music stops).
##
## Entering combat fades fast (Audio's MUSIC_FADE_*_FAST: never a cut); every other change, the return from
## combat included, uses the normal fades, so calm comes back gently (owner's cozy direction).

## Seconds combat music is held after the last enemy disengages (proposed, lead M12): a short breath, so a
## guard calming down for a moment or the gap between two fights doesn't flip the music back and forth.
const COMBAT_RELEASE_SECONDS := 3.0


## The music id to play now. `dawn_sting_done`: the dawn sting has played to its end during this report.
static func desired(location_music: StringName, dawn_open: bool, combat: bool,
		dawn_sting_done: bool = false) -> StringName:
	if dawn_open and not dawn_sting_done:
		return AudioIds.MUS_DAWN
	if combat:
		return AudioIds.MUS_COMBAT
	return location_music


## Whether the change from `from` to `to` uses the fast fades: only entering combat.
static func is_fast(from: StringName, to: StringName) -> bool:
	return to == AudioIds.MUS_COMBAT and from != AudioIds.MUS_COMBAT


## The combat hold left after `delta` seconds: full while any enemy is engaged, then counting down to 0.
static func step_release(engaged: bool, release_left: float, delta: float) -> float:
	if engaged:
		return COMBAT_RELEASE_SECONDS
	return maxf(0.0, release_left - maxf(0.0, delta))


## Combat music is wanted while an enemy is engaged or the hold has time left.
static func in_combat(engaged: bool, release_left: float) -> bool:
	return engaged or release_left > 0.0
