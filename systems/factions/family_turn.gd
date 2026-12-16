class_name FamilyTurn
extends RefCounted
## Pure: dawn step 4, the families act (GDD §12.4.5; TDD §10.1; M11 plan F6). No randomness: the tie-break is
## priority (high first), then the night the event last fired (never first, then oldest), then id.
##
## An event is eligible when it is not cooling down (it fired at night L: cooldown 0 never again, else again
## from night L + cooldown), its story and political conditions all hold, and, for a family's own event, the
## family is not paralysed and, in a succession, the event is `during_succession`. A shared event (family "")
## only needs the first two. Every event is judged against the state as the turn began.
## pick() takes at most Politics.MAX_EVENTS_PER_DAWN, at most one per family; shared events count against the
## total only. `forced` events (debug) fire first, regardless of everything, and count against both limits.


static func eligible(state: PoliticsState, content: PoliticsContent, input: PoliticsDawnInput,
		family: StringName) -> Array[FamilyEventData]:
	var result: Array[FamilyEventData] = []
	if not family.is_empty():
		if state.has_crisis(family, Politics.PARALYSED):
			return result
	var view := story_view(input)
	var succession := not family.is_empty() and state.head_state(family) == Politics.HEAD_SUCCESSION
	for event: FamilyEventData in content.events:
		if event == null or event.family != family or (succession and not event.during_succession):
			continue
		if _cooling_down(state, event, input.night):
			continue
		if not event.conditions.is_empty() and not ConditionEvaluator.all_met(event.conditions, view):
			continue
		if PoliticalConditionEvaluator.all_met(event.political_conditions, state, input):
			result.append(event)
	return result


static func pick(state: PoliticsState, content: PoliticsContent, input: PoliticsDawnInput,
		forced: Array[StringName] = []) -> Array[FamilyEventData]:
	var picked: Array[FamilyEventData] = []
	var families_used: Dictionary[StringName, bool] = {}
	for id: StringName in forced:
		var event := content.find_event(id)
		if event == null:
			push_error("FamilyTurn.pick(): forced event '%s' is not in the content; skipped." % id)
		elif not picked.has(event):
			picked.append(event)
			families_used[event.family] = true
	var candidates: Array[FamilyEventData] = []
	for family: StringName in Politics.FAMILIES + ([&""] as Array[StringName]):
		candidates.append_array(eligible(state, content, input, family))
	candidates.sort_custom(func(a: FamilyEventData, b: FamilyEventData) -> bool: return _before(state, a, b))
	for event: FamilyEventData in candidates:
		if picked.size() >= Politics.MAX_EVENTS_PER_DAWN:
			break
		if picked.has(event) or (not event.family.is_empty() and families_used.has(event.family)):
			continue
		picked.append(event)
		if not event.family.is_empty():
			families_used[event.family] = true
	return picked


## Fires `events` in order: their effects now, their cooldown from `input.night`, their line, their
## consequence for Factions.
static func fire(state: PoliticsState, content: PoliticsContent, input: PoliticsDawnInput,
		events: Array[FamilyEventData], report: PoliticsReport) -> void:
	for event: FamilyEventData in events:
		PoliticalEffectApplier.apply(state, content, event.effects, input.night, report)
		state.event_nights[event.id] = input.night
		report.fired_events.append(event.id)
		if not event.report_text.is_empty():
			report.event_lines.append(IntelAssessment.fill(event.report_text, content, event.family))
		if not event.consequence.is_empty():
			report.consequences.append(event.consequence)


## True when `a` comes before `b`: priority, then never fired, then fired longest ago, then id.
static func _before(state: PoliticsState, a: FamilyEventData, b: FamilyEventData) -> bool:
	if a.priority != b.priority:
		return a.priority > b.priority
	var a_night: int = state.event_nights.get(a.id, -1)
	var b_night: int = state.event_nights.get(b.id, -1)
	if a_night != b_night:
		return a_night < b_night
	return String(a.id) < String(b.id)


static func _cooling_down(state: PoliticsState, event: FamilyEventData, night: int) -> bool:
	if not state.event_nights.has(event.id):
		return false
	return event.cooldown_nights <= 0 or night - state.event_nights[event.id] < event.cooldown_nights


## The story view conditions read; with none, an empty one (no flags, no choices, every quest inactive).
static func story_view(input: PoliticsDawnInput) -> WorldView:
	return input.view if input != null and input.view != null else WorldView.new()
