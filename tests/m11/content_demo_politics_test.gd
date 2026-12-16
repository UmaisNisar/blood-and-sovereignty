extends GdUnitTestSuite
## The M11 greybox politics content is authored as planned (M11 plan F1, F7–F9; agent C's brief): the GDD
## §12.4.1–12.4.2 starting profiles, the test lieutenant and its three approaches (political, violent,
## other), the framing, the head strike and the intelligence operation, one event per category with small
## effects, the rumours, and no content that targets innocents or uses them as leverage (GDD §12.2, Q-42).
## Read from the data; the dawn rules that apply it are agent B's (tests/m11/rules_*).

const E := PoliticalEffectData.Type
const C := PoliticalConditionData.Type
const LIEUTENANT := &"kf_demo_lieutenant"
const DEAD_FLAG := &"flag_demo_lieutenant_dead"
## Q-61: the rule's own threshold, so this test follows any retuning.
const TRACE_THRESHOLD := Politics.TRACE_THRESHOLD
const M11_OPERATIONS: Array[StringName] = [&"op_demo_watch_draven", &"op_demo_lieutenant_turn_soldiers",
		&"op_demo_lieutenant_blackmail", &"op_demo_lieutenant_ambush", &"op_demo_frame_morvane",
		&"op_demo_strike_morvane_head"]

var _content: PoliticsContent
var _operations: OperationRegistry
var _consequences: ConsequenceRegistry


func before() -> void:
	_content = load(PoliticsContent.PATH) as PoliticsContent
	_operations = load(OperationRegistry.PATH) as OperationRegistry
	_consequences = load(ConsequenceRegistry.PATH) as ConsequenceRegistry


func test_the_families_start_as_the_gdd_profiles() -> void:
	var expected: Dictionary[StringName, Array] = {
		Politics.VEYR: ["House Veyr", 2, 5, 3, 4, 3],
		Politics.DRAVEN: ["House Draven", 5, 2, 2, 3, 3],
		Politics.MORVANE: ["House Morvane", 3, 3, 3, 3, 2],
		Politics.SABLE: ["House Sable", 3, 2, 5, 4, 2],
	}
	for id: StringName in Politics.FAMILIES:
		var family := _content.find_family(id)
		var row: Array = [family.display_name]
		for attribute: StringName in Politics.ATTRIBUTES:
			row.append(family.start_attributes[attribute])
		assert_array(row).is_equal(expected[id])
	assert_dict(_content.start_relations).is_equal({
		"family_draven|family_veyr": Politics.DISTRUSTFUL,
		"family_morvane|family_veyr": Politics.COOPERATIVE,
		"family_sable|family_veyr": Politics.NEUTRAL,
		"family_draven|family_morvane": Politics.DISTRUSTFUL,
		"family_draven|family_sable": Politics.HOSTILE,
		"family_morvane|family_sable": Politics.COOPERATIVE,
	})


func test_the_test_lieutenant_has_three_approaches_hidden_once_it_is_dead() -> void:
	var figure := _content.find_figure(LIEUTENANT)
	# M13 (plan H9): plus the slice's Factor (tests/m13/content_slice_politics_test.gd); the lieutenant stays Draven's one.
	assert_int(_content.figures.size()).is_equal(2)
	assert_str(String(figure.family)).is_equal(String(Politics.DRAVEN))
	assert_str(figure.title).is_equal("the test lieutenant (greybox)")
	assert_dict(figure.supports).is_equal({Politics.MILITARY: 1, Politics.STABILITY: 1})
	assert_int(figure.replacement_delay_nights).is_equal(3)
	assert_str(figure.vulnerability_text).ends_with("(greybox)")
	assert_int(figure.approaches.size()).is_equal(3)
	var alive := WorldView.of([], {}, [])
	var dead := WorldView.of([DEAD_FLAG], {}, [])
	for id: StringName in figure.approaches:
		var operation := _operations.find(id)
		assert_int(operation.template).is_equal(OperationData.Template.ASSIGNMENT)
		assert_int(operation.difficulty).is_between(2, 3)
		assert_bool(ConditionEvaluator.all_met(operation.requirements, alive)).override_failure_message(id).is_true()
		assert_bool(ConditionEvaluator.all_met(operation.requirements, dead)).override_failure_message(id).is_false()
	assert_bool((load(IdRegistry.FLAGS_PATH) as IdRegistry).has(DEAD_FLAG)).is_true()


