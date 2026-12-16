extends RefCounted
## The factions content lint (M11 plan F1, F3, F9; GDD §12.4–12.7; Q-46, Q-51, Q-58). Every check returns
## problems naming what is wrong and where; empty means the content passes.
##
## The rules:
## - Families: exactly the four (Politics.FAMILIES), each once, with a display name; every attribute listed
##   from 0 to 5 and no other key. Starting relations: all six pairs (Politics.pair_key), valid states, no
##   other key.
## - Ids carry their prefix (`kf_`, `fe_`, `rm_`) and are unique.
## - Key figures: a valid family, a title and a vulnerability text, supports on attributes of 1 or 2, a
##   replacement delay of at least 1, and at least 3 different approaches, each in the operation registry.
## - Family events: a valid category, a valid family or "" (shared; a succession event needs a family),
##   report text, a cooldown of at least 0, conditions that resolve (the M10 recruit lint's check, which uses
##   the M7 quest lint's, plus INTEL_TIER_IN), valid political conditions and effects, and a consequence that
##   exists and has no political parts. Every category has at least one event.
## - Rumours: text, a cooldown of at least 1, conditions that resolve, valid political conditions.
## - Assessment phrases: one for every attribute value 0–5, relation state, crisis, standing, event category
##   (REACTION) and head state, none twice; specific text always (vague may be empty); only the `{family}`
##   placeholder, and `{other}` in RELATION phrases.
## - Political conditions and effects use exactly the fields their type needs, with valid vocabulary
##   (attributes, relations, standings, reputations, levels, bands, crises, figures, figure states,
##   replacements, head states, attributions); RECORD_ATTACK framed names the framed family, and an unknown
##   attack's exposure is 0 to 5 (Q-61: higher is easier to trace; 0 is a perfect operation). No effect that does nothing at run time: SET_CRISIS
##   succession (only REMOVE_HEAD starts one), and SET_CRISIS or CLEAR_CRISIS on a threshold crisis
##   (fragmented military, isolated, paralysed).
## - Every consequence's political effects and harm are valid; harm uses `leverage` only with DELIBERATE.
## - No digit in any player-facing text: report text, rumours, phrases, titles, vulnerability texts and
##   family names (Q-51).

const RecruitLint := preload("res://tests/m10/content_recruit_lint.gd")
const QuestLint := preload("res://tests/m7/content_quest_lint.gd")
const E := PoliticalEffectData.Type
const C := PoliticalConditionData.Type
const DIGIT := "[0-9]"
const PLACEHOLDER := "\\{[^}]*\\}"
const FAMILY := "{family}"
const OTHER := "{other}"
const FIGURE_SUPPORT_MAX := 2
const MIN_APPROACHES := 3
## Q-61: an attack's exposure, 0 (a perfect operation) to 5; it is traced when the victim's Intelligence plus
## its exposure reaches the trace threshold (6). Adrian's attacks are never traced, but use the same scale.
const MAX_EXPOSURE := Politics.EXPOSURE_MAX
## Crises the threshold check places and lifts every dawn: an authored SET_CRISIS or CLEAR_CRISIS on one is
## undone the same dawn.
const THRESHOLD_CRISES: Array[StringName] = [Politics.FRAGMENTED_MILITARY, Politics.ISOLATED, Politics.PARALYSED]

