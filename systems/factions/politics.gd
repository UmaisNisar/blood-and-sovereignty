class_name Politics
extends RefCounted
## The family simulation's closed vocabulary and numbers (GDD §12.4–12.7, TDD §10.1; M11 plan F1–F8). Saved
## as strings. Every number here is internal: no release screen shows one (Q-51, Q-43, Q-48, GDD §1A.5).
## Numbers marked "proposed" are lead tuning values, revisited at the full-game review.

## The four families (Narrative Bible §3, established). Ids only; names come from FamilyData.
const VEYR := &"family_veyr"
const DRAVEN := &"family_draven"
const MORVANE := &"family_morvane"
const SABLE := &"family_sable"
const FAMILIES: Array[StringName] = [VEYR, DRAVEN, MORVANE, SABLE]

## GDD §12.4.1: five attributes, whole numbers 0–5.
const MILITARY := &"military"
const INFLUENCE := &"influence"
const INTELLIGENCE := &"intelligence"
const RESOURCES := &"resources"
const STABILITY := &"stability"
const ATTRIBUTES: Array[StringName] = [MILITARY, INFLUENCE, INTELLIGENCE, RESOURCES, STABILITY]
const ATTRIBUTE_MIN := 0
const ATTRIBUTE_MAX := 5

## GDD §12.4.2: one state per family pair, best first. A shift moves one step at a time along this list.
const ALLIED := &"allied"
const COOPERATIVE := &"cooperative"
const NEUTRAL := &"neutral"
const DISTRUSTFUL := &"distrustful"
const HOSTILE := &"hostile"
const RELATIONS: Array[StringName] = [ALLIED, COOPERATIVE, NEUTRAL, DISTRUSTFUL, HOSTILE]

## GDD §12.4.3: standing toward Adrian. Unaware → watchful → hostile → at war; watchful → courted → allied;
## coerced (blackmail). `worsened()` is the step an attack that comes to light causes.
const UNAWARE := &"unaware"
const WATCHFUL := &"watchful"
const STANDING_HOSTILE := &"hostile"
const AT_WAR := &"at_war"
const COURTED := &"courted"
const STANDING_ALLIED := &"allied"
const COERCED := &"coerced"
const STANDINGS: Array[StringName] = [UNAWARE, WATCHFUL, STANDING_HOSTILE, AT_WAR, COURTED, STANDING_ALLIED,
		COERCED]

## GDD §12.6: four reputations, three levels each, absolute thresholds (several can be known at once).
const GHOST := &"ghost"
const DIPLOMAT := &"diplomat"
const BUTCHER := &"butcher"
const ARCHITECT := &"architect"
const REPUTATIONS: Array[StringName] = [GHOST, DIPLOMAT, BUTCHER, ARCHITECT]
const UNKNOWN := &"unknown"
const WHISPERED := &"whispered"
const KNOWN := &"known"
const LEVELS: Array[StringName] = [UNKNOWN, WHISPERED, KNOWN]
## Proposed thresholds.
const WHISPERED_FROM := 3
const KNOWN_FROM := 6

## GDD §12.7: Civilian Harm only rises; content reads its band. Proposed thresholds.
const HARM_NONE := &"none"
const HARM_NOTICED := &"noticed"
const HARM_FEARED := &"feared"
const HARM_INFAMOUS := &"infamous"
const HARM_BANDS: Array[StringName] = [HARM_NONE, HARM_NOTICED, HARM_FEARED, HARM_INFAMOUS]
const NOTICED_FROM := 2
const FEARED_FROM := 6
const INFAMOUS_FROM := 12
## Civilian Harm feeds the Butcher by intent (GDD §12.7 last line): added per harm event. Proposed (agent B).
const BUTCHER_FROM_ACCIDENTAL := 0
const BUTCHER_FROM_RECKLESS := 1
const BUTCHER_FROM_DELIBERATE := 2

## GDD §12.4.8: Adrian's intelligence on one family. Limited by default; reliable with an informant or an
## intelligence operation against the family within INTEL_RECENT_NIGHTS; excellent with a double agent, or
## reliable plus the Map room.
const LIMITED := &"limited"
const RELIABLE := &"reliable"
const EXCELLENT := &"excellent"
const TIERS: Array[StringName] = [LIMITED, RELIABLE, EXCELLENT]
## Proposed: "within the last few nights".
const INTEL_RECENT_NIGHTS := 3
const MAP_ROOM := &"facility_map_room"

## Key figures (GDD §12.4.4, §12.5): present, compromised (Adrian holds leverage on them), or vacant (killed;
## a replacement takes the post after a delay). No individual below key-figure rank is simulated.
const FIGURE_PRESENT := &"present"
const FIGURE_COMPROMISED := &"compromised"
const FIGURE_VACANT := &"vacant"
const FIGURE_STATES: Array[StringName] = [FIGURE_PRESENT, FIGURE_COMPROMISED, FIGURE_VACANT]
## Which replacement arrives, from the family's state when the post is filled, never at random (GDD
## §12.4.4). Checked in this order; the first that applies wins.
const LESS_COMPETENT := &"less_competent"
const MORE_AGGRESSIVE := &"more_aggressive"
const POLITICALLY_VULNERABLE := &"politically_vulnerable"
const LIKE_FOR_LIKE := &"like_for_like"
const REPLACEMENTS: Array[StringName] = [LESS_COMPETENT, MORE_AGGRESSIVE, POLITICALLY_VULNERABLE, LIKE_FOR_LIKE]
## A vacancy's delay: the figure's own, one night shorter at Resources >= this, one longer at Stability <= the
## next. Proposed.
const QUICK_REFILL_RESOURCES_FROM := 4
const SLOW_REFILL_STABILITY_UP_TO := 1
## Less competent at Resources <= this; politically vulnerable at Stability <= this. Proposed.
const LOW_RESOURCES_UP_TO := 1
const LOW_STABILITY_UP_TO := 1

