extends GdUnitTestSuite
## The factions content lint (tests/m11/content_factions_lint.gd) over the real politics content and
## registries; then one of each problem planted in content built here, each expected in the report, so the
## lint is shown to fail when content is wrong; and the valid shapes the rules must let through (a framed
## attack, deliberate leverage, an intelligence condition), which the real content doesn't all use.

const Lint := preload("res://tests/m11/content_factions_lint.gd")
const RecruitLint := preload("res://tests/m10/content_recruit_lint.gd")
const E := PoliticalEffectData.Type
const C := PoliticalConditionData.Type
const K := AssessmentPhraseData.Kind


func test_the_real_content_passes() -> void:
	var lint := _real_lint()
	assert_int(lint.content.families.size()).is_equal(4)
	assert_int(lint.content.events.size()).is_greater_equal(6)
	var problems := lint.check_all()
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_the_lint_reports_every_planted_family_and_relation_problem() -> void:
	var lint := _real_lint()
	var veyr := _family(Politics.VEYR, "House 7")
	veyr.start_attributes.erase(Politics.STABILITY)
	veyr.start_attributes[Politics.INFLUENCE] = 6
	veyr.start_attributes[&"charm"] = 1
	lint.content = PoliticsContent.new()
	lint.content.families = [veyr, _family(Politics.VEYR, "House Veyr"), _family(&"family_x", "House X"),
			_family(Politics.DRAVEN, ""), _family(Politics.MORVANE, "House Morvane"), null]
	lint.content.start_relations = {
		Politics.pair_key(Politics.VEYR, Politics.DRAVEN): &"friendly",
		"family_veyr|family_x": Politics.NEUTRAL,
	}
	_expect(lint.check_families(), [
		"families: an empty slot",
		"family 'family_veyr' display name: has a digit; player-facing text never shows a number",
		"family 'family_veyr': attribute 'stability' is not listed",
		"family 'family_veyr': attribute 'influence' is 6, outside 0 to 5",
		"family 'family_veyr': 'charm' is not an attribute",
		"family 'family_veyr': is listed more than once",
		"family 'family_x': is not one of the four families",
		"family 'family_draven' display name: is empty",
		"families: 'family_sable' is missing",
		"start relations: 'friendly' is not a relation state (pair 'family_draven|family_veyr')",
		"start relations: the pair 'family_morvane|family_sable' is missing",
		"start relations: 'family_veyr|family_x' is not a family pair",
	])


func test_the_lint_reports_every_planted_figure_problem() -> void:
	var lint := _real_lint()
	var twice := KeyFigureData.new()
	twice.id = &"kf_x_twice"
	twice.family = &"family_x"
	twice.vulnerability_text = "Keeps two secrets, or 2."
	twice.supports = {&"charm": 1, Politics.MILITARY: 3}
	twice.replacement_delay_nights = 0
	twice.approaches = [&"op_x_missing", &"op_demo_watch_quay", &"op_demo_watch_quay"]
	var unprefixed := KeyFigureData.new()
	unprefixed.id = &"x_figure"
	unprefixed.family = Politics.DRAVEN
	unprefixed.title = "the x figure"
	unprefixed.vulnerability_text = "X."
	lint.content = PoliticsContent.new()
	lint.content.figures = [twice, twice, unprefixed]
	_expect(lint.check_figures(), [
		"key figures: 'kf_x_twice' is listed more than once",
		"key figures: 'x_figure' must start with kf_",
		"key figure 'kf_x_twice': 'family_x' is not a family",
		"key figure 'kf_x_twice' title: is empty",
		"key figure 'kf_x_twice' vulnerability text: has a digit",
		"key figure 'kf_x_twice': supports 'charm', which is not an attribute",
		"key figure 'kf_x_twice': supports 'military' by 3; it must be 1 or 2",
		"key figure 'kf_x_twice': its replacement delay must be at least 1 night",
		"key figure 'kf_x_twice': approach 'op_x_missing' is not in the operation registry",
		"key figure 'kf_x_twice': approach 'op_demo_watch_quay' is listed more than once",
		"key figure 'kf_x_twice': needs at least 3 approaches (Q-45), it has 2",
		"key figure 'x_figure': supports no attribute",
		"key figure 'x_figure': needs at least 3 approaches (Q-45), it has 0",
	])