## The fields each type uses; any other field set away from its default is reported. RECORD_ATTACK uses
## `other` only when framed (checked on its own).
const EFFECT_FIELDS: Dictionary[PoliticalEffectData.Type, Array] = {
	PoliticalEffectData.Type.CHANGE_ATTRIBUTE: ["family", "subject", "amount"],
	PoliticalEffectData.Type.DISRUPT_ATTRIBUTE: ["family", "subject", "amount", "nights"],
	PoliticalEffectData.Type.SHIFT_RELATION: ["family", "other", "amount"],
	PoliticalEffectData.Type.SET_STANDING: ["family", "value"],
	PoliticalEffectData.Type.ADD_REPUTATION: ["subject", "amount"],
	PoliticalEffectData.Type.REMOVE_FIGURE: ["subject"],
	PoliticalEffectData.Type.COMPROMISE_FIGURE: ["subject"],
	PoliticalEffectData.Type.REMOVE_HEAD: ["family"],
	PoliticalEffectData.Type.SET_CRISIS: ["family", "subject", "nights"],
	PoliticalEffectData.Type.CLEAR_CRISIS: ["family", "subject"],
	PoliticalEffectData.Type.RECORD_INTEL: ["family"],
	PoliticalEffectData.Type.SET_INFORMANT: ["family", "amount"],
	PoliticalEffectData.Type.SET_DOUBLE_AGENT: ["family", "amount"],
	PoliticalEffectData.Type.RECORD_ATTACK: ["family", "other", "value", "amount"],
}
const CONDITION_FIELDS: Dictionary[PoliticalConditionData.Type, Array] = {
	PoliticalConditionData.Type.ATTRIBUTE_AT_LEAST: ["family", "subject", "amount"],
	PoliticalConditionData.Type.RELATION_IN: ["family", "other", "values"],
	PoliticalConditionData.Type.STANDING_IN: ["family", "values"],
	PoliticalConditionData.Type.REPUTATION_LEVEL_IN: ["subject", "values"],
	PoliticalConditionData.Type.HARM_BAND_IN: ["values"],
	PoliticalConditionData.Type.CRISIS_ACTIVE: ["family", "subject"],
	PoliticalConditionData.Type.FIGURE_STATE_IN: ["subject", "values"],
	PoliticalConditionData.Type.FIGURE_REPLACEMENT_IN: ["subject", "values"],
	PoliticalConditionData.Type.HEAD_STATE_IN: ["family", "values"],
	PoliticalConditionData.Type.NOTORIETY_AT_LEAST: ["amount"],
	PoliticalConditionData.Type.UNSOLVED_ATTACK_ON: ["family"],
}
## Each `*_IN` condition's vocabulary, by type.
const CONDITION_VALUES: Dictionary[PoliticalConditionData.Type, Array] = {
	PoliticalConditionData.Type.RELATION_IN: Politics.RELATIONS,
	PoliticalConditionData.Type.STANDING_IN: Politics.STANDINGS,
	PoliticalConditionData.Type.REPUTATION_LEVEL_IN: Politics.LEVELS,
	PoliticalConditionData.Type.HARM_BAND_IN: Politics.HARM_BANDS,
	PoliticalConditionData.Type.FIGURE_STATE_IN: Politics.FIGURE_STATES,
	PoliticalConditionData.Type.FIGURE_REPLACEMENT_IN: Politics.REPLACEMENTS,
	PoliticalConditionData.Type.HEAD_STATE_IN: Politics.HEAD_STATES,
}
## AssessmentPhraseData.Kind → the keys it must cover (ATTRIBUTE also covers every value 0–5).
const PHRASE_KEYS: Dictionary[AssessmentPhraseData.Kind, Array] = {
	AssessmentPhraseData.Kind.ATTRIBUTE: Politics.ATTRIBUTES,
	AssessmentPhraseData.Kind.RELATION: Politics.RELATIONS,
	AssessmentPhraseData.Kind.CRISIS: Politics.CRISES,
	AssessmentPhraseData.Kind.STANDING: Politics.STANDINGS,
	AssessmentPhraseData.Kind.REACTION: Politics.CATEGORIES,
	AssessmentPhraseData.Kind.HEAD: Politics.HEAD_STATES,
}

var content: PoliticsContent
var consequences: ConsequenceRegistry
var operations: OperationRegistry
## Checks story conditions: recruit types itself, the M7 types through the quest lint.
var conditions: RecruitLint
var _digit := RegEx.create_from_string(DIGIT)
var _placeholder := RegEx.create_from_string(PLACEHOLDER)


func _init(politics_content: PoliticsContent, operation_registry: OperationRegistry, condition_lint: RecruitLint) -> void:
	content = politics_content
	operations = operation_registry
	conditions = condition_lint
	consequences = condition_lint.consequences


func check_all() -> PackedStringArray:
	var problems := check_families()
	problems.append_array(check_figures())
	problems.append_array(check_events())
	problems.append_array(check_rumours())
	problems.append_array(check_phrases())
	problems.append_array(check_consequences())
	return problems