## Political (blackmail), violent (ambush: clean unseen, loud blamed with harm), other (turning soldiers):
## each success leaves a different mark at dawn.
func test_the_three_approaches_differ_in_what_they_do() -> void:
	var blackmail := _effects(&"op_demo_lieutenant_blackmail", OperationResult.SUCCESS)
	assert_array(_types(blackmail)).contains_exactly([E.COMPROMISE_FIGURE, E.ADD_REPUTATION])
	assert_str(String(blackmail[0].subject)).is_equal(String(LIEUTENANT))
	assert_str(String(blackmail[1].subject)).is_equal(String(Politics.ARCHITECT))
	var clean := _bundle(&"op_demo_lieutenant_ambush", OperationResult.SUCCESS)
	assert_array(_types(clean.political_effects)).contains_exactly([E.REMOVE_FIGURE, E.RECORD_ATTACK, E.ADD_REPUTATION])
	assert_str(String(clean.political_effects[1].value)).is_equal(String(Politics.BY_UNKNOWN))
	assert_str(String(clean.political_effects[2].subject)).is_equal(String(Politics.GHOST))
	assert_array(clean.harm).is_empty()
	var loud := _bundle(&"op_demo_lieutenant_ambush", OperationResult.PARTIAL)
	assert_array(_types(loud.political_effects)).contains_exactly([E.REMOVE_FIGURE, E.RECORD_ATTACK, E.ADD_REPUTATION])
	assert_str(String(loud.political_effects[1].value)).is_equal(String(Politics.BY_ADRIAN))
	assert_str(String(loud.political_effects[2].subject)).is_equal(String(Politics.BUTCHER))
	assert_int(loud.harm.size()).is_equal(1)
	assert_int(loud.harm[0].intent).is_equal(HarmEventData.Intent.RECKLESS)
	# Reckless and minor weighs 2: the band rises from none to noticed, so civilian_harm_rose is recorded.
	assert_str(String(Politics.harm_band_of(loud.harm[0].severity * loud.harm[0].intent + loud.harm[0].circumstance))) \
			.is_equal(String(Politics.HARM_NOTICED))
	for bundle: ConsequenceData in [clean, loud]:
		assert_bool(bundle.story_effects.any(func(effect: StoryEffectData) -> bool:
				return effect.type == StoryEffectData.Type.SET_FLAG and effect.subject == DEAD_FLAG)).is_true()
	var turned := _effects(&"op_demo_lieutenant_turn_soldiers", OperationResult.SUCCESS)
	assert_array(_types(turned)).contains_exactly([E.DISRUPT_ATTRIBUTE, E.SHIFT_RELATION, E.ADD_REPUTATION])
	assert_str(String(turned[0].subject)).is_equal(String(Politics.STABILITY))
	assert_str(String(turned[2].subject)).is_equal(String(Politics.DIPLOMAT))


## Q-61 (owner): an unknown or framed attack is traced at a later dawn when the victim's Intelligence plus its
## exposure reaches the trace threshold; higher exposure is easier to trace. The careful frame (Draven 2 + 3)
## and the clean ambush (2 + 3) stay hidden; the sloppy frame (2 + 4) is traced; the head strike (Morvane
## 3 + 3) comes to light.
func test_the_frame_the_head_strike_and_the_intelligence_operation() -> void:
	var frame := _attack(_effects(&"op_demo_frame_morvane", OperationResult.SUCCESS))
	assert_str(String(frame.family)).is_equal(String(Politics.DRAVEN))
	assert_str(String(frame.value)).is_equal(String(Politics.BY_FRAMED))
	assert_str(String(frame.other)).is_equal(String(Politics.MORVANE))
	assert_int(frame.amount).is_equal(3)
	assert_bool(_traced(frame)).is_false()
	var sloppy := _attack(_effects(&"op_demo_frame_morvane", OperationResult.PARTIAL))
	assert_int(sloppy.amount).is_equal(4)
	assert_bool(_traced(sloppy)).is_true()
	var clean := _attack(_effects(&"op_demo_lieutenant_ambush", OperationResult.SUCCESS))
	assert_int(clean.amount).is_equal(3)
	assert_bool(_traced(clean)).is_false()
	var strike := _operations.find(&"op_demo_strike_morvane_head")
	assert_int(strike.difficulty).is_equal(4)
	var struck := _effects(&"op_demo_strike_morvane_head", OperationResult.SUCCESS)
	assert_int(struck[0].type).is_equal(E.REMOVE_HEAD)
	assert_str(String(struck[0].family)).is_equal(String(Politics.MORVANE))
	assert_int(_attack(struck).amount).is_equal(3)
	assert_bool(_traced(_attack(struck))).is_true()
	var watched := _effects(&"op_demo_watch_draven", OperationResult.SUCCESS)
	assert_array(_types(watched)).contains_exactly([E.RECORD_INTEL, E.ADD_REPUTATION])
	assert_str(String(watched[0].family)).is_equal(String(Politics.DRAVEN))
	assert_str(String(watched[1].subject)).is_equal(String(Politics.GHOST))
	assert_int(watched[1].amount).is_equal(1)
	assert_bool(_operations.find(&"op_demo_watch_draven").repeatable).is_true()


