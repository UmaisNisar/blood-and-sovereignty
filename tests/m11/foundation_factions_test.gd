extends GdUnitTestSuite
## The Factions autoload (M11 plan F2, F4, F5; TDD §8.4.3) with the M11 fixtures installed in the real autoloads:
## GameState queues only bundles with political effects or harm (with their source and night) and applies their
## story effects at once, while nothing political changes until dawn; run_dawn() applies the queue, empties it,
## applies fired events' consequences and records the report's tags through GameState (source `factions`), and
## sends `changed` once; reset() (and GameState.reset()) empties it all. Intelligence tiers reach GameState's
## world view, ConditionData.INTEL_TIER_IN and StoryBridge.intel_tier_is alike. The debug methods apply at once,
## and a forced event fires at the next dawn whatever its conditions.

const Fx := preload("res://tests/m11/dawn_fixtures.gd")

var _fx := Fx.new()
var _changes: int = 0


func before_test() -> void:
	_fx.install()
	_changes = 0
	Factions.changed.connect(_on_changed)


func after_test() -> void:
	Factions.changed.disconnect(_on_changed)
	Headquarters.reset()
	_fx.restore()


func _on_changed() -> void:
	_changes += 1


static func _intel(family: StringName, tier: StringName) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.INTEL_TIER_IN
	condition.subject = family
	condition.values = [tier]
	return condition


func test_only_bundles_with_political_parts_queue_and_nothing_political_changes_until_dawn() -> void:
	GameState.set_night(4)
	assert_bool(GameState.apply_consequence(Fx.CSQ_STORY, &"test")).is_true()
	assert_int(Factions.queued_count()).is_equal(0)
	assert_bool(GameState.apply_consequence(Fx.CSQ_POLITICAL, &"char_test_speaker")).is_true()
	assert_bool(GameState.apply_consequence(Fx.CSQ_HARM, &"op_test")).is_true()
	assert_bool(GameState.apply_consequence(&"csq_test_unknown", &"test")).is_false()
	assert_array(Factions.queued()).is_equal([
		{"consequence": Fx.CSQ_POLITICAL, "source": &"char_test_speaker", "night": 4},
		{"consequence": Fx.CSQ_HARM, "source": &"op_test", "night": 4},
	])
	# Story effects at once; political effects and harm only at dawn.
	assert_bool(GameState.has_flag(Fx.FLAG_NIGHT)).is_true()
	assert_bool(GameState.has_flag(Fx.FLAG_STORY)).is_true()
	assert_int(Factions.attribute(Politics.DRAVEN, Politics.MILITARY)).is_equal(2)
	assert_int(Factions.attribute(Politics.VEYR, Politics.INTELLIGENCE)).is_equal(2)
	assert_int(Factions.civilian_harm()).is_equal(0)
	assert_bool(GameState.has_choice(Politics.TAG_TARGETED_INNOCENT)).is_false()


func test_run_dawn_applies_the_queue_empties_it_records_the_tags_and_sends_changed_once() -> void:
	# Night 2: before the first slow recovery (every Politics.RECOVERY_EVERY_NIGHTS dawns) could lift Draven.
	GameState.set_night(2)
	GameState.apply_consequence(Fx.CSQ_POLITICAL, &"test")
	GameState.apply_consequence(Fx.CSQ_HARM, &"test")
	_changes = 0
	var report := Factions.run_dawn(2)
	assert_int(_changes).is_equal(1)
	assert_int(Factions.queued_count()).is_equal(0)
	assert_int(Factions.attribute(Politics.DRAVEN, Politics.MILITARY)).is_equal(0)
	assert_int(Factions.attribute(Politics.VEYR, Politics.INTELLIGENCE)).is_equal(5)
	assert_int(Factions.civilian_harm()).is_equal(9)
	assert_str(String(Factions.civilian_harm_band())).is_equal("feared")
	# The event Draven's weakness set off: its consequence through GameState, its line in the report.
	assert_array(report.fired_events).is_equal([Fx.EVENT])
	assert_bool(Array(report.event_lines).has(Fx.EVENT_LINE)).is_true()
	assert_bool(GameState.has_flag(Fx.FLAG_EVENT)).is_true()
	var tags: Array[String] = []
	for entry: Dictionary in GameState.get_choices():
		if entry["source"] == Politics.TAG_SOURCE:
			tags.append(String(entry["tag"]))
	assert_array(tags).contains_exactly_in_any_order(["targeted_innocent", "civilian_harm_rose"])
	# Nothing queued: nothing more happens at the next dawn from it.
	var later := Factions.run_dawn(3)
	assert_array(later.tags).is_empty()
	assert_int(Factions.civilian_harm()).is_equal(9)