## A family's head (no identity: heads are story-authored, Q-14). Removing one starts a succession.
const HEAD_PRESENT := &"present"
const HEAD_SUCCESSION := &"succession"
const HEAD_STATES: Array[StringName] = [HEAD_PRESENT, HEAD_SUCCESSION]
## Proposed: "resolves after a few nights".
const SUCCESSION_NIGHTS := 3
const SUCCESSION_STABILITY_LOSS := 2

## GDD §12.4.6 crisis conditions. Weakened, never eliminated (Q-46).
const SUCCESSION := &"succession"
const LEADERSHIP_OVERTHROWN := &"leadership_overthrown"
const CIVIL_WAR := &"civil_war"
const LOST_TERRITORY := &"lost_territory"
const FRAGMENTED_MILITARY := &"fragmented_military"
const ISOLATED := &"isolated"
const PARALYSED := &"paralysed"
const CRISES: Array[StringName] = [SUCCESSION, LEADERSHIP_OVERTHROWN, CIVIL_WAR, LOST_TERRITORY,
		FRAGMENTED_MILITARY, ISOLATED, PARALYSED]
## Placed by the rules (thresholds) rather than only by authored effects.
const AUTOMATIC_CRISES: Array[StringName] = [SUCCESSION, CIVIL_WAR, FRAGMENTED_MILITARY, ISOLATED, PARALYSED]
## Fragmented at Military <= this; it lifts above it. Proposed.
const FRAGMENTED_UP_TO := 1
## Paralysed: attribute losses totalling at least PARALYSIS_BLOWS within PARALYSIS_WINDOW_NIGHTS nights; it
## lasts PARALYSIS_NIGHTS dawns. Proposed.
const PARALYSIS_BLOWS := 4
const PARALYSIS_WINDOW_NIGHTS := 2
const PARALYSIS_NIGHTS := 2

## Recovery (GDD §12.4.4 "families recover losses"): every RECOVERY_EVERY_NIGHTS dawns, a family that is
## not paralysed and has Resources >= RECOVERY_RESOURCES_FROM regains 1 point of its lowest attribute that is
## below its starting value (ties: ATTRIBUTES order). Proposed; keeps the all-violent run from flatlining.
const RECOVERY_EVERY_NIGHTS := 3
const RECOVERY_RESOURCES_FROM := 2

## GDD §12.4.5 event categories.
const INVESTIGATE := &"investigate"
const RETALIATE := &"retaliate"
const NEGOTIATE := &"negotiate"
const INTERNAL_DISPUTE := &"internal_dispute"
const RECOVER := &"recover"
const REACT := &"react"
const CATEGORIES: Array[StringName] = [INVESTIGATE, RETALIATE, NEGOTIATE, INTERNAL_DISPUTE, RECOVER, REACT]
## At most this many family events per dawn, and at most one per family (GDD §12.4.5).
const MAX_EVENTS_PER_DAWN := 2
## At most this many rumours in one dawn report.
const MAX_RUMOURS_PER_DAWN := 1

## GDD §12.4.4: who an attack is blamed on.
const BY_ADRIAN := &"adrian"
const BY_FRAMED := &"framed"
const BY_UNKNOWN := &"unknown"
const ATTRIBUTIONS: Array[StringName] = [BY_ADRIAN, BY_FRAMED, BY_UNKNOWN]
## An attack's exposure is the alarms raised, witnesses and evidence it left (0–5), so more of it is easier to
## trace (Q-61, owner 2026-11-03). A waiting attack is traced at a later dawn when victim Intelligence + exposure
## >= TRACE_THRESHOLD. Proposed tuning: Intelligence 5 still misses a perfect operation (exposure 0), and
## Intelligence 0 never traces.
const TRACE_THRESHOLD := 6
const EXPOSURE_MAX := 5

## Choice tags the simulation records through GameState (M10's loyalty rules read them; Seraphina's future
## record reads them, TDD §10). Registered in the choice tag registry.
## A Civilian Harm band rose this dawn.
const TAG_HARM_ROSE := &"civilian_harm_rose"
## Innocents deliberately targeted or used as leverage (GDD §7A.6 hard line 2; Q-58). Not a threat alone.
const TAG_TARGETED_INNOCENT := &"targeted_innocent"
const TAG_SOURCE := &"factions"


## "family_draven|family_sable": the key for an unordered pair, sorted, as the save writes it.
static func pair_key(a: StringName, b: StringName) -> String:
	return "%s|%s" % [a, b] if String(a) < String(b) else "%s|%s" % [b, a]


static func level_of(value: int) -> StringName:
	if value >= KNOWN_FROM:
		return KNOWN
	if value >= WHISPERED_FROM:
		return WHISPERED
	return UNKNOWN


static func harm_band_of(total: int) -> StringName:
	if total >= INFAMOUS_FROM:
		return HARM_INFAMOUS
	if total >= FEARED_FROM:
		return HARM_FEARED
	if total >= NOTICED_FROM:
		return HARM_NOTICED
	return HARM_NONE