func check_families() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen: Array[StringName] = []
	for family: FamilyData in content.families:
		if family == null:
			problems.append("families: an empty slot")
			continue
		var where := "family '%s'" % family.id
		if not family.id in Politics.FAMILIES:
			problems.append("%s: is not one of the four families" % where)
		elif family.id in seen:
			problems.append("%s: is listed more than once" % where)
		seen.append(family.id)
		_text(family.display_name, "%s display name" % where, problems)
		for attribute: StringName in Politics.ATTRIBUTES:
			if not family.start_attributes.has(attribute):
				problems.append("%s: attribute '%s' is not listed" % [where, attribute])
			elif not _in_range(family.start_attributes[attribute]):
				problems.append("%s: attribute '%s' is %d, outside 0 to 5" % [where, attribute, family.start_attributes[attribute]])
		for attribute: StringName in family.start_attributes:
			if not attribute in Politics.ATTRIBUTES:
				problems.append("%s: '%s' is not an attribute" % [where, attribute])
	for id: StringName in Politics.FAMILIES:
		if not id in seen:
			problems.append("families: '%s' is missing" % id)
	var pairs: Array[String] = []
	for i: int in Politics.FAMILIES.size():
		for j: int in range(i + 1, Politics.FAMILIES.size()):
			pairs.append(Politics.pair_key(Politics.FAMILIES[i], Politics.FAMILIES[j]))
	for pair: String in pairs:
		if not content.start_relations.has(pair):
			problems.append("start relations: the pair '%s' is missing" % pair)
		elif not content.start_relations[pair] in Politics.RELATIONS:
			problems.append("start relations: '%s' is not a relation state (pair '%s')" % [content.start_relations[pair], pair])
	for pair: String in content.start_relations:
		if not pair in pairs:
			problems.append("start relations: '%s' is not a family pair (Politics.pair_key)" % pair)
	return problems


func check_figures() -> PackedStringArray:
	var problems := PackedStringArray()
	QuestLint._unique("key figures", _ids(content.figures), "kf_", problems)
	for figure: KeyFigureData in content.figures:
		if figure == null:
			continue
		var where := "key figure '%s'" % figure.id
		_family_ref(figure.family, where, problems)
		_text(figure.title, "%s title" % where, problems)
		_text(figure.vulnerability_text, "%s vulnerability text" % where, problems)
		if figure.supports.is_empty():
			problems.append("%s: supports no attribute" % where)
		for attribute: StringName in figure.supports:
			if not attribute in Politics.ATTRIBUTES:
				problems.append("%s: supports '%s', which is not an attribute" % [where, attribute])
			if figure.supports[attribute] < 1 or figure.supports[attribute] > FIGURE_SUPPORT_MAX:
				problems.append("%s: supports '%s' by %d; it must be 1 or 2" % [where, attribute, figure.supports[attribute]])
		if figure.replacement_delay_nights < 1:
			problems.append("%s: its replacement delay must be at least 1 night" % where)
		var approaches: Array[StringName] = []
		for approach: StringName in figure.approaches:
			if approach in approaches:
				problems.append("%s: approach '%s' is listed more than once" % [where, approach])
				continue
			if not operations.has(approach):
				problems.append("%s: approach '%s' is not in the operation registry" % [where, approach])
			approaches.append(approach)
		if approaches.size() < MIN_APPROACHES:
			problems.append("%s: needs at least %d approaches (Q-45), it has %d" % [where, MIN_APPROACHES, approaches.size()])
	return problems


func check_events() -> PackedStringArray:
	var problems := PackedStringArray()
	QuestLint._unique("family events", _ids(content.events), "fe_", problems)
	var covered: Array[StringName] = []
	for event: FamilyEventData in content.events:
		if event == null:
			continue
		var where := "family event '%s'" % event.id
		if not event.category in Politics.CATEGORIES:
			problems.append("%s: '%s' is not an event category" % [where, event.category])
		covered.append(event.category)
		if not event.family.is_empty():
			_family_ref(event.family, where, problems)
		elif event.during_succession:
			problems.append("%s: a shared event can't belong to a succession; name its family" % where)
		if event.cooldown_nights < 0:
			problems.append("%s: its cooldown must not be negative" % where)
		_text(event.report_text, "%s report text" % where, problems)
		_check_conditions(event.conditions, event.political_conditions, where, problems)
		for effect: PoliticalEffectData in event.effects:
			problems.append_array(check_effect(effect, "%s effect" % where))
		if not event.consequence.is_empty():
			var bundle := consequences.find(event.consequence)
			if bundle == null:
				problems.append("%s: unknown consequence '%s'" % [where, event.consequence])
			elif not (bundle.political_effects.is_empty() and bundle.harm.is_empty()):
				problems.append("%s: consequence '%s' has political effects or harm; an event's consequence holds story effects only"
						% [where, event.consequence])
	for category: StringName in Politics.CATEGORIES:
		if not category in covered:
			problems.append("family events: no event in category '%s'" % category)
	return problems


