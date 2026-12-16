extends GdUnitTestSuite
## The story path's M11 parts, pure (M11 plan F3, F5; TDD §8.4.3): ConditionData.INTEL_TIER_IN as a table
## (every tier, negate, a family with no entry reading limited, invalid conditions never met), WorldView
## carrying the tiers from a StoryContext, and ConsequenceRunner queueing every bundle it runs (the one that
## started the change and each follow-up, in the order applied) with the context's factions, while raw effect
## lists queue nothing. A spy stands in for Factions; no autoload is read.

const Quests := preload("res://tests/m7/fixtures/quest_fixtures.gd")
const SOURCE := &"char_test_source"


## Factions as the story path sees it: queue_consequence() and intel_tiers().
class SpyFactions extends RefCounted:
	var queued: Array[String] = []
	var tiers: Dictionary[StringName, StringName] = {}

	func queue_consequence(id: StringName, source: StringName) -> void:
		queued.append("%s from %s" % [id, source])

	func intel_tiers() -> Dictionary[StringName, StringName]:
		return tiers


static func _intel(family: StringName, tiers: Array[StringName], negate: bool = false) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.INTEL_TIER_IN
	condition.subject = family
	condition.values = tiers
	condition.negate = negate
	return condition


static func _effect(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	effect.value = value
	return effect


static func _bundle(id: StringName, effects: Array[StoryEffectData]) -> ConsequenceData:
	var consequence := ConsequenceData.new()
	consequence.id = id
	consequence.story_effects = effects
	return consequence


func test_intel_tier_in_reads_the_view_s_tier_for_every_tier_and_negate() -> void:
	var view := WorldView.of([], {}, [], [], {}, {}, {Politics.VEYR: Politics.RELIABLE,
			Politics.DRAVEN: Politics.EXCELLENT})
	# [family, values, negate, expected]. Morvane and Sable have no entry: limited.
	var table: Array[Array] = [
		[Politics.VEYR, [Politics.RELIABLE], false, true],
		[Politics.VEYR, [Politics.LIMITED, Politics.EXCELLENT], false, false],
		[Politics.VEYR, [Politics.RELIABLE], true, false],
		[Politics.VEYR, [Politics.LIMITED], true, true],
		[Politics.DRAVEN, [Politics.EXCELLENT], false, true],
		[Politics.DRAVEN, [Politics.RELIABLE, Politics.EXCELLENT], false, true],
		[Politics.MORVANE, [Politics.LIMITED], false, true],
		[Politics.MORVANE, [Politics.RELIABLE, Politics.EXCELLENT], false, false],
		[Politics.SABLE, [Politics.LIMITED], true, false],
		[Politics.SABLE, Politics.TIERS, false, true],
	]
	for row: Array in table:
		var tiers: Array[StringName] = []
		tiers.assign(row[1])
		var label := "%s in %s, negate %s" % [row[0], tiers, row[2]]
		assert_bool(ConditionEvaluator.is_met(_intel(row[0], tiers, row[2]), view)).override_failure_message(label) \
				.is_equal(row[3])


func test_an_invalid_intel_condition_is_never_met_even_negated() -> void:
	var view := WorldView.of([], {}, [], [], {}, {}, {Politics.VEYR: Politics.EXCELLENT})
	var none: Array[StringName] = []
	var bad_tier: Array[StringName] = [&"perfect"]
	var limited: Array[StringName] = [Politics.LIMITED]
	for condition: ConditionData in [_intel(Politics.VEYR, none), _intel(Politics.VEYR, bad_tier),
			_intel(&"family_typo", limited), _intel(&"", limited)]:
		for negate: bool in [false, true]:
			condition.negate = negate
			assert_bool(ConditionEvaluator.is_met(condition, view)) \
					.override_failure_message("%s %s negate %s" % [condition.subject, condition.values, negate]).is_false()


func test_the_view_takes_the_tiers_from_the_context_and_keeps_its_copy() -> void:
	var spy := SpyFactions.new()
	spy.tiers = {Politics.SABLE: Politics.RELIABLE}
	var view := WorldView.from_state(StoryState.new(), null, StoryContext.new(null, spy))
	spy.tiers[Politics.SABLE] = Politics.EXCELLENT
	assert_str(String(view.intel_tier(Politics.SABLE))).is_equal("reliable")
	assert_str(String(view.intel_tier(Politics.VEYR))).is_equal("limited")
	# No factions, or no context at all: every family is limited, every recruit unknown.
	for empty: WorldView in [WorldView.from_state(StoryState.new(), null, StoryContext.new()),
			WorldView.from_state(StoryState.new())]:
		for family: StringName in Politics.FAMILIES:
			assert_str(String(empty.intel_tier(family))).is_equal("limited")
		assert_str(String(empty.recruit_state(&"recruit_demo_recruit"))).is_equal("unknown")


func test_the_runner_queues_each_bundle_and_every_follow_up_in_the_order_applied() -> void:
	var spy := SpyFactions.new()
	var registry := ConsequenceRegistry.new()
	var talk := _bundle(Quests.CSQ_TALK, [_effect(StoryEffectData.Type.SET_FLAG, &"flag_test_talked")])
	var done := _bundle(Quests.CSQ_DONE, [_effect(StoryEffectData.Type.SET_FLAG, &"flag_test_done")])
	var root := _bundle(&"csq_test_root", [
		_effect(StoryEffectData.Type.START_QUEST, Quests.MAIN),
		_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, Quests.MAIN, Quests.COMMON),
		_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, Quests.MAIN, Quests.OBJ_TALK),
		_effect(StoryEffectData.Type.RECORD_APPROACH, Quests.MAIN, Quests.TALK),
		_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, Quests.MAIN, Quests.CONVERGE),
	])
	registry.consequences = [root, talk, done]
	var state := StoryState.new()
	var book := Quests.book()
	ConsequenceRunner.run_consequence(root, SOURCE, state, book, registry, StoryContext.new(null, spy))
	assert_str(String(book.status(Quests.MAIN))).is_equal("completed")
	assert_bool(state.has_flag(&"flag_test_done")).is_true()
	assert_array(spy.queued).is_equal(["csq_test_root from %s" % SOURCE,
			"%s from %s/approach" % [Quests.CSQ_TALK, Quests.MAIN], "%s from %s/completed" % [Quests.CSQ_DONE, Quests.MAIN]])


func test_a_raw_effect_list_queues_nothing_and_no_context_queues_nowhere() -> void:
	var spy := SpyFactions.new()
	var effects: Array[StoryEffectData] = [_effect(StoryEffectData.Type.SET_FLAG, &"flag_test_raw")]
	var state := StoryState.new()
	ConsequenceRunner.run_effects(effects, &"debug", SOURCE, state, null, ConsequenceRegistry.new(),
			StoryContext.new(null, spy))
	assert_bool(state.has_flag(&"flag_test_raw")).is_true()
	assert_array(spy.queued).is_empty()
	# Without a context the bundle still applies; there is simply nothing to queue it with.
	var plain := StoryState.new()
	ConsequenceRunner.run_consequence(_bundle(&"csq_test_plain", effects), SOURCE, plain, null,
			ConsequenceRegistry.new())
	assert_bool(plain.has_flag(&"flag_test_raw")).is_true()