func test_the_lint_reports_every_planted_event_problem() -> void:
	var lint := _real_lint()
	var political := ConsequenceData.new()
	political.id = &"csq_x_political"
	political.political_effects = [_effect(E.RECORD_INTEL, Politics.DRAVEN)]
	lint.consequences = ConsequenceRegistry.new()
	lint.consequences.consequences = [political]
	var twice := _event(&"fe_x_twice", &"plot", &"family_x")
	twice.cooldown_nights = -1
	twice.report_text = ""
	twice.consequence = &"csq_x_missing"
	twice.conditions = [_story(ConditionData.Type.FLAG_SET, &"flag_x_missing"),
			_story(ConditionData.Type.INTEL_TIER_IN, &"family_x", [&"perfect"]),
			_story(ConditionData.Type.INTEL_TIER_IN, Politics.DRAVEN)]
	var shared := _event(&"x_event", Politics.INVESTIGATE, &"")
	shared.during_succession = true
	shared.report_text = "Draven loses 1 soldier."
	shared.consequence = &"csq_x_political"
	lint.content = PoliticsContent.new()
	lint.content.events = [twice, twice, shared]
	_expect(lint.check_events(), [
		"family events: 'fe_x_twice' is listed more than once",
		"family events: 'x_event' must start with fe_",
		"family event 'fe_x_twice': 'plot' is not an event category",
		"family event 'fe_x_twice': 'family_x' is not a family",
		"family event 'fe_x_twice': its cooldown must not be negative",
		"family event 'fe_x_twice' report text: is empty",
		"family event 'fe_x_twice': unknown consequence 'csq_x_missing'",
		"family event 'fe_x_twice' conditions: condition on unregistered flag 'flag_x_missing'",
		"family event 'fe_x_twice' conditions: 'family_x' is not a family",
		"family event 'fe_x_twice' conditions: 'perfect' is not an intelligence tier",
		"family event 'fe_x_twice' conditions: intelligence condition on 'family_draven' lists no tiers",
		"family event 'x_event': a shared event can't belong to a succession; name its family",
		"family event 'x_event' report text: has a digit",
		"family event 'x_event': consequence 'csq_x_political' has political effects or harm",
		"family events: no event in category 'retaliate'",
		"family events: no event in category 'react'",
	])


