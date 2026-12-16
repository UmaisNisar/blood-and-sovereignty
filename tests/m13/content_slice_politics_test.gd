extends GdUnitTestSuite
## The slice's political content as authored (M13 plan H5, H10; docs/quests/quest_slice_factors_books.md field 12
## and "Content contract (ids)"): the per-event and per-rumour rules tests/m11/content_demo_politics_test.gd applies
## to the demo, adapted to the slice (Sable events at priority 10, once only; the shared quiet-morning fallback;
## rumours at priority 60 on an outcome and a whispered-or-known reputation); the key figure `kf_slice_factor`; and
## each field 12 row's political effects, read from the bundles, with Q-61's trace rule on Sable's starting
## Intelligence. The played dawns are tests/m13/content_slice_dawn_test.gd.

const E := PoliticalEffectData.Type
const C := PoliticalConditionData.Type
const QUEST := &"quest_slice_factors_books"
const FACTOR := &"kf_slice_factor"
const MARKER := &"csq_slice_dawn_marker"
## id → [family, category, priority, story conditions as written by _story_text(), effects as _effect_text()].
const EVENTS: Dictionary[StringName, Array] = {
	&"fe_slice_sable_squeezes_quay": [&"family_sable", &"recover", 10, ["outcome blackmail"], []],
	&"fe_slice_sable_strikes_draven": [&"family_sable", &"retaliate", 10,
			["outcome frame", "not flag_slice_frame_seen"], ["DISRUPT_ATTRIBUTE family_draven military 1 2"]],
	&"fe_slice_sable_doubts_frame": [&"family_sable", &"investigate", 10,
			["outcome frame", "flag_slice_frame_seen"], []],
	&"fe_slice_sable_prices_killer": [&"family_sable", &"react", 10, ["outcome eliminate"], []],
	&"fe_slice_quiet_morning": [&"", &"recover", 1, ["flag_slice_active", "not flag_slice_dawn_passed"], []],
}
## The figure state each Sable method's event waits for (the queue applies before the family turn).
const EVENT_FIGURE: Dictionary[StringName, StringName] = {
	&"fe_slice_sable_squeezes_quay": &"compromised", &"fe_slice_sable_prices_killer": &"vacant"}
## id → [the outcome it reads, the reputation it reads].
const RUMOURS: Dictionary[StringName, Array] = {
	&"rm_slice_new_master": [&"blackmail", &"architect"],
	&"rm_slice_handed_knives": [&"frame", &"architect"],
	&"rm_slice_locked_door": [&"eliminate", &"ghost"],
	&"rm_slice_through_the_guards": [&"eliminate", &"butcher"],
}
## M14 §4G (lead, F5): a lead's rumour, not a method's: it starts F4's boat lead (tests/m14/fun_city_rumour_test.gd).
const LEAD_RUMOURS: Array[StringName] = [&"rm_slice_nameless_boat"]
## Field 12 and the contract's consequence list: each bundle's political effects, in order (_effect_text()).
const BUNDLES: Dictionary[StringName, Array] = {
	&"csq_slice_blackmail": ["COMPROMISE_FIGURE kf_slice_factor", "SET_INFORMANT family_sable 1",
			"ADD_REPUTATION architect 3"],
	&"csq_slice_frame_planted": ["ADD_REPUTATION architect 3"],
	&"csq_slice_frame_clean": ["RECORD_ATTACK family_sable family_draven framed 0"],
	&"csq_slice_frame_seen": ["RECORD_ATTACK family_sable family_draven framed 3"],
	&"csq_slice_eliminate": ["REMOVE_FIGURE kf_slice_factor"],
	&"csq_slice_eliminate_quiet": ["RECORD_ATTACK family_sable unknown 1", "ADD_REPUTATION ghost 2"],
	&"csq_slice_eliminate_loud": ["RECORD_ATTACK family_sable adrian 4", "ADD_REPUTATION butcher 2"],
	&"csq_slice_removal_by_contacts": ["REMOVE_FIGURE kf_slice_factor", "RECORD_ATTACK family_sable unknown 1",
			"ADD_REPUTATION ghost 2"],
	&"csq_slice_approach_sneak": ["ADD_REPUTATION ghost 1"],
	&"csq_slice_approach_fight": ["ADD_REPUTATION butcher 1"],
	&"csq_slice_night_partial": ["DISRUPT_ATTRIBUTE family_sable resources 1 2"],
}