## GDD §12.2, Q-42: no operation (or any other consequence) targets ordinary innocents or uses them as
## leverage. Deliberate harm exists only in the lint's planted fixtures and the rules' unit tests.
func test_no_content_targets_innocents_or_uses_them_as_leverage() -> void:
	for bundle: ConsequenceData in _consequences.consequences:
		for harm: HarmEventData in bundle.harm:
			assert_int(harm.intent).override_failure_message(String(bundle.id)).is_not_equal(HarmEventData.Intent.DELIBERATE)
			assert_bool(harm.leverage).override_failure_message(String(bundle.id)).is_false()
		for effect: StoryEffectData in bundle.story_effects:
			if effect.type == StoryEffectData.Type.RECORD_CHOICE:
				assert_str(String(effect.subject)).is_not_equal(String(Politics.TAG_TARGETED_INNOCENT))


func test_one_event_per_category_with_small_effects_and_cooldowns() -> void:
	var categories: Array[StringName] = []
	for event: FamilyEventData in _content.events:
		# M13 (plan H9): the slice's own events (fe_slice_*) are checked in tests/m13/content_slice_politics_test.gd.
		if String(event.id).begins_with("fe_slice_"):
			continue
		categories.append(event.category)
		assert_int(event.cooldown_nights).override_failure_message(String(event.id)).is_greater_equal(1)
		assert_str(String(event.id)).starts_with("fe_demo_")
		for effect: PoliticalEffectData in event.effects:
			assert_int(absi(effect.amount)).override_failure_message(String(event.id)).is_less_equal(1)
	# Six tests, one per category, and the refill (a second `recover`).
	assert_int(categories.size()).is_equal(7)
	for category: StringName in Politics.CATEGORIES:
		assert_int(categories.count(category)).override_failure_message(String(category)) 				.is_equal(2 if category == Politics.RECOVER else 1)
	var succession := _content.find_event(&"fe_demo_morvane_contenders")
	assert_bool(succession.during_succession).is_true()
	assert_str(String(succession.family)).is_equal(String(Politics.MORVANE))
	assert_int(succession.political_conditions[0].type).is_equal(C.HEAD_STATE_IN)
	# The framing proof: the frame worsens Draven and Morvane one step, from their start to hostile, which is
	# what the retaliation waits for.
	var retaliate := _content.find_event(&"fe_demo_draven_retaliates")
	var reads := retaliate.political_conditions[0]
	assert_int(reads.type).is_equal(C.RELATION_IN)
	assert_array(reads.values).is_equal([Politics.HOSTILE])
	var start: StringName = _content.start_relations[Politics.pair_key(Politics.DRAVEN, Politics.MORVANE)]
	assert_str(String(Politics.RELATIONS[Politics.RELATIONS.find(start) + 1])).is_equal(String(Politics.HOSTILE))
	var investigate := _content.find_event(&"fe_demo_draven_investigates")
	assert_int(investigate.political_conditions[0].type).is_equal(C.UNSOLVED_ATTACK_ON)


## The refill makes the replacement approachable: once the post is filled (present) while the dead flag is
## set, Draven's event clears the flag through a story-only consequence, which shows the approaches again.
func test_a_refilled_post_clears_the_dead_flag() -> void:
	var event := _content.find_event(&"fe_demo_draven_names_lieutenant")
	assert_str(String(event.family)).is_equal(String(Politics.DRAVEN))
	assert_str(String(event.category)).is_equal(String(Politics.RECOVER))
	assert_int(event.cooldown_nights).is_greater_equal(1)
	# M13 (plan D7): the second condition is the slice gate, "not flag_slice_active".
	assert_int(event.conditions.size()).is_equal(2)
	assert_int(event.conditions[0].type).is_equal(ConditionData.Type.FLAG_SET)
	assert_str(String(event.conditions[0].subject)).is_equal(String(DEAD_FLAG))
	assert_bool(event.conditions[0].negate).is_false()
	assert_int(event.conditions[1].type).is_equal(ConditionData.Type.FLAG_SET)
	assert_str(String(event.conditions[1].subject)).is_equal("flag_slice_active")
	assert_bool(event.conditions[1].negate).is_true()
	var reads := event.political_conditions[0]
	assert_int(reads.type).is_equal(C.FIGURE_STATE_IN)
	assert_str(String(reads.subject)).is_equal(String(LIEUTENANT))
	assert_array(reads.values).is_equal([Politics.FIGURE_PRESENT])
	assert_array(event.effects).is_empty()
	var bundle := _consequences.find(event.consequence)
	assert_array(bundle.political_effects).is_empty()
	assert_array(bundle.harm).is_empty()
	assert_int(bundle.story_effects.size()).is_equal(1)
	assert_int(bundle.story_effects[0].type).is_equal(StoryEffectData.Type.CLEAR_FLAG)
	assert_str(String(bundle.story_effects[0].subject)).is_equal(String(DEAD_FLAG))
	# Through the real GameState: the flag set by a killing is cleared, and the approaches are on the board again.
	GameState.reset()
	GameState.apply_consequence(&"csq_demo_lieutenant_killed_clean", &"test")
	assert_bool(GameState.has_flag(DEAD_FLAG)).is_true()
	GameState.apply_consequence(event.consequence, &"test")
	assert_bool(GameState.has_flag(DEAD_FLAG)).is_false()
	for id: StringName in _content.find_figure(LIEUTENANT).approaches:
		assert_bool(ConditionEvaluator.all_met(_operations.find(id).requirements, GameState.world_view())).is_true()
	GameState.reset()