func test_the_lint_reports_every_planted_political_condition_problem() -> void:
	var lint := _real_lint()
	var bad_type := PoliticalConditionData.new()
	bad_type.set(&"type", 99)
	var where := "x"
	var text := "\n".join(PackedStringArray([
		"\n".join(lint.check_political_condition(_cond(C.ATTRIBUTE_AT_LEAST, Politics.DRAVEN, &"", &"charm", [], 7), where)),
		"\n".join(lint.check_political_condition(_cond(C.ATTRIBUTE_AT_LEAST, &"family_x", &"", Politics.MILITARY), where)),
		"\n".join(lint.check_political_condition(_cond(C.RELATION_IN, Politics.DRAVEN, Politics.DRAVEN), where)),
		"\n".join(lint.check_political_condition(_cond(C.STANDING_IN, Politics.SABLE, &"", &"", [&"friendly"]), where)),
		"\n".join(lint.check_political_condition(_cond(C.REPUTATION_LEVEL_IN, &"", &"", &"saint", [&"famous"]), where)),
		"\n".join(lint.check_political_condition(_cond(C.HARM_BAND_IN, Politics.VEYR, &"", &"", [&"awful"]), where)),
		"\n".join(lint.check_political_condition(_cond(C.CRISIS_ACTIVE, Politics.VEYR, &"", &"plague"), where)),
		"\n".join(lint.check_political_condition(_cond(C.FIGURE_STATE_IN, &"", &"", &"kf_x_missing", [&"dead"]), where)),
		"\n".join(lint.check_political_condition(_cond(C.FIGURE_REPLACEMENT_IN, &"", &"", &"kf_demo_lieutenant", [&"better"]), where)),
		"\n".join(lint.check_political_condition(_cond(C.HEAD_STATE_IN, Politics.MORVANE, &"", &"", [&"exiled"]), where)),
		"\n".join(lint.check_political_condition(_cond(C.NOTORIETY_AT_LEAST, &"", &"", &"", [], 0), where)),
		"\n".join(lint.check_political_condition(_cond(C.UNSOLVED_ATTACK_ON, Politics.DRAVEN, &"", &"", [], 2), where)),
		"\n".join(lint.check_political_condition(null, where)),
		"\n".join(lint.check_political_condition(bad_type, where)),
	]))
	for expected: String in [
		"x ATTRIBUTE_AT_LEAST: 'charm' is not an attribute",
		"x ATTRIBUTE_AT_LEAST: amount 7 is outside 0 to 5",
		"x ATTRIBUTE_AT_LEAST: 'family_x' is not a family",
		"x RELATION_IN: 'other' is the same family as 'family'",
		"x RELATION_IN: lists no values",
		"x STANDING_IN: 'friendly' is not valid here",
		"x REPUTATION_LEVEL_IN: 'saint' is not a reputation",
		"x REPUTATION_LEVEL_IN: 'famous' is not valid here",
		"x HARM_BAND_IN: sets 'family', which this type does not use",
		"x HARM_BAND_IN: 'awful' is not valid here",
		"x CRISIS_ACTIVE: 'plague' is not a crisis",
		"x FIGURE_STATE_IN: 'kf_x_missing' is not a key figure",
		"x FIGURE_STATE_IN: 'dead' is not valid here",
		"x FIGURE_REPLACEMENT_IN: 'better' is not valid here",
		"x HEAD_STATE_IN: 'exiled' is not valid here",
		"x NOTORIETY_AT_LEAST: needs an amount of at least 1",
		"x UNSOLVED_ATTACK_ON: sets 'amount', which this type does not use",
		"x: an empty political condition slot",
		"x: 99 is not a political condition type",
	]:
		assert_str(text).contains(expected)
	# "At most 1" is written as a negated ATTRIBUTE_AT_LEAST 2, and the lint accepts it.
	var at_most := _cond(C.ATTRIBUTE_AT_LEAST, Politics.MORVANE, &"", Politics.STABILITY, [], 2)
	at_most.negate = true
	assert_array(Array(lint.check_political_condition(at_most, where))).is_empty()


