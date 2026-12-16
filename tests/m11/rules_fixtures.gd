extends RefCounted
## Throwaway, non-canon fixture content for the pure political rules (tests/m11/rules_*). Built in code, never
## saved. The four family ids are the real ones (the rules require them); names, the figure, events, rumours and
## phrases are test-only.

const VEYR := Politics.VEYR
const DRAVEN := Politics.DRAVEN
const MORVANE := Politics.MORVANE
const SABLE := Politics.SABLE
const FIGURE := &"kf_test_lieutenant"
const START: Dictionary = {
	Politics.VEYR: [2, 5, 3, 4, 3],
	Politics.DRAVEN: [5, 2, 2, 3, 3],
	Politics.MORVANE: [3, 3, 3, 3, 2],
	Politics.SABLE: [3, 2, 5, 4, 2],
}
const E := PoliticalEffectData.Type
const C := PoliticalConditionData.Type


## Four families (GDD §12.4.1 profiles), the GDD §12.4.2 relations, one Draven test figure (Military 2,
## Influence 1, delay 3), and the given events, rumours and phrases.
static func content(events: Array[FamilyEventData] = [], rumours: Array[RumourData] = [],
		phrases: Array[AssessmentPhraseData] = []) -> PoliticsContent:
	var result := PoliticsContent.new()
	for id: StringName in Politics.FAMILIES:
		var family := FamilyData.new()
		family.id = id
		family.display_name = "Test " + String(id).trim_prefix("family_").capitalize()
		for i: int in Politics.ATTRIBUTES.size():
			family.start_attributes[Politics.ATTRIBUTES[i]] = START[id][i]
		result.families.append(family)
	result.start_relations = {
		Politics.pair_key(VEYR, DRAVEN): Politics.DISTRUSTFUL, Politics.pair_key(VEYR, MORVANE): Politics.COOPERATIVE,
		Politics.pair_key(VEYR, SABLE): Politics.NEUTRAL, Politics.pair_key(DRAVEN, MORVANE): Politics.DISTRUSTFUL,
		Politics.pair_key(DRAVEN, SABLE): Politics.HOSTILE, Politics.pair_key(MORVANE, SABLE): Politics.COOPERATIVE,
	}
	var figure := KeyFigureData.new()
	figure.id = FIGURE
	figure.family = DRAVEN
	figure.title = "the test lieutenant"
	figure.supports = {Politics.MILITARY: 2, Politics.INFLUENCE: 1}
	figure.replacement_delay_nights = 3
	figure.vulnerability_text = "{family}'s test lieutenant is hated by their own."
	result.figures.append(figure)
	result.events = events
	result.rumours = rumours
	result.phrases = phrases
	return result


static func effect(type: PoliticalEffectData.Type, family: StringName = &"", subject: StringName = &"",
		amount: int = 0, nights: int = 0, value: StringName = &"", other: StringName = &"") -> PoliticalEffectData:
	var result := PoliticalEffectData.new()
	result.type = type
	result.family = family
	result.subject = subject
	result.amount = amount
	result.nights = nights
	result.value = value
	result.other = other
	return result


static func effects(list: Array) -> Array[PoliticalEffectData]:
	var result: Array[PoliticalEffectData] = []
	result.assign(list)
	return result


static func condition(type: PoliticalConditionData.Type, family: StringName = &"", subject: StringName = &"",
		values: Array[StringName] = [], amount: int = 0, negate: bool = false,
		other: StringName = &"") -> PoliticalConditionData:
	var result := PoliticalConditionData.new()
	result.type = type
	result.family = family
	result.subject = subject
	result.values = values
	result.amount = amount
	result.negate = negate
	result.other = other
	return result


static func event(id: StringName, family: StringName, priority: int = 0, cooldown: int = 3,
		effect_list: Array = [], conditions: Array = [], during_succession: bool = false,
		category: StringName = Politics.REACT, text: String = "") -> FamilyEventData:
	var result := FamilyEventData.new()
	result.id = id
	result.family = family
	result.priority = priority
	result.cooldown_nights = cooldown
	result.effects.assign(effect_list)
	result.political_conditions.assign(conditions)
	result.during_succession = during_succession
	result.category = category
	result.report_text = text if not text.is_empty() else "{family} did " + String(id) + "."
	return result


static func events(list: Array) -> Array[FamilyEventData]:
	var result: Array[FamilyEventData] = []
	result.assign(list)
	return result


static func rumour(id: StringName, priority: int, cooldown: int, conditions: Array = []) -> RumourData:
	var result := RumourData.new()
	result.id = id
	result.priority = priority
	result.cooldown_nights = cooldown
	result.political_conditions.assign(conditions)
	result.text = "They say " + String(id) + "."
	return result


static func phrase(kind: AssessmentPhraseData.Kind, key: StringName, specific: String, vague: String,
		value: int = 0) -> AssessmentPhraseData:
	var result := AssessmentPhraseData.new()
	result.kind = kind
	result.key = key
	result.specific = specific
	result.vague = vague
	result.value = value
	return result


static func harm(severity: HarmEventData.Severity, intent: HarmEventData.Intent, circumstance: int = 0,
		leverage: bool = false) -> HarmEventData:
	var result := HarmEventData.new()
	result.severity = severity
	result.intent = intent
	result.circumstance = circumstance
	result.leverage = leverage
	result.note = "test harm"
	return result


static func input(night: int, notoriety: int = 0, map_room: bool = false, queued: Array[Dictionary] = []
		) -> PoliticsDawnInput:
	var result := PoliticsDawnInput.new()
	result.night = night
	result.notoriety = notoriety
	result.map_room = map_room
	result.view = WorldView.of([], {}, [])
	result.queued = queued
	return result


## One queue entry (what Factions queues for a consequence).
static func queued(source: StringName, effect_list: Array, harm_list: Array = []) -> Dictionary:
	var harm_typed: Array[HarmEventData] = []
	harm_typed.assign(harm_list)
	return {"source": source, "effects": effects(effect_list), "harm": harm_typed}


## A fresh state from `content` (start()).
static func state(from: PoliticsContent = null) -> PoliticsState:
	return PoliticsState.start(from if from != null else content())


static func apply(state_now: PoliticsState, from: PoliticsContent, list: Array, night: int = 1) -> void:
	PoliticalEffectApplier.apply(state_now, from, effects(list), night)