func test_reset_empties_the_queue_and_restores_a_new_game_s_world() -> void:
	var fresh := Factions.to_save_data()
	GameState.apply_consequence(Fx.CSQ_POLITICAL, &"test")
	Factions.debug_set_standing(Politics.SABLE, Politics.STANDING_HOSTILE)
	assert_int(Factions.queued_count()).is_equal(1)
	_changes = 0
	GameState.reset()
	assert_int(Factions.queued_count()).is_equal(0)
	assert_dict(Factions.to_save_data()).is_equal(fresh)
	assert_int(_changes).is_equal(1)
	# Already a new game: nothing to send.
	Factions.reset()
	assert_int(_changes).is_equal(1)


func test_the_intelligence_tier_reaches_the_world_view_the_conditions_and_the_bridge() -> void:
	var bridge := StoryBridge.new(&"test")
	var reliable := _intel(Politics.VEYR, Politics.RELIABLE)
	var excellent := _intel(Politics.VEYR, Politics.EXCELLENT)
	assert_bool(bridge.intel_tier_is("family_veyr", "limited")).is_true()
	assert_bool(ConditionEvaluator.is_met(reliable, GameState.world_view())).is_false()
	var intel := PoliticalEffectData.new()
	intel.type = PoliticalEffectData.Type.RECORD_INTEL
	intel.family = Politics.VEYR
	Factions.apply_effects([intel], &"test")
	assert_str(String(Factions.intel_tier(Politics.VEYR))).is_equal("reliable")
	assert_dict(Factions.intel_tiers()).is_equal({Politics.VEYR: Politics.RELIABLE, Politics.DRAVEN: Politics.LIMITED,
			Politics.MORVANE: Politics.LIMITED, Politics.SABLE: Politics.LIMITED})
	assert_bool(ConditionEvaluator.is_met(reliable, GameState.world_view())).is_true()
	assert_bool(bridge.intel_tier_is("family_veyr", "reliable")).is_true()
	assert_bool(bridge.intel_tier_is("family_draven", "reliable")).is_false()
	assert_bool(bridge.intel_tier_is("family_veyr", "")).is_false()
	# The Map room makes reliable intelligence excellent (read from Headquarters, live).
	Headquarters.debug_set_facility(Politics.MAP_ROOM, true)
	assert_bool(ConditionEvaluator.is_met(excellent, GameState.world_view())).is_true()
	assert_bool(bridge.intel_tier_is("family_veyr", "excellent")).is_true()
	# Long after the operation, without an informant: limited again.
	GameState.set_night(Politics.INTEL_RECENT_NIGHTS + 1)
	assert_bool(bridge.intel_tier_is("family_veyr", "limited")).is_true()


func test_the_debug_methods_apply_at_once_and_a_forced_event_fires_at_the_next_dawn() -> void:
	Factions.debug_set_attribute(Politics.MORVANE, Politics.RESOURCES, 9)
	assert_int(Factions.attribute(Politics.MORVANE, Politics.RESOURCES)).is_equal(5)
	Factions.debug_set_attribute(Politics.MORVANE, Politics.RESOURCES, 1)
	assert_int(Factions.attribute(Politics.MORVANE, Politics.RESOURCES)).is_equal(1)
	Factions.debug_shift_relation(Politics.VEYR, Politics.SABLE, -2)
	assert_str(String(Factions.relation(Politics.SABLE, Politics.VEYR))).is_equal("hostile")
	Factions.debug_set_standing(Politics.DRAVEN, Politics.COURTED)
	assert_str(String(Factions.standing(Politics.DRAVEN))).is_equal("courted")
	Factions.debug_add_reputation(Politics.DIPLOMAT, Politics.KNOWN_FROM)
	assert_str(String(Factions.reputation_level(Politics.DIPLOMAT))).is_equal("known")
	assert_int(Factions.queued_count()).is_equal(0)
	# Draven's Military is 2, so the event's condition doesn't hold; forced, it fires once all the same.
	Factions.debug_force_event(Fx.EVENT)
	assert_array(Factions.run_dawn(1).fired_events).is_equal([Fx.EVENT])
	assert_bool(GameState.has_flag(Fx.FLAG_EVENT)).is_true()
	assert_array(Factions.run_dawn(2).fired_events).is_empty()
