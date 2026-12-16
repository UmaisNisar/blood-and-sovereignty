class_name IntelAssessment
extends RefCounted
## Pure: what Adrian knows about a family, in words (GDD §12.4.8, Q-51; TDD §10.1; M11 plan F10). The only way
## release UI reads political state: authored phrases, never numbers.
##
## Tier: excellent with a double agent, or reliable plus the Map room; reliable with an informant, or an
## intelligence operation against the family at most Politics.INTEL_RECENT_NIGHTS nights ago (recorded on night
## L: reliable from L to L + INTEL_RECENT_NIGHTS); limited otherwise.
##
## assess(), in this order (each phrase the first one in the content that matches; none, nothing):
## attributes (Politics.ATTRIBUTES order, by value), standing, each relation involving the family (other
## families in Politics.FAMILIES order), crises (Politics.CRISES order), the head's state. Limited takes the
## vague text and skips empty ones; reliable and excellent the specific text. Excellent adds each present or
## compromised key figure's vulnerability_text (content order), then REACTION phrases for the categories its
## events could fire now (Politics.CATEGORIES order; FamilyTurn.eligible, so it needs `input`; without one, no
## reactions).


static func tier(state: PoliticsState, family: StringName, night: int, map_room: bool) -> StringName:
	var entry := state.family(family) if state != null else {}
	if entry.is_empty():
		return Politics.LIMITED
	if bool(entry.get(PoliticsState.KEY_DOUBLE_AGENT, false)):
		return Politics.EXCELLENT
	var last := int(entry.get(PoliticsState.KEY_LAST_INTEL_NIGHT, -1))
	var recent := last >= 0 and night >= last and night - last <= Politics.INTEL_RECENT_NIGHTS
	if bool(entry.get(PoliticsState.KEY_INFORMANT, false)) or recent:
		return Politics.EXCELLENT if map_room else Politics.RELIABLE
	return Politics.LIMITED


static func assess(state: PoliticsState, content: PoliticsContent, family: StringName, tier: StringName,
		night: int, input: PoliticsDawnInput = null) -> PackedStringArray:
	var lines := PackedStringArray()
	if state == null or content == null or not state.families.has(family):
		return lines
	var specific := tier != Politics.LIMITED
	var K := AssessmentPhraseData.Kind
	for name: StringName in Politics.ATTRIBUTES:
		_add(lines, content, specific, family, &"", _find(content, K.ATTRIBUTE, name, state.attribute(family, name)))
	_add(lines, content, specific, family, &"", _find(content, K.STANDING, state.standing(family)))
	for other: StringName in Politics.FAMILIES:
		if other != family:
			_add(lines, content, specific, family, other, _find(content, K.RELATION, state.relation(family, other)))
	for crisis: StringName in Politics.CRISES:
		if state.has_crisis(family, crisis):
			_add(lines, content, specific, family, &"", _find(content, K.CRISIS, crisis))
	_add(lines, content, specific, family, &"", _find(content, K.HEAD, state.head_state(family)))
	if tier != Politics.EXCELLENT:
		return lines
	for figure: KeyFigureData in content.figures:
		if figure != null and figure.family == family and not figure.vulnerability_text.is_empty() \
				and state.figure_state(figure.id) in [Politics.FIGURE_PRESENT, Politics.FIGURE_COMPROMISED]:
			lines.append(fill(figure.vulnerability_text, content, family))
	if input == null:
		return lines
	var reactions: Dictionary[StringName, bool] = {}
	var asked := _at_night(input, night)
	for event: FamilyEventData in FamilyTurn.eligible(state, content, asked, family):
		reactions[event.category] = true
	for category: StringName in Politics.CATEGORIES:
		if reactions.has(category):
			_add(lines, content, true, family, &"", _find(content, K.REACTION, category))
	return lines


## `template` with `{family}` and `{other}` replaced by the families' names.
static func fill(template: String, content: PoliticsContent, family: StringName, other: StringName = &"") -> String:
	var text := template
	if content != null:
		text = text.replace("{family}", content.family_name(family))
		if not other.is_empty():
			text = text.replace("{other}", content.family_name(other))
	return text


static func _find(content: PoliticsContent, kind: AssessmentPhraseData.Kind, key: StringName,
		value: int = -1) -> AssessmentPhraseData:
	for phrase: AssessmentPhraseData in content.phrases:
		if phrase != null and phrase.kind == kind and phrase.key == key \
				and (kind != AssessmentPhraseData.Kind.ATTRIBUTE or phrase.value == value):
			return phrase
	return null


static func _add(lines: PackedStringArray, content: PoliticsContent, specific: bool, family: StringName,
		other: StringName, phrase: AssessmentPhraseData) -> void:
	if phrase == null:
		return
	var text := phrase.specific if specific else phrase.vague
	if not text.is_empty():
		lines.append(fill(text, content, family, other))


## `input` as of `night` (reactions are judged for the dawn that ends it).
static func _at_night(input: PoliticsDawnInput, night: int) -> PoliticsDawnInput:
	if input.night == night:
		return input
	var copy := PoliticsDawnInput.new()
	copy.night = night
	copy.notoriety = input.notoriety
	copy.map_room = input.map_room
	copy.view = input.view
	copy.queued = input.queued
	return copy
