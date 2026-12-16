extends GdUnitTestSuite
## Attribution (GDD §12.4.4, M11 plan F7, Q-61): each kind now, investigation only at a later dawn, the
## Intelligence + exposure threshold, the `worsened` steps. Fixture content only (rules_fixtures.gd).

const Fx := preload("res://tests/m11/rules_fixtures.gd")
const E := PoliticalEffectData.Type
const DRAVEN := Fx.DRAVEN
const SABLE := Fx.SABLE
const VEYR := Fx.VEYR


func _attack(victim: StringName, by: StringName, exposure: int, framed: StringName = &"") -> PoliticalEffectData:
	return Fx.effect(E.RECORD_ATTACK, victim, &"", exposure, 0, by, framed)


func test_worsened_follows_the_plan() -> void:
	var cases: Dictionary = {
		Politics.UNAWARE: Politics.WATCHFUL, Politics.WATCHFUL: Politics.STANDING_HOSTILE,
		Politics.STANDING_HOSTILE: Politics.AT_WAR, Politics.AT_WAR: Politics.AT_WAR,
		Politics.COURTED: Politics.WATCHFUL, Politics.STANDING_ALLIED: Politics.COURTED,
		Politics.COERCED: Politics.COERCED,
	}
	for standing: StringName in Politics.STANDINGS:
		assert_str(String(Attribution.worsened(standing))).override_failure_message(String(standing)) \
				.is_equal(String(cases[standing]))


func test_each_kind_of_attribution_now() -> void:
	var content := Fx.content()
	# Adrian: standing worsens now, nothing waits.
	var state := Fx.state(content)
	var report := PoliticsReport.new()
	PoliticalEffectApplier.apply(state, content, Fx.effects([_attack(SABLE, Politics.BY_ADRIAN, 1)]), 3, report)
	assert_str(String(state.standing(SABLE))).is_equal(String(Politics.WATCHFUL))
	assert_array(state.attacks).is_empty()
	assert_array(Array(report.attribution_lines)).is_equal(["Test Sable knows you were behind the attack on it."])
	# Framed: the relation with the framed family worsens now, the attack waits, standing untouched.
	state = Fx.state(content)
	report = PoliticsReport.new()
	PoliticalEffectApplier.apply(state, content, Fx.effects([_attack(VEYR, Politics.BY_FRAMED, 2, SABLE)]), 3, report)
	assert_str(String(state.relation(VEYR, SABLE))).is_equal(String(Politics.DISTRUSTFUL))
	assert_str(String(state.standing(VEYR))).is_equal(String(Politics.UNAWARE))
	assert_array(state.attacks).is_equal([{"victim": VEYR, "attribution": Politics.BY_FRAMED, "framed": SABLE,
			"exposure": 2, "night": 3}])
	assert_array(Array(report.attribution_lines)).is_equal(["Test Veyr blames Test Sable for the attack on it."])
	# Unknown: waits; nothing changes now.
	state = Fx.state(content)
	PoliticalEffectApplier.apply(state, content, Fx.effects([_attack(DRAVEN, Politics.BY_UNKNOWN, 2, SABLE)]), 3)
	assert_str(String(state.standing(DRAVEN))).is_equal(String(Politics.UNAWARE))
	assert_str(String(state.relation(DRAVEN, SABLE))).is_equal(String(Politics.HOSTILE))
	assert_str(String(state.attacks[0]["framed"])).is_empty()


func test_investigation_happens_only_at_a_later_dawn_and_once() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	PoliticalEffectApplier.apply(state, content, Fx.effects([_attack(SABLE, Politics.BY_UNKNOWN, 1)]), 3)
	var report := PoliticsReport.new()
	Attribution.investigate(state, content, 3, report)
	assert_int(state.attacks.size()).is_equal(1)
	assert_str(String(state.standing(SABLE))).is_equal(String(Politics.UNAWARE))
	Attribution.investigate(state, content, 4, report)
	assert_array(state.attacks).is_empty()
	assert_str(String(state.standing(SABLE))).is_equal(String(Politics.WATCHFUL))
	assert_array(Array(report.attribution_lines)).is_equal(["Test Sable has traced an earlier attack back to you."])
	Attribution.investigate(state, content, 5, report)
	assert_str(String(state.standing(SABLE))).is_equal(String(Politics.WATCHFUL))


func test_intelligence_plus_exposure_decides_and_unsolved_attacks_are_dropped() -> void:
	var content := Fx.content()
	# Q-61: traced when Intelligence + exposure >= Politics.TRACE_THRESHOLD (6), for framed and unknown attacks.
	# [name, victim Intelligence, exposure, traced]
	var cases: Array = [
		["low exposure hidden (sum 5)", 2, 3, false], ["the boundary traced (sum 6)", 2, 4, true],
		["high exposure, low Intelligence", 1, 5, true], ["a perfect operation fools Intelligence 5", 5, 0, false],
		["Intelligence 0 never traces", 0, 5, false], ["well above", 5, 5, true],
	]
	for case: Array in cases:
		for by: StringName in [Politics.BY_FRAMED, Politics.BY_UNKNOWN]:
			var state := Fx.state(content)
			state.set_attribute(DRAVEN, Politics.INTELLIGENCE, case[1])
			PoliticalEffectApplier.apply(state, content, Fx.effects([_attack(DRAVEN, by, case[2], SABLE)]), 1)
			var report := PoliticsReport.new()
			Attribution.investigate(state, content, 2, report)
			var what := "%s, %s" % [case[0], by]
			var expected := Politics.WATCHFUL if case[3] else Politics.UNAWARE
			assert_str(String(state.standing(DRAVEN))).override_failure_message(what).is_equal(String(expected))
			assert_bool(Attribution.traced(case[1], case[2])).override_failure_message(what).is_equal(case[3])
			assert_array(state.attacks).override_failure_message(what).is_empty()
			assert_int(report.attribution_lines.size()).override_failure_message(what).is_equal(1 if case[3] else 0)
			# A framed relation stays worse either way.
			if by == Politics.BY_FRAMED:
				assert_str(String(state.relation(DRAVEN, SABLE))).is_equal(String(Politics.HOSTILE))
	# Blamed on Adrian: known at once, whatever the exposure; nothing waits.
	for exposure: int in [0, 5]:
		var state := Fx.state(content)
		state.set_attribute(DRAVEN, Politics.INTELLIGENCE, 0)
		PoliticalEffectApplier.apply(state, content, Fx.effects([_attack(DRAVEN, Politics.BY_ADRIAN, exposure)]), 1)
		assert_str(String(state.standing(DRAVEN))).is_equal(String(Politics.WATCHFUL))
		assert_array(state.attacks).is_empty()
	# Intelligence is read at the investigation, not when the attack happened.
	var state := Fx.state(content)
	PoliticalEffectApplier.apply(state, content, Fx.effects([_attack(DRAVEN, Politics.BY_UNKNOWN, 3)]), 1)
	state.set_attribute(DRAVEN, Politics.INTELLIGENCE, 3)
	Attribution.investigate(state, content, 2)
	assert_str(String(state.standing(DRAVEN))).is_equal(String(Politics.WATCHFUL))
