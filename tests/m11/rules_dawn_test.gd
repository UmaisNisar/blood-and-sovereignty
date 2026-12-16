extends GdUnitTestSuite
## PoliticsDawn end to end (TDD §8.3 steps 2b–6; M11 plan F4) with a small fixture content: each outcome below
## is only possible in the plan's order, the report's lines come in report order with no digits, rumours obey
## priority, ties and cooldowns, and the same input twice gives the same state and report.

const Fx := preload("res://tests/m11/rules_fixtures.gd")
const E := PoliticalEffectData.Type
const C := PoliticalConditionData.Type
const S := HarmEventData.Severity
const I := HarmEventData.Intent
const DRAVEN := Fx.DRAVEN
const SABLE := Fx.SABLE
const VEYR := Fx.VEYR


## Draven hunts once it is watchful (so only after attribution); Sable looks into an attack waiting on it (so
## only after the queue). The paralysis rumour can only show once step 5 has placed it.
func _content() -> PoliticsContent:
	var hunt := Fx.event(&"fe_test_hunt", DRAVEN, 5, 3, [Fx.effect(E.SHIFT_RELATION, DRAVEN, &"", -1, 0, &"", VEYR)],
			[Fx.condition(C.STANDING_IN, DRAVEN, &"", [Politics.WATCHFUL] as Array[StringName])], false,
			Politics.RETALIATE, "{family} hunts for you.")
	var look := Fx.event(&"fe_test_look", SABLE, 1, 3, [], [Fx.condition(C.UNSOLVED_ATTACK_ON, SABLE)], false,
			Politics.INVESTIGATE, "{family} looks into the attack.")
	var paralysed := Fx.rumour(&"rm_test_paralysed", 5, 3, [Fx.condition(C.CRISIS_ACTIVE, DRAVEN, Politics.PARALYSED)])
	var rumours: Array[RumourData] = [Fx.rumour(&"rm_test_b", 0, 3), paralysed, Fx.rumour(&"rm_test_a", 0, 3)]
	return Fx.content(Fx.events([hunt, look]), rumours)


func _dawn_one() -> PoliticsDawnInput:
	var queue: Array[Dictionary] = [Fx.queued(&"csq_test_strike",
			[Fx.effect(E.RECORD_ATTACK, DRAVEN, &"", 4, 0, Politics.BY_UNKNOWN)])]  # Intelligence 2 + 4: traced.
	return Fx.input(1, 0, false, queue)


func _dawn_two() -> PoliticsDawnInput:
	var queue: Array[Dictionary] = [
		Fx.queued(&"csq_test_first", [Fx.effect(E.SET_STANDING, VEYR, &"", 0, 0, Politics.COURTED),
				Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.MILITARY, -2),
				Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.INFLUENCE, -2)], [Fx.harm(S.MINOR, I.DELIBERATE)]),
		Fx.queued(&"csq_test_second", [Fx.effect(E.SET_STANDING, VEYR, &"", 0, 0, Politics.WATCHFUL),
				Fx.effect(E.RECORD_ATTACK, SABLE, &"", 0, 0, Politics.BY_UNKNOWN)]),
	]
	return Fx.input(2, 0, false, queue)


func test_the_steps_run_in_the_plan_s_order() -> void:
	var content := _content()
	var state := Fx.state(content)
	state.families[DRAVEN][PoliticsState.KEY_INFORMANT] = true  # Reliable on Draven: its crisis lines show.
	var one := PoliticsDawn.run(state, content, _dawn_one())
	assert_array(Array(one.attribution_lines)).is_equal(["Test Draven does not know who struck it."])
	assert_array(one.fired_events).is_empty()  # Unaware yet: the attack is only investigated at a later dawn.
	assert_str(String(state.standing(DRAVEN))).is_equal(String(Politics.UNAWARE))
	var two := PoliticsDawn.run(state, content, _dawn_two())
	# 2b: oldest first, effects then harm.
	assert_str(String(state.standing(VEYR))).is_equal(String(Politics.WATCHFUL))
	assert_array(two.tags).is_equal([Politics.TAG_TARGETED_INNOCENT, Politics.TAG_HARM_ROSE])
	# 3 then 4: the night-one attack came to light (watchful), so Draven hunts; tonight's waits (Sable looks).
	assert_str(String(state.standing(SABLE))).is_equal(String(Politics.UNAWARE))
	assert_int(state.attacks.size()).is_equal(1)
	assert_array(two.fired_events).is_equal([&"fe_test_hunt", &"fe_test_look"])
	assert_str(String(state.relation(DRAVEN, VEYR))).is_equal(String(Politics.HOSTILE))
	# 4 then 5: Draven acted before the blows paralysed it; 5 then 6: the rumour saw the paralysis.
	assert_bool(state.has_crisis(DRAVEN, Politics.PARALYSED)).is_true()
	assert_array(Array(two.rumours)).is_equal(["They say rm_test_paralysed."])
	assert_array(Array(two.all_lines())).is_equal([
		"Test Sable does not know who struck it.", "Test Draven has traced an earlier attack back to you.",
		"Test Draven hunts for you.", "Test Sable looks into the attack.",
		"Test Draven is reeling and has stopped acting.",
		CivilianHarmRules.RISE_LINES[Politics.HARM_NOTICED], "They say rm_test_paralysed.",
	])
	for line: String in two.all_lines():
		assert_bool(RegEx.create_from_string("[0-9]").search(line) == null).override_failure_message(line).is_true()
	assert_array(Crises.invariant_problems(state, content)).is_empty()


