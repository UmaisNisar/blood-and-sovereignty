class_name CivilianHarmRules
extends RefCounted
## Pure: Civilian Harm (GDD §12.7, Q-48, Q-57, Q-58; TDD §10.1; M11 plan F9).
##
## - weight = severity × intent + circumstance (circumstance clamped −2 … +2), at least 1.
## - The total only rises. The band is read from it at dawn; a rise is reported once (a line and
##   Politics.TAG_HARM_ROSE), however many bands it jumped.
## - Deliberate harm, and leverage, record Politics.TAG_TARGETED_INNOCENT (hard line 2). Leverage on a harm that
##   is not deliberate is an authoring error: reported, then treated as deliberate. Accidental harm never
##   records it.
## - Harm feeds the Butcher by intent (Politics.BUTCHER_FROM_*).
## - A threat alone is not harm: it is never a HarmEventData, so nothing here sees it (`threatened_innocent` is
##   a choice tag the dialogue records).

## The dawn report's line when the band rises to it, in words.
const RISE_LINES: Dictionary[StringName, String] = {
	Politics.HARM_NOTICED: "People in the city have started to talk about the innocents hurt in your wake.",
	Politics.HARM_FEARED: "The city has begun to fear what follows you.",
	Politics.HARM_INFAMOUS: "Your name is spoken with hatred in every district.",
}


static func weight(harm: HarmEventData) -> int:
	if harm == null:
		push_error("CivilianHarmRules.weight(): no harm event; it weighs nothing.")
		return 0
	return _weight(harm, _intent(harm))


## Adds `harm` to the total and the Butcher. Returns the tags to record (Politics.TAG_TARGETED_INNOCENT for
## deliberate harm or leverage), empty otherwise.
static func apply(state: PoliticsState, harm: HarmEventData) -> Array[StringName]:
	var tags: Array[StringName] = []
	if state == null or harm == null:
		push_error("CivilianHarmRules.apply(): needs a state and a harm event; nothing changed.")
		return tags
	var intent := _intent(harm)
	state.civilian_harm += _weight(harm, intent)
	var butcher := butcher_weight(intent)
	if butcher > 0:
		ReputationRules.add(state, Politics.BUTCHER, butcher)
	if intent == HarmEventData.Intent.DELIBERATE:
		tags.append(Politics.TAG_TARGETED_INNOCENT)
	return tags


## How much an intent adds to the Butcher.
static func butcher_weight(intent: int) -> int:
	match intent:
		HarmEventData.Intent.DELIBERATE:
			return Politics.BUTCHER_FROM_DELIBERATE
		HarmEventData.Intent.RECKLESS:
			return Politics.BUTCHER_FROM_RECKLESS
	return Politics.BUTCHER_FROM_ACCIDENTAL


## Step 6: reads the band from the total; a rise sets harm_band, adds the line and the tag to `report`.
static func update_band(state: PoliticsState, report: PoliticsReport) -> void:
	var band := Politics.harm_band_of(state.civilian_harm)
	if Politics.HARM_BANDS.find(band) <= Politics.HARM_BANDS.find(state.harm_band):
		return
	state.harm_band = band
	if report != null:
		report.harm_lines.append(RISE_LINES.get(band, ""))
		report.tags.append(Politics.TAG_HARM_ROSE)


## The intent that counts: leverage is always deliberate (Q-58).
static func _intent(harm: HarmEventData) -> int:
	var intent := clampi(harm.intent, HarmEventData.Intent.ACCIDENTAL, HarmEventData.Intent.DELIBERATE)
	if harm.leverage and intent != HarmEventData.Intent.DELIBERATE:
		push_error("CivilianHarmRules: leverage on a harm that is not deliberate (%s); treated as deliberate."
				% harm.note)
		return HarmEventData.Intent.DELIBERATE
	return intent


static func _weight(harm: HarmEventData, intent: int) -> int:
	var severity := clampi(harm.severity, HarmEventData.Severity.MINOR, HarmEventData.Severity.GRAVE)
	return maxi(1, severity * intent + clampi(harm.circumstance, -2, 2))