func check_rumours() -> PackedStringArray:
	var problems := PackedStringArray()
	QuestLint._unique("rumours", _ids(content.rumours), "rm_", problems)
	for rumour: RumourData in content.rumours:
		if rumour == null:
			continue
		var where := "rumour '%s'" % rumour.id
		_text(rumour.text, "%s text" % where, problems)
		if rumour.cooldown_nights < 1:
			problems.append("%s: its cooldown must be at least 1 dawn" % where)
		# M14 §4G: a rumour's consequence (a lead's start) holds story effects only, like an event's.
		if not rumour.consequence.is_empty():
			var bundle := consequences.find(rumour.consequence)
			if bundle == null:
				problems.append("%s: unknown consequence '%s'" % [where, rumour.consequence])
			elif not bundle.political_effects.is_empty() or not bundle.harm.is_empty():
				problems.append("%s: consequence '%s' has political effects or harm; a rumour's consequence holds story "
						% [where, rumour.consequence] + "effects only")
		_check_conditions(rumour.conditions, rumour.political_conditions, where, problems)
	return problems


func check_phrases() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen: Dictionary[String, bool] = {}
	for phrase: AssessmentPhraseData in content.phrases:
		if phrase == null:
			problems.append("phrases: an empty slot")
			continue
		var key := phrase_key(phrase.kind, phrase.key, phrase.value)
		var where := "phrase (%s)" % key
		if not PHRASE_KEYS.has(phrase.kind):
			problems.append("%s: not a phrase kind" % where)
			continue
		if not phrase.key in PHRASE_KEYS[phrase.kind]:
			problems.append("%s: '%s' is not a valid %s key" % [where, phrase.key, _kind_name(phrase.kind)])
		if phrase.kind == AssessmentPhraseData.Kind.ATTRIBUTE and not _in_range(phrase.value):
			problems.append("%s: value %d is outside 0 to 5" % [where, phrase.value])
		elif phrase.kind != AssessmentPhraseData.Kind.ATTRIBUTE and phrase.value != 0:
			problems.append("%s: sets a value, which only ATTRIBUTE phrases use" % where)
		if seen.has(key):
			problems.append("%s: is listed more than once" % where)
		seen[key] = true
		_text(phrase.specific, "%s specific text" % where, problems)
		_text(phrase.vague, "%s vague text" % where, problems, true)
		for text: String in [phrase.specific, phrase.vague]:
			for found: RegExMatch in _placeholder.search_all(text):
				var name := found.get_string()
				if name != FAMILY and not (name == OTHER and phrase.kind == AssessmentPhraseData.Kind.RELATION):
					problems.append("%s: placeholder %s is not allowed here" % [where, name])
	for kind: AssessmentPhraseData.Kind in PHRASE_KEYS:
		for key: StringName in PHRASE_KEYS[kind]:
			var values: Array = range(Politics.ATTRIBUTE_MIN, Politics.ATTRIBUTE_MAX + 1) \
					if kind == AssessmentPhraseData.Kind.ATTRIBUTE else [0]
			for value: int in values:
				if not seen.has(phrase_key(kind, key, value)):
					problems.append("phrases: none for %s" % phrase_key(kind, key, value))
	return problems


## Every consequence in the registry: its political effects and its harm.
func check_consequences() -> PackedStringArray:
	var problems := PackedStringArray()
	for bundle: ConsequenceData in consequences.consequences:
		if bundle == null:
			continue
		var where := "consequence '%s'" % bundle.id
		for effect: PoliticalEffectData in bundle.political_effects:
			problems.append_array(check_effect(effect, where))
		for harm: HarmEventData in bundle.harm:
			problems.append_array(check_harm(harm, where))
	return problems