func test_the_lint_reports_every_planted_effect_problem() -> void:
	var lint := _real_lint()
	var bad_type := PoliticalEffectData.new()
	bad_type.set(&"type", 99)
	var effects: Array[PoliticalEffectData] = [
		_effect(E.CHANGE_ATTRIBUTE, Politics.DRAVEN, &"", Politics.MILITARY),
		_effect(E.DISRUPT_ATTRIBUTE, Politics.DRAVEN, &"", &"charm", &"", -1),
		_effect(E.SHIFT_RELATION, Politics.DRAVEN, Politics.DRAVEN),
		_effect(E.SET_STANDING, &"family_x", &"", &"", &"friendly"),
		_effect(E.ADD_REPUTATION, &"", &"", &"saint"),
		_effect(E.REMOVE_FIGURE, &"", &"", &"kf_x_missing"),
		_effect(E.SET_CRISIS, Politics.VEYR, &"", &"plague", &"", 0, -1),
		_effect(E.SET_INFORMANT, Politics.SABLE, &"", &"", &"", 2),
		_effect(E.RECORD_ATTACK, Politics.DRAVEN, &"", &"", Politics.BY_FRAMED, 3),
		_effect(E.RECORD_ATTACK, Politics.DRAVEN, Politics.MORVANE, &"", Politics.BY_UNKNOWN, -1),
		_effect(E.RECORD_ATTACK, Politics.SABLE, &"", &"", Politics.BY_FRAMED, 6),
		_effect(E.RECORD_ATTACK, Politics.DRAVEN, &"", &"", &"rumour", 2),
		_effect(E.RECORD_INTEL, Politics.DRAVEN, &"", Politics.MILITARY),
		_effect(E.SET_CRISIS, Politics.MORVANE, &"", Politics.SUCCESSION),
		_effect(E.SET_CRISIS, Politics.DRAVEN, &"", Politics.FRAGMENTED_MILITARY),
		_effect(E.CLEAR_CRISIS, Politics.VEYR, &"", Politics.ISOLATED),
		_effect(E.SET_CRISIS, Politics.SABLE, &"", Politics.PARALYSED, &"", 0, 2),
		null,
		bad_type,
	]
	var problems := PackedStringArray()
	for effect: PoliticalEffectData in effects:
		problems.append_array(lint.check_effect(effect, "x"))
	_expect(problems, [
		"x CHANGE_ATTRIBUTE: needs an amount other than 0",
		"x DISRUPT_ATTRIBUTE: 'charm' is not an attribute",
		"x DISRUPT_ATTRIBUTE: needs an amount above 0",
		"x DISRUPT_ATTRIBUTE: needs nights of at least 1",
		"x SHIFT_RELATION: 'other' is the same family as 'family'",
		"x SHIFT_RELATION: needs an amount other than 0",
		"x SET_STANDING: 'family_x' is not a family",
		"x SET_STANDING: 'friendly' is not a standing",
		"x ADD_REPUTATION: 'saint' is not a reputation",
		"x ADD_REPUTATION: needs an amount above 0",
		"x REMOVE_FIGURE: 'kf_x_missing' is not a key figure",
		"x SET_CRISIS: 'plague' is not a crisis",
		"x SET_CRISIS: nights must not be negative",
		"x SET_INFORMANT: amount must be 1 (has) or 0 (loses), not 2",
		"x RECORD_ATTACK: a framed attack needs the framed family in 'other'",
		"x RECORD_ATTACK: names a framed family, but the attack is not framed",
		"x RECORD_ATTACK: exposure -1 is outside 0 to 5",
		"x RECORD_ATTACK: exposure 6 is outside 0 to 5",
		"x RECORD_ATTACK: 'rumour' is not an attribution",
		"x RECORD_INTEL: sets 'subject', which this type does not use",
		"x SET_CRISIS: does nothing; only REMOVE_HEAD starts a succession",
		"x SET_CRISIS: does nothing; 'fragmented_military' follows its threshold, which undoes it the same dawn",
		"x CLEAR_CRISIS: does nothing; 'isolated' follows its threshold",
		"x SET_CRISIS: does nothing; 'paralysed' follows its threshold",
		"x: an empty effect slot",
		"x: 99 is not a political effect type",
	])


