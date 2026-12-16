class_name Attribution
extends RefCounted
## Pure: who an attack is blamed on (GDD §12.4.4; TDD §10.1; M11 plan F7). Deterministic, so players can learn
## it. RECORD_ATTACK calls record(); the dawn calls investigate() at step 3.
##
## - BY_ADRIAN: the victim's standing worsens one step now.
## - BY_FRAMED: the victim's relation with the framed family worsens one step now; the attack waits.
## - BY_UNKNOWN: the attack waits.
## - At a later dawn (an attack recorded on night N is first checked at the dawn of a night after N) each
##   waiting attack is checked once: victim Intelligence + exposure ≥ Politics.TRACE_THRESHOLD (exposure is
##   alarms, witnesses and evidence, so more is easier to trace; Q-61) → the truth comes out (standing worsens one
##   step, a line); otherwise it stays unsolved and is dropped. A framed relation stays worsened either way.

const KEY_VICTIM := "victim"
const KEY_ATTRIBUTION := "attribution"
const KEY_FRAMED := "framed"
const KEY_EXPOSURE := "exposure"
const KEY_NIGHT := "night"

const BLAMED_ADRIAN := "{family} knows you were behind the attack on it."
const BLAMED_FRAMED := "{family} blames {other} for the attack on it."
const BLAMED_NO_ONE := "{family} does not know who struck it."
const CAME_TO_LIGHT := "{family} has traced an earlier attack back to you."


## The step an attack that comes to light causes: unaware → watchful → hostile → at war (stays); courted →
## watchful; allied → courted; coerced stays (only authored effects break blackmail).
static func worsened(standing: StringName) -> StringName:
	match standing:
		Politics.UNAWARE:
			return Politics.WATCHFUL
		Politics.WATCHFUL:
			return Politics.STANDING_HOSTILE
		Politics.STANDING_HOSTILE, Politics.AT_WAR:
			return Politics.AT_WAR
		Politics.COURTED:
			return Politics.WATCHFUL
		Politics.STANDING_ALLIED:
			return Politics.COURTED
	return standing


## An attack on `victim` tonight (already validated by the effect applier).
static func record(state: PoliticsState, content: PoliticsContent, victim: StringName, attribution: StringName,
		framed: StringName, exposure: int, night: int, report: PoliticsReport = null) -> void:
	match attribution:
		Politics.BY_ADRIAN:
			_worsen_standing(state, victim)
			_line(report, BLAMED_ADRIAN, content, victim)
			return
		Politics.BY_FRAMED:
			PoliticalEffectApplier.shift_relation(state, victim, framed, -1)
			_line(report, BLAMED_FRAMED, content, victim, framed)
		_:
			_line(report, BLAMED_NO_ONE, content, victim)
	state.attacks.append({KEY_VICTIM: victim, KEY_ATTRIBUTION: attribution,
			KEY_FRAMED: framed if attribution == Politics.BY_FRAMED else &"", KEY_EXPOSURE: exposure,
			KEY_NIGHT: night})


## Step 3: every attack recorded before `night` is checked once and leaves the list; later ones stay.
static func investigate(state: PoliticsState, content: PoliticsContent, night: int,
		report: PoliticsReport = null) -> void:
	var waiting: Array[Dictionary] = []
	for attack: Dictionary in state.attacks:
		if int(attack.get(KEY_NIGHT, night)) >= night:
			waiting.append(attack)
			continue
		var victim := StringName(attack.get(KEY_VICTIM, &""))
		if traced(state.attribute(victim, Politics.INTELLIGENCE), int(attack.get(KEY_EXPOSURE, 0))):
			_worsen_standing(state, victim)
			_line(report, CAME_TO_LIGHT, content, victim)
	state.attacks = waiting


## Whether a victim with `intelligence` traces an attack that left `exposure` (Q-61).
static func traced(intelligence: int, exposure: int) -> bool:
	return intelligence + exposure >= Politics.TRACE_THRESHOLD


static func _worsen_standing(state: PoliticsState, family: StringName) -> void:
	if state.families.has(family):
		state.families[family][PoliticsState.KEY_STANDING] = worsened(state.standing(family))


static func _line(report: PoliticsReport, template: String, content: PoliticsContent, family: StringName,
		other: StringName = &"") -> void:
	if report != null:
		report.attribution_lines.append(IntelAssessment.fill(template, content, family, other))