func check_effect(effect: PoliticalEffectData, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if effect == null:
		problems.append("%s: an empty effect slot" % where)
		return problems
	if not EFFECT_FIELDS.has(effect.type):
		problems.append("%s: %d is not a political effect type" % [where, effect.type])
		return problems
	where = "%s %s" % [where, PoliticalEffectData.Type.keys()[effect.type]]
	_unused_fields(effect, EFFECT_FIELDS[effect.type], where, problems)
	if "family" in EFFECT_FIELDS[effect.type]:
		_family_ref(effect.family, where, problems)
	match effect.type:
		E.CHANGE_ATTRIBUTE, E.DISRUPT_ATTRIBUTE:
			_vocab(effect.subject, Politics.ATTRIBUTES, "an attribute", where, problems)
			if effect.amount == 0 or (effect.type == E.DISRUPT_ATTRIBUTE and effect.amount < 0):
				problems.append("%s: needs an amount %s" % [where, "above 0" if effect.type == E.DISRUPT_ATTRIBUTE else "other than 0"])
			if effect.type == E.DISRUPT_ATTRIBUTE and effect.nights < 1:
				problems.append("%s: needs nights of at least 1" % where)
		E.SHIFT_RELATION:
			_other_family(effect.family, effect.other, where, problems)
			if effect.amount == 0:
				problems.append("%s: needs an amount other than 0" % where)
		E.SET_STANDING:
			_vocab(effect.value, Politics.STANDINGS, "a standing", where, problems)
		E.ADD_REPUTATION:
			_vocab(effect.subject, Politics.REPUTATIONS, "a reputation", where, problems)
			if effect.amount <= 0:
				problems.append("%s: needs an amount above 0" % where)
		E.REMOVE_FIGURE, E.COMPROMISE_FIGURE:
			_figure_ref(effect.subject, where, problems)
		E.SET_CRISIS, E.CLEAR_CRISIS:
			_vocab(effect.subject, Politics.CRISES, "a crisis", where, problems)
			if effect.type == E.SET_CRISIS and effect.subject == Politics.SUCCESSION:
				problems.append("%s: does nothing; only REMOVE_HEAD starts a succession" % where)
			elif effect.subject in THRESHOLD_CRISES:
				problems.append("%s: does nothing; '%s' follows its threshold, which undoes it the same dawn"
						% [where, effect.subject])
			if effect.nights < 0:
				problems.append("%s: nights must not be negative" % where)
		E.SET_INFORMANT, E.SET_DOUBLE_AGENT:
			if effect.amount != 0 and effect.amount != 1:
				problems.append("%s: amount must be 1 (has) or 0 (loses), not %d" % [where, effect.amount])
		E.RECORD_ATTACK:
			_vocab(effect.value, Politics.ATTRIBUTIONS, "an attribution", where, problems)
			if effect.value == Politics.BY_FRAMED:
				if effect.other.is_empty():
					problems.append("%s: a framed attack needs the framed family in 'other'" % where)
				else:
					_other_family(effect.family, effect.other, where, problems)
			elif not effect.other.is_empty():
				problems.append("%s: names a framed family, but the attack is not framed" % where)
			if effect.amount < 0 or effect.amount > MAX_EXPOSURE:
				problems.append("%s: exposure %d is outside 0 to %d" % [where, effect.amount, MAX_EXPOSURE])
	return problems


func check_political_condition(condition: PoliticalConditionData, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if condition == null:
		problems.append("%s: an empty political condition slot" % where)
		return problems
	if not CONDITION_FIELDS.has(condition.type):
		problems.append("%s: %d is not a political condition type" % [where, condition.type])
		return problems
	where = "%s %s" % [where, PoliticalConditionData.Type.keys()[condition.type]]
	_unused_fields(condition, CONDITION_FIELDS[condition.type], where, problems)
	if "family" in CONDITION_FIELDS[condition.type]:
		_family_ref(condition.family, where, problems)
	if CONDITION_VALUES.has(condition.type):
		if condition.values.is_empty():
			problems.append("%s: lists no values" % where)
		for value: StringName in condition.values:
			if not value in CONDITION_VALUES[condition.type]:
				problems.append("%s: '%s' is not valid here" % [where, value])
	match condition.type:
		C.ATTRIBUTE_AT_LEAST:
			_vocab(condition.subject, Politics.ATTRIBUTES, "an attribute", where, problems)
			if not _in_range(condition.amount):
				problems.append("%s: amount %d is outside 0 to 5" % [where, condition.amount])
		C.RELATION_IN:
			_other_family(condition.family, condition.other, where, problems)
		C.REPUTATION_LEVEL_IN:
			_vocab(condition.subject, Politics.REPUTATIONS, "a reputation", where, problems)
		C.CRISIS_ACTIVE:
			_vocab(condition.subject, Politics.CRISES, "a crisis", where, problems)
		C.FIGURE_STATE_IN, C.FIGURE_REPLACEMENT_IN:
			_figure_ref(condition.subject, where, problems)
		C.NOTORIETY_AT_LEAST:
			if condition.amount < 1:
				problems.append("%s: needs an amount of at least 1" % where)
	return problems


## Q-58: leverage counts only as deliberate targeting.
func check_harm(harm: HarmEventData, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if harm == null:
		problems.append("%s: an empty harm slot" % where)
		return problems
	if not harm.severity in HarmEventData.Severity.values():
		problems.append("%s harm: %d is not a severity" % [where, harm.severity])
	if not harm.intent in HarmEventData.Intent.values():
		problems.append("%s harm: %d is not an intent" % [where, harm.intent])
	if harm.circumstance < -2 or harm.circumstance > 2:
		problems.append("%s harm: circumstance %d is outside -2 to 2" % [where, harm.circumstance])
	if harm.leverage and harm.intent != HarmEventData.Intent.DELIBERATE:
		problems.append("%s harm: leverage is always deliberate (Q-58); its intent must be DELIBERATE" % where)
	return problems


## A story condition: INTEL_TIER_IN here, everything else through the recruit lint.
func check_condition(condition: ConditionData, where: String) -> PackedStringArray:
	if condition == null or condition.type != ConditionData.Type.INTEL_TIER_IN:
		return conditions.check_condition(condition, where)
	var problems := PackedStringArray()
	_family_ref(condition.subject, where, problems)
	if condition.values.is_empty():
		problems.append("%s: intelligence condition on '%s' lists no tiers" % [where, condition.subject])
	for value: StringName in condition.values:
		_vocab(value, Politics.TIERS, "an intelligence tier", where, problems)
	return problems


static func phrase_key(kind: int, key: StringName, value: int) -> String:
	var name: String = AssessmentPhraseData.Kind.keys()[kind] if kind >= 0 and kind < AssessmentPhraseData.Kind.size() else str(kind)
	return "%s %s %d" % [name, key, value] if kind == AssessmentPhraseData.Kind.ATTRIBUTE else "%s %s" % [name, key]


# --- Helpers --------------------------------------------------------------------------------------------

func _check_conditions(story: Array[ConditionData], political: Array[PoliticalConditionData], where: String,
		problems: PackedStringArray) -> void:
	for condition: ConditionData in story:
		problems.append_array(check_condition(condition, "%s conditions" % where))
	for condition: PoliticalConditionData in political:
		problems.append_array(check_political_condition(condition, "%s political_conditions" % where))


## Player-facing text: present (unless `may_be_empty`) and without digits (Q-51).
func _text(text: String, where: String, problems: PackedStringArray, may_be_empty: bool = false) -> void:
	if text.strip_edges().is_empty():
		if not may_be_empty:
			problems.append("%s: is empty" % where)
	elif _digit.search(text) != null:
		problems.append("%s: has a digit; player-facing text never shows a number (Q-51)" % where)


func _unused_fields(resource: Resource, used: Array, where: String, problems: PackedStringArray) -> void:
	var fields: Array[String] = ["family", "other", "subject", "amount"]
	fields.append_array(["values"] if resource is PoliticalConditionData else ["value", "nights"])
	for field: String in fields:
		var set_value: Variant = resource.get(field)
		var is_default: bool = set_value == 0 if set_value is int else (set_value as Variant).is_empty()
		if not field in used and not is_default:
			problems.append("%s: sets '%s', which this type does not use" % [where, field])


func _family_ref(family: StringName, where: String, problems: PackedStringArray) -> void:
	_vocab(family, Politics.FAMILIES, "a family", where, problems)


func _other_family(family: StringName, other: StringName, where: String, problems: PackedStringArray) -> void:
	_vocab(other, Politics.FAMILIES, "a family", where, problems)
	if other == family:
		problems.append("%s: 'other' is the same family as 'family'" % where)


func _figure_ref(figure: StringName, where: String, problems: PackedStringArray) -> void:
	if content.find_figure(figure) == null:
		problems.append("%s: '%s' is not a key figure" % [where, figure])


static func _vocab(value: StringName, allowed: Array, what: String, where: String, problems: PackedStringArray) -> void:
	if not value in allowed:
		problems.append("%s: '%s' is not %s" % [where, value, what])


static func _in_range(value: int) -> bool:
	return value >= Politics.ATTRIBUTE_MIN and value <= Politics.ATTRIBUTE_MAX


static func _kind_name(kind: int) -> String:
	return AssessmentPhraseData.Kind.keys()[kind]


static func _ids(list: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: Resource in list:
		ids.append(entry.get(&"id") if entry != null else &"")
	return ids