var _content: PoliticsContent = null
var _operations: OperationRegistry = null
var _consequences: ConsequenceRegistry = null


func before() -> void:
	_content = load(PoliticsContent.PATH) as PoliticsContent
	_operations = load(OperationRegistry.PATH) as OperationRegistry
	_consequences = load(ConsequenceRegistry.PATH) as ConsequenceRegistry


## Each slice event as the note writes it: once only (cooldown 0), small effects, the dawn marker as its story-only
## consequence, and above every demo event (the Sable ones; the fallback is shared, so it takes no family's slot).
func test_the_slice_events() -> void:
	var demo_top := 0
	var found: Array[StringName] = []
	for event: FamilyEventData in _content.events:
		if String(event.id).begins_with("fe_demo_"):
			demo_top = maxi(demo_top, event.priority)
		elif String(event.id).begins_with("fe_slice_"):
			found.append(event.id)
	assert_array(found).contains_exactly_in_any_order(EVENTS.keys())
	for id: StringName in EVENTS:
		var event := _content.find_event(id)
		var row: Array = EVENTS[id]
		var texts: Array = []
		for condition: ConditionData in event.conditions:
			texts.append(_story_text(condition))
		var effects: Array = []
		for effect: PoliticalEffectData in event.effects:
			effects.append(_effect_text(effect))
			assert_int(absi(effect.amount)).override_failure_message(String(id)).is_less_equal(1)
		assert_array([event.family, event.category, event.priority, texts, effects]).override_failure_message(
				String(id)).is_equal(row)
		assert_int(event.cooldown_nights).override_failure_message(String(id)).is_equal(0)
		assert_bool(event.during_succession).is_false()
		assert_str(String(event.consequence)).is_equal(String(MARKER))
		if String(id).begins_with("fe_slice_sable_"):
			assert_int(event.priority).override_failure_message(String(id)).is_greater(demo_top)
		var figure: Array[String] = []
		for condition: PoliticalConditionData in event.political_conditions:
			assert_int(condition.type).is_equal(C.FIGURE_STATE_IN)
			assert_str(String(condition.subject)).is_equal(String(FACTOR))
			figure.append_array(Array(condition.values).map(func(v: StringName) -> String: return String(v)))
		assert_array(figure).override_failure_message(String(id)).is_equal(
				[String(EVENT_FIGURE[id])] if EVENT_FIGURE.has(id) else [])
	# The marker: story effects only (the factions lint's rule), and it ends the slice's work.
	var marker := _consequences.find(MARKER)
	assert_array(marker.political_effects).is_empty()
	assert_array(marker.harm).is_empty()
	assert_array(marker.story_effects.map(func(e: StoryEffectData) -> String: return "%s %s" % [
			StoryEffectData.Type.find_key(e.type), e.subject])).is_equal(
			["SET_FLAG flag_slice_dawn_passed", "CLEAR_FLAG flag_slice_work_pending"])


## Each slice rumour: its outcome and its reputation at whispered or known, a three-dawn cooldown, above every
## demo rumour (the M11 test's "stronger news wins" rule, D7).
func test_the_slice_rumours() -> void:
	var demo_top := 0
	var found: Array[StringName] = []
	for rumour: RumourData in _content.rumours:
		if String(rumour.id).begins_with("rm_demo_"):
			demo_top = maxi(demo_top, rumour.priority)
		elif String(rumour.id).begins_with("rm_slice_"):
			found.append(rumour.id)
	var expected: Array = RUMOURS.keys()
	expected.append_array(LEAD_RUMOURS)
	assert_array(found).contains_exactly_in_any_order(expected)
	for rumour: RumourData in _content.rumours:
		if not RUMOURS.has(rumour.id):
			continue
		var where := String(rumour.id)
		assert_int(rumour.priority).override_failure_message(where).is_equal(60)
		assert_int(rumour.priority).override_failure_message(where).is_greater(demo_top)
		assert_int(rumour.cooldown_nights).is_equal(3)
		assert_int(rumour.conditions.size()).is_equal(1)
		assert_str(_story_text(rumour.conditions[0])).is_equal("outcome %s" % RUMOURS[rumour.id][0])
		assert_int(rumour.political_conditions.size()).is_equal(1)
		var level := rumour.political_conditions[0]
		assert_int(level.type).is_equal(C.REPUTATION_LEVEL_IN)
		assert_str(String(level.subject)).is_equal(String(RUMOURS[rumour.id][1]))
		assert_array(level.values).is_equal([Politics.WHISPERED, Politics.KNOWN])