## Each reputation has a whispered and a known rumour (so two known at once each change one), each harm band
## above none has one, and stronger news has the higher priority.
func test_the_rumours_cover_every_reputation_level_and_harm_band() -> void:
	var priority: Dictionary[String, int] = {}
	for rumour: RumourData in _content.rumours:
		# M13 (plan H9): the slice's own rumours (rm_slice_*) are checked in tests/m13/content_slice_politics_test.gd.
		if String(rumour.id).begins_with("rm_slice_"):
			continue
		var condition := rumour.political_conditions[0]
		var key := "%s %s" % [condition.subject, condition.values[0]] if condition.type == C.REPUTATION_LEVEL_IN \
				else "harm %s" % condition.values[0]
		priority[key] = rumour.priority
	assert_int(priority.size()).is_equal(11)
	for reputation: StringName in Politics.REPUTATIONS:
		assert_int(priority["%s known" % reputation]).is_greater(priority["%s whispered" % reputation])
	assert_int(priority["harm infamous"]).is_greater(priority["harm feared"])
	assert_int(priority["harm feared"]).is_greater(priority["harm noticed"])


## Greybox titles (plan F1) and no digit in anything the board or the dawn report shows (Q-51).
func test_the_new_operations_are_greybox_and_show_no_digit() -> void:
	var digit := RegEx.create_from_string("[0-9]")
	for id: StringName in M11_OPERATIONS:
		var operation := _operations.find(id)
		assert_object(operation).override_failure_message(String(id)).is_not_null()
		assert_str(operation.title).ends_with("(greybox)")
		var texts: Array[String] = [operation.title, operation.briefing]
		for outcome: OutcomeData in operation.outcomes:
			texts.append(outcome.report_text)
		for text: String in texts:
			assert_object(digit.search(text)).override_failure_message("%s: %s" % [id, text]).is_null()


func test_the_simulations_tags_are_registered_and_reach_loyalty() -> void:
	var tags := load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry
	assert_bool(tags.has(Politics.TAG_HARM_ROSE)).is_true()
	assert_bool(tags.has(Politics.TAG_TARGETED_INNOCENT)).is_true()
	var rows: Array[String] = []
	for rule: LoyaltyRuleData in (load(LoyaltyRuleTable.PATH) as LoyaltyRuleTable).rules:
		rows.append("%s %s %d" % [rule.value, rule.tag, rule.change])
	assert_array(rows).contains(["protects_humans civilian_harm_rose -10", "protects_humans targeted_innocent -15"])


# --- Helpers --------------------------------------------------------------------------------------------

func _bundle(operation_id: StringName, result: StringName) -> ConsequenceData:
	return _consequences.find(_operations.find(operation_id).find_outcome(result).consequence)


func _effects(operation_id: StringName, result: StringName) -> Array[PoliticalEffectData]:
	return _bundle(operation_id, result).political_effects


static func _types(effects: Array[PoliticalEffectData]) -> Array[int]:
	var types: Array[int] = []
	for effect: PoliticalEffectData in effects:
		types.append(effect.type)
	return types


## Whether an unknown or framed attack is traced at a later dawn, from its victim's starting Intelligence.
func _traced(attack: PoliticalEffectData) -> bool:
	var intelligence: int = _content.find_family(attack.family).start_attributes[Politics.INTELLIGENCE]
	return intelligence + attack.amount >= TRACE_THRESHOLD


static func _attack(effects: Array[PoliticalEffectData]) -> PoliticalEffectData:
	for effect: PoliticalEffectData in effects:
		if effect.type == PoliticalEffectData.Type.RECORD_ATTACK:
			return effect
	return null