func test_recovery_and_crisis_lines_show_only_at_reliable_or_excellent() -> void:
	var content := Fx.content()
	# [name, what Adrian has on Draven, map room, shown]. A RECORD_INTEL queued tonight counts: the tier is read
	# after the step that makes the line.
	var cases: Array = [
		["limited", {}, false, false], ["map room alone is limited", {}, true, false],
		["informant: reliable", {PoliticsState.KEY_INFORMANT: true}, false, true],
		["double agent: excellent", {PoliticsState.KEY_DOUBLE_AGENT: true}, false, true],
		["intel tonight: reliable", {"intel": true}, false, true],
		["intel tonight and map room: excellent", {"intel": true}, true, true],
	]
	for case: Array in cases:
		var state := Fx.state(content)
		for key: String in case[1]:
			if key != "intel":
				state.families[DRAVEN][key] = case[1][key]
		var strike: Array = [Fx.effect(E.RECORD_ATTACK, DRAVEN, &"", 0, 0, Politics.BY_ADRIAN),
				Fx.effect(E.REMOVE_FIGURE, &"", Fx.FIGURE), Fx.effect(E.CHANGE_ATTRIBUTE, DRAVEN, Politics.MILITARY, -2)]
		if case[1].has("intel"):
			strike.append(Fx.effect(E.RECORD_INTEL, DRAVEN))
		var queue: Array[Dictionary] = [Fx.queued(&"csq_test_strike", strike)]
		var nothing: Array[Dictionary] = []
		var recovery: Array = []
		var attribution: Array = []
		for night: int in [1, 2, 3, 4]:
			var input := Fx.input(night, 0, case[2], queue if night == 1 else nothing)
			var report := PoliticsDawn.run(state, content, input)
			recovery.append_array(Array(report.recovery_lines))
			attribution.append_array(Array(report.attribution_lines))
		# Fragmented and paralysed at night one, the post filled at night four.
		assert_str(String(state.figure_state(Fx.FIGURE))).is_equal(String(Politics.FIGURE_PRESENT))
		var expected: Array = [] if not case[3] else ["Test Draven's fighters are scattered.",
				"Test Draven is reeling and has stopped acting.", "Test Draven has begun to act again.",
				"Test Draven has filled the post of the test lieutenant.", "Test Draven has regrouped its fighters."]
		assert_array(recovery).override_failure_message("%s: %s" % [case[0], recovery]).is_equal(expected)
		# Attribution lines are visible acts: shown at every tier.
		assert_array(attribution).is_equal(["Test Draven knows you were behind the attack on it."])


func test_rumours_take_priority_then_never_shown_then_oldest_then_id_within_cooldowns() -> void:
	var rumours: Array[RumourData] = [Fx.rumour(&"rm_test_b", 0, 1), Fx.rumour(&"rm_test_c", 9, 3),
			Fx.rumour(&"rm_test_a", 0, 1)]
	var content := Fx.content([], rumours)
	var state := Fx.state(content)
	var shown: Array = []
	for night: int in [1, 2, 3, 4, 5]:
		shown.append_array(Array(PoliticsDawn.run(state, content, Fx.input(night)).rumours))
	# c (highest) whenever its cooldown of 3 allows; otherwise never shown first, by id; then the one shown
	# longest ago. One per dawn.
	assert_array(shown).is_equal(["They say rm_test_c.", "They say rm_test_a.", "They say rm_test_b.",
			"They say rm_test_c.", "They say rm_test_a."])


func test_the_same_input_twice_gives_the_same_state_and_report() -> void:
	var content := _content()
	var results: Array = []
	for run: int in 2:
		var state := Fx.state(content)
		var lines := PackedStringArray()
		var tags: Array[StringName] = []
		for input: PoliticsDawnInput in [_dawn_one(), _dawn_two(), Fx.input(3), Fx.input(4), Fx.input(5)]:
			var report := PoliticsDawn.run(state, content, input)
			lines.append_array(report.all_lines())
			tags.append_array(report.tags)
		results.append([state.snapshot(), lines, tags])
	assert_dict(results[0][0]).is_equal(results[1][0])
	assert_array(Array(results[0][1])).is_equal(Array(results[1][1]))
	assert_array(results[0][2]).is_equal(results[1][2])


func test_forced_events_pass_through_and_a_missing_argument_is_refused() -> void:
	var content := _content()
	var state := Fx.state(content)
	var forced: Array[StringName] = [&"fe_test_hunt"]
	assert_array(PoliticsDawn.run(state, content, Fx.input(1), forced).fired_events).is_equal([&"fe_test_hunt"])
	var report: Array[PoliticsReport] = []
	await assert_error(func() -> void: report.append(PoliticsDawn.run(state, null, Fx.input(2)))).is_push_error(
			"PoliticsDawn.run(): needs a state, content and an input; nothing happened.")
	assert_array(Array(report[0].all_lines())).is_empty()