## The Factor (Q-50 A, D5): Sable's, no name, Resources 2, a replacement after four nights, three distinct approach
## operations on existing templates, each offered only in the slice.
func test_the_factor() -> void:
	var figure := _content.find_figure(FACTOR)
	assert_object(figure).is_not_null()
	assert_str(String(figure.family)).is_equal(String(Politics.SABLE))
	assert_str(figure.title).is_equal("the Factor of House Sable")
	assert_dict(figure.supports).is_equal({Politics.RESOURCES: 2})
	assert_int(figure.replacement_delay_nights).is_equal(4)
	assert_str(figure.vulnerability_text).is_not_empty()
	assert_array(figure.approaches).is_equal([&"op_slice_warehouse", &"op_slice_factor_squeeze", &"op_slice_factor_removal"])
	var demo := WorldView.of([], {}, [])
	var templates: Array[int] = []
	for id: StringName in figure.approaches:
		var operation := _operations.find(id)
		assert_object(operation).override_failure_message(String(id)).is_not_null()
		templates.append(operation.template)
		assert_bool(ConditionEvaluator.all_met(operation.requirements, demo)).override_failure_message(String(id)).is_false()
	assert_array(templates).is_equal([OperationData.Template.INFILTRATION, OperationData.Template.ASSIGNMENT,
			OperationData.Template.ASSIGNMENT])
	# D3: one notoriety for every method on the night operation.
	var warehouse := _operations.find(&"op_slice_warehouse")
	assert_int(warehouse.find_outcome(OperationResult.SUCCESS).notoriety).is_equal(5)
	assert_int(warehouse.find_outcome(OperationResult.PARTIAL).notoriety).is_equal(5)


## Field 12's political parts, bundle by bundle; no slice bundle has harm (no innocent is hurt on any path).
func test_the_field_twelve_effects() -> void:
	for id: StringName in BUNDLES:
		var bundle := _consequences.find(id)
		assert_object(bundle).override_failure_message(String(id)).is_not_null()
		var effects: Array = []
		for effect: PoliticalEffectData in bundle.political_effects:
			effects.append(_effect_text(effect))
		assert_array(effects).override_failure_message("%s: %s" % [id, effects]).is_equal(BUNDLES[id])
	for bundle: ConsequenceData in _consequences.consequences:
		if String(bundle.id).begins_with("csq_slice_"):
			assert_array(bundle.harm).override_failure_message(String(bundle.id)).is_empty()
			if not BUNDLES.has(bundle.id):
				assert_array(bundle.political_effects).override_failure_message(String(bundle.id)).is_empty()


## Q-61 on Sable's starting Intelligence: the clean frame stays hidden, the seen frame and the quiet killing are
## traced at the next dawn.
func test_which_attacks_sable_traces() -> void:
	var intelligence: int = _content.find_family(Politics.SABLE).start_attributes[Politics.INTELLIGENCE]
	assert_bool(Attribution.traced(intelligence, 0)).is_false()
	assert_bool(Attribution.traced(intelligence, 3)).is_true()
	assert_bool(Attribution.traced(intelligence, 1)).is_true()


## "outcome blackmail", "flag_x", "not flag_x".
static func _story_text(condition: ConditionData) -> String:
	if condition.type == ConditionData.Type.QUEST_OUTCOME_IN and condition.subject == QUEST:
		return ("not " if condition.negate else "") + "outcome " + " ".join(PackedStringArray(condition.values))
	return ("not " if condition.negate else "") + String(condition.subject)


## The type and every field it sets, in field order, defaults left out.
static func _effect_text(effect: PoliticalEffectData) -> String:
	var parts: Array[String] = [E.find_key(effect.type)]
	for value: String in [String(effect.family), String(effect.other), String(effect.subject), String(effect.value)]:
		if not value.is_empty():
			parts.append(value)
	if effect.amount != 0 or effect.type == E.RECORD_ATTACK:
		parts.append(str(effect.amount))
	if effect.nights != 0:
		parts.append(str(effect.nights))
	return " ".join(parts)
