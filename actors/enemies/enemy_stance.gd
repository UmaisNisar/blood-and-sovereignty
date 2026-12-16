class_name EnemyStance
extends RefCounted
## The enemies' visual language (M14 plan E10, owner R19): one stance per enemy, read from its brain state and
## (a guard) its alert, that every cue follows, so a guard and a hold keeper say the same thing the same way.
## Pure, table-tested (`tests/m14/combat_enemy_visuals_test.gd`). Nothing here changes what an enemy notices.
##
## - CALM: patrolling or standing watch. Night 7 cone or ring; no glyph; patrol walk, idle look-around.
## - SUSPICIOUS: a guard that glimpsed Adrian or noticed something, a guard investigating (M14 G8: its own "??" glyph
##   and Candle 3 cone over this posture), or any enemy giving up and walking home. Candle 4; "?"; a lean toward
##   what it is looking at.
## - ALERT: in the fight (alarmed, chasing, winding up, striking, recovering, hurt, staggered). Crimson 4; "!";
##   the alert stance and a quicker gait. The wind-up keeps its own pose and the strike outline.

enum Stance { CALM, SUSPICIOUS, ALERT }

## Night 7, Candle 4, Crimson 4 (Art Bible §3): the guard's cone colours since M8, shared by the keepers' ring.
const COLOURS: Dictionary[Stance, Color] = {
	Stance.CALM: Color("#8397B8"),
	Stance.SUSPICIOUS: Color("#F0A033"),
	Stance.ALERT: Color("#B8293D"),
}
## The glyph above the head, as the guard's AlertGlyph shows it.
const GLYPHS: Dictionary[Stance, GuardAlert.Alert] = {
	Stance.CALM: GuardAlert.Alert.UNAWARE,
	Stance.SUSPICIOUS: GuardAlert.Alert.SUSPICIOUS,
	Stance.ALERT: GuardAlert.Alert.ALARMED,
}
## The frames' animations each stance looks for first (A2's M14 posture sheets, `<name>_<row>` or `<name>`:
## art_source/characters/M14_FRAME_NOTES.md), walking or standing; the last of each list is the M13 base every
## framed enemy has. Calm: patrol walk, look-around at a post. Suspicious: leaning toward the noise; it walks
## home (RETURN) at the patrol gait. Alert: the run while chasing, the combat stance in reach.
const ANIMATIONS: Dictionary[Stance, Array] = {
	Stance.CALM: [[&"patrol", &"walk"], [&"look", &"idle"]],
	Stance.SUSPICIOUS: [[&"patrol", &"walk"], [&"suspicious", &"idle"]],
	Stance.ALERT: [[&"run", &"walk"], [&"alert", &"idle"]],
}
## No alert: a brawler (hold keeper), which has only its brain.
const NO_ALERT := -1

const _FIGHTING: Array[EnemyBrain.State] = [EnemyBrain.State.CHASE, EnemyBrain.State.WIND_UP,
		EnemyBrain.State.ATTACK, EnemyBrain.State.RECOVER, EnemyBrain.State.HURT, EnemyBrain.State.STAGGERED]


## The stance for brain `state` and guard `alert` (a GuardAlert.Alert, or NO_ALERT for a brawler).
static func for_state(state: EnemyBrain.State, alert: int = NO_ALERT) -> Stance:
	if state in _FIGHTING or alert == GuardAlert.Alert.ALARMED:
		return Stance.ALERT
	if state == EnemyBrain.State.RETURN or alert == GuardAlert.Alert.SUSPICIOUS 			or alert == GuardAlert.Alert.INVESTIGATING:
		return Stance.SUSPICIOUS
	return Stance.CALM


## The animation names to try for `stance`, in order.
static func animations(stance: Stance, walking: bool) -> Array:
	return ANIMATIONS[stance][0 if walking else 1]