func test_the_lint_reports_every_planted_rumour_phrase_and_harm_problem() -> void:
	var lint := _real_lint()
	var rumour := RumourData.new()
	rumour.id = &"rm_x_twice"
	rumour.cooldown_nights = 0
	rumour.conditions = [_story(ConditionData.Type.FLAG_SET, &"flag_x_missing")]
	rumour.political_conditions = [_cond(C.HARM_BAND_IN, &"", &"", &"", [&"awful"])]
	var counted := RumourData.new()
	counted.id = &"x_rumour"
	counted.text = "Seen 3 times."
	var relation := _phrase(K.RELATION, Politics.ALLIED, "{family} and {other}.", "They are 2 of a kind.")
	relation.value = 2
	var harm := HarmEventData.new()
	harm.leverage = true
	harm.circumstance = 3
	harm.set(&"severity", 0)
	harm.set(&"intent", 7)
	var harmful := ConsequenceData.new()
	harmful.id = &"csq_x_harm"
	harmful.harm = [harm, null]
	harmful.political_effects = [_effect(E.REMOVE_HEAD, &"family_x")]
	lint.consequences = ConsequenceRegistry.new()
	lint.consequences.consequences = [harmful]
	lint.content = PoliticsContent.new()
	lint.content.rumours = [rumour, rumour, counted]
	lint.content.phrases = [_phrase(K.ATTRIBUTE, Politics.MILITARY, "{family} is X."),
			_phrase(K.ATTRIBUTE, Politics.MILITARY, "{family} is X."), _phrase(K.ATTRIBUTE, &"charm", "X."),
			_phrase(K.ATTRIBUTE, Politics.MILITARY, "X.", "", 6), relation,
			_phrase(K.CRISIS, Politics.SUCCESSION, "", "{other} and {who}."), null]
	var problems := lint.check_rumours()
	problems.append_array(lint.check_phrases())
	problems.append_array(lint.check_consequences())
	_expect(problems, [
		"rumours: 'rm_x_twice' is listed more than once",
		"rumours: 'x_rumour' must start with rm_",
		"rumour 'rm_x_twice' text: is empty",
		"rumour 'rm_x_twice': its cooldown must be at least 1 dawn",
		"rumour 'rm_x_twice' conditions: condition on unregistered flag 'flag_x_missing'",
		"rumour 'rm_x_twice' political_conditions HARM_BAND_IN: 'awful' is not valid here",
		"rumour 'x_rumour' text: has a digit",
		"phrase (ATTRIBUTE military 0): is listed more than once",
		"phrase (ATTRIBUTE charm 0): 'charm' is not a valid ATTRIBUTE key",
		"phrase (ATTRIBUTE military 6): value 6 is outside 0 to 5",
		"phrase (RELATION allied): sets a value, which only ATTRIBUTE phrases use",
		"phrase (RELATION allied) vague text: has a digit",
		"phrase (CRISIS succession) specific text: is empty",
		"phrase (CRISIS succession): placeholder {other} is not allowed here",
		"phrase (CRISIS succession): placeholder {who} is not allowed here",
		"phrases: an empty slot",
		"phrases: none for ATTRIBUTE military 1",
		"phrases: none for STANDING unaware",
		"phrases: none for REACTION react",
		"phrases: none for HEAD succession",
		"consequence 'csq_x_harm' harm: 0 is not a severity",
		"consequence 'csq_x_harm' harm: 7 is not an intent",
		"consequence 'csq_x_harm' harm: circumstance 3 is outside -2 to 2",
		"consequence 'csq_x_harm' harm: leverage is always deliberate (Q-58)",
		"consequence 'csq_x_harm': an empty harm slot",
		"consequence 'csq_x_harm' REMOVE_HEAD: 'family_x' is not a family",
	])
	# {other} belongs in a RELATION phrase.
	assert_str("\n".join(problems)).not_contains("phrase (RELATION allied): placeholder")


## The valid shapes the rules must let through: a framed attack naming its family, an attack by Adrian with
## no exposure, a perfect unknown attack (exposure 0) and one at the top of the scale, deliberate leverage, an intelligence condition on a family, a shared event, a crisis with no end.
func test_the_lint_accepts_well_formed_parts() -> void:
	var lint := _real_lint()
	var problems := PackedStringArray()
	for effect: PoliticalEffectData in [
		_effect(E.RECORD_ATTACK, Politics.DRAVEN, Politics.MORVANE, &"", Politics.BY_FRAMED, 3),
		_effect(E.RECORD_ATTACK, Politics.DRAVEN, &"", &"", Politics.BY_ADRIAN, 0),
		_effect(E.RECORD_ATTACK, Politics.VEYR, &"", &"", Politics.BY_UNKNOWN, 0),
		_effect(E.RECORD_ATTACK, Politics.VEYR, &"", &"", Politics.BY_UNKNOWN, 5),
		_effect(E.SET_CRISIS, Politics.SABLE, &"", Politics.CIVIL_WAR),
		_effect(E.CLEAR_CRISIS, Politics.VEYR, &"", Politics.LOST_TERRITORY),
		_effect(E.SET_DOUBLE_AGENT, Politics.SABLE, &"", &"", &"", 0),
		_effect(E.SHIFT_RELATION, Politics.VEYR, Politics.SABLE, &"", &"", -1),
	]:
		problems.append_array(lint.check_effect(effect, "ok"))
	var leverage := HarmEventData.new()
	leverage.intent = HarmEventData.Intent.DELIBERATE
	leverage.leverage = true
	problems.append_array(lint.check_harm(leverage, "ok"))
	problems.append_array(lint.check_condition(_story(ConditionData.Type.INTEL_TIER_IN, Politics.VEYR,
			[Politics.RELIABLE, Politics.EXCELLENT]), "ok"))
	problems.append_array(lint.check_political_condition(_cond(C.FIGURE_REPLACEMENT_IN, &"", &"", &"kf_demo_lieutenant",
			[Politics.MORE_AGGRESSIVE]), "ok"))
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


