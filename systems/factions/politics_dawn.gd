class_name PoliticsDawn
extends RefCounted
## Pure: the political part of one dawn (TDD §8.3 steps 2b–6; M11 plan F4). Mutates `state`, returns the
## report. Same state, content and input: same state after, same report (no randomness, no clock).
##
## 2b. the queue, oldest first: each entry's effects, then its harm (tags for deliberate harm and leverage);
## 3. attribution: attacks recorded on an earlier night are investigated;
## 4. the family turn (FamilyTurn.pick, `forced` first), fired in order;
## 5. recovery, then crises (countdowns tick only for what existed when the dawn began: `before`); their lines
##    about a family (filled posts, crises placed or lifted, successions ended) reach the report only when
##    Adrian's tier on it is reliable or excellent (read as each line is made, after the step that produced
##    it); at limited they are left out: vague is never wrong, and silence is not misleading (decided by the owner, 2026-11-03);
## 6. the Civilian Harm band (a rise: a line and Politics.TAG_HARM_ROSE), then rumours.
## Reputation needs no step of its own: values rise as effects and harm apply, and levels are read from them.

const KEY_EFFECTS := "effects"
const KEY_HARM := "harm"


static func run(state: PoliticsState, content: PoliticsContent, input: PoliticsDawnInput,
		forced: Array[StringName] = []) -> PoliticsReport:
	var report := PoliticsReport.new()
	if state == null or content == null or input == null:
		push_error("PoliticsDawn.run(): needs a state, content and an input; nothing happened.")
		return report
	var before := state.duplicate_state()
	_apply_queue(state, content, input, report)
	Attribution.investigate(state, content, input.night, report)
	FamilyTurn.fire(state, content, input, FamilyTurn.pick(state, content, input, forced), report)
	var informed := func(family: StringName) -> bool:
		return IntelAssessment.tier(state, family, input.night, input.map_room) != Politics.LIMITED
	Recovery.run(state, content, input.night, before, report, informed)
	Crises.update(state, content, input.night, before, report, informed)
	CivilianHarmRules.update_band(state, report)
	for rumour: RumourData in rumours(state, content, input):
		# M14 §4G: a rumour's consequence (a lead's start) applies only the first time it is ever shown. rumour_nights
		# is saved, so a load or a later showing never applies it again; Factions applies report.consequences.
		if not rumour.consequence.is_empty() and not state.rumour_nights.has(rumour.id):
			report.consequences.append(rumour.consequence)
		state.rumour_nights[rumour.id] = input.night
		report.rumours.append(rumour.text)
	return report


## The rumours to show at this dawn: eligible (conditions hold, not shown within its cooldown), highest
## priority first, then never shown, then shown longest ago, then id; at most Politics.MAX_RUMOURS_PER_DAWN.
static func rumours(state: PoliticsState, content: PoliticsContent, input: PoliticsDawnInput) -> Array[RumourData]:
	var eligible: Array[RumourData] = []
	var view := FamilyTurn.story_view(input)
	for rumour: RumourData in content.rumours:
		if rumour == null or rumour.text.is_empty() or input.night < rumour.min_night:
			continue
		if state.rumour_nights.has(rumour.id) \
				and input.night - state.rumour_nights[rumour.id] < maxi(rumour.cooldown_nights, 1):
			continue
		if not rumour.conditions.is_empty() and not ConditionEvaluator.all_met(rumour.conditions, view):
			continue
		if PoliticalConditionEvaluator.all_met(rumour.political_conditions, state, input):
			eligible.append(rumour)
	eligible.sort_custom(func(a: RumourData, b: RumourData) -> bool:
		if a.priority != b.priority:
			return a.priority > b.priority
		var a_night: int = state.rumour_nights.get(a.id, -1)
		var b_night: int = state.rumour_nights.get(b.id, -1)
		if a_night != b_night:
			return a_night < b_night
		return String(a.id) < String(b.id))
	return eligible.slice(0, Politics.MAX_RUMOURS_PER_DAWN)


static func _apply_queue(state: PoliticsState, content: PoliticsContent, input: PoliticsDawnInput,
		report: PoliticsReport) -> void:
	for entry: Dictionary in input.queued:
		var effects: Array[PoliticalEffectData] = []
		effects.assign(entry.get(KEY_EFFECTS, []))
		PoliticalEffectApplier.apply(state, content, effects, input.night, report)
		for harm: Variant in entry.get(KEY_HARM, []):
			if harm is HarmEventData:
				report.tags.append_array(CivilianHarmRules.apply(state, harm as HarmEventData))
			else:
				push_error("PoliticsDawn: queued harm from '%s' is not a harm event; skipped."
						% entry.get("source", &""))