# --- Helpers --------------------------------------------------------------------------------------------

func _real_lint() -> Lint:
	var recruit_lint := RecruitLint.new(load(RecruitRegistry.PATH) as RecruitRegistry,
			load(LoyaltyRuleTable.PATH) as LoyaltyRuleTable, load(CharacterRegistry.PATH) as CharacterRegistry,
			load(ConsequenceRegistry.PATH) as ConsequenceRegistry, load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry)
	recruit_lint.flags = load(IdRegistry.FLAGS_PATH) as IdRegistry
	recruit_lint.items = load(ItemRegistry.PATH) as ItemRegistry
	recruit_lint.quests = load(QuestRegistry.PATH) as QuestRegistry
	return Lint.new(load(PoliticsContent.PATH) as PoliticsContent, load(OperationRegistry.PATH) as OperationRegistry,
			recruit_lint)


func _expect(problems: PackedStringArray, expected: Array[String]) -> void:
	var text := "\n".join(problems)
	for line: String in expected:
		assert_str(text).override_failure_message("missing: %s\nin:\n%s" % [line, text]).contains(line)


static func _family(id: StringName, display_name: String) -> FamilyData:
	var family := FamilyData.new()
	family.id = id
	family.display_name = display_name
	for attribute: StringName in Politics.ATTRIBUTES:
		family.start_attributes[attribute] = 3
	return family


static func _event(id: StringName, category: StringName, family: StringName) -> FamilyEventData:
	var event := FamilyEventData.new()
	event.id = id
	event.category = category
	event.family = family
	event.report_text = "X."
	return event


static func _phrase(kind: AssessmentPhraseData.Kind, key: StringName, specific: String, vague: String = "",
		value: int = 0) -> AssessmentPhraseData:
	var phrase := AssessmentPhraseData.new()
	phrase.kind = kind
	phrase.key = key
	phrase.specific = specific
	phrase.vague = vague
	phrase.value = value
	return phrase


static func _story(type: ConditionData.Type, subject: StringName, values: Array[StringName] = []) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = type
	condition.subject = subject
	condition.values = values
	return condition


static func _effect(type: PoliticalEffectData.Type, family: StringName, other: StringName = &"", subject: StringName = &"",
		value: StringName = &"", amount: int = 0, nights: int = 0) -> PoliticalEffectData:
	var effect := PoliticalEffectData.new()
	effect.type = type
	effect.family = family
	effect.other = other
	effect.subject = subject
	effect.value = value
	effect.amount = amount
	effect.nights = nights
	return effect


static func _cond(type: PoliticalConditionData.Type, family: StringName, other: StringName = &"", subject: StringName = &"",
		values: Array[StringName] = [], amount: int = 0) -> PoliticalConditionData:
	var condition := PoliticalConditionData.new()
	condition.type = type
	condition.family = family
	condition.other = other
	condition.subject = subject
	condition.values = values
	condition.amount = amount
	return condition
