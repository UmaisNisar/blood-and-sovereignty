extends GdUnitTestSuite
## CivilianHarmRules and ReputationRules (GDD §12.6, §12.7; Q-48, Q-57, Q-58; M11 plan F9): weights, bands and
## a rise reported once, the tags (deliberate and leverage only), the Butcher by intent, leverage on a
## non-deliberate harm, the threat-is-not-harm distinction, and reputation levels with several known at once.

const Fx := preload("res://tests/m11/rules_fixtures.gd")
const S := HarmEventData.Severity
const I := HarmEventData.Intent


func test_weight_is_severity_times_intent_plus_circumstance_at_least_one() -> void:
	# [severity, intent, circumstance, weight]
	var cases: Array = [
		[S.MINOR, I.ACCIDENTAL, 0, 1], [S.SERIOUS, I.RECKLESS, 0, 4], [S.GRAVE, I.DELIBERATE, 0, 9],
		[S.GRAVE, I.RECKLESS, 2, 8], [S.SERIOUS, I.DELIBERATE, -2, 4], [S.MINOR, I.ACCIDENTAL, -2, 1],
		[S.MINOR, I.RECKLESS, 9, 4], [S.GRAVE, I.DELIBERATE, -9, 7],
	]
	for case: Array in cases:
		assert_int(CivilianHarmRules.weight(Fx.harm(case[0], case[1], case[2]))).override_failure_message(str(case)) \
				.is_equal(case[3])


func test_tags_and_the_butcher_follow_intent() -> void:
	# [harm, tags, Butcher added]
	var cases: Array = [
		[Fx.harm(S.GRAVE, I.ACCIDENTAL), [], 0], [Fx.harm(S.GRAVE, I.RECKLESS), [], 1],
		[Fx.harm(S.MINOR, I.DELIBERATE), [Politics.TAG_TARGETED_INNOCENT], 2],
		[Fx.harm(S.MINOR, I.DELIBERATE, 0, true), [Politics.TAG_TARGETED_INNOCENT], 2],
	]
	for case: Array in cases:
		var state := Fx.state()
		var tags := CivilianHarmRules.apply(state, case[0])
		assert_array(tags).is_equal(case[1])
		assert_int(state.reputation[Politics.BUTCHER]).is_equal(case[2])
		assert_int(state.civilian_harm).is_equal(CivilianHarmRules.weight(case[0]))


func test_leverage_on_a_harm_that_is_not_deliberate_is_reported_and_treated_as_deliberate() -> void:
	var state := Fx.state()
	var harm := Fx.harm(S.MINOR, I.ACCIDENTAL, 0, true)
	var tags: Array[StringName] = []
	await assert_error(func() -> void: tags.append_array(CivilianHarmRules.apply(state, harm))).is_push_error(
			"CivilianHarmRules: leverage on a harm that is not deliberate (test harm); treated as deliberate.")
	assert_array(tags).is_equal([Politics.TAG_TARGETED_INNOCENT])
	assert_int(state.civilian_harm).is_equal(3)
	assert_int(state.reputation[Politics.BUTCHER]).is_equal(Politics.BUTCHER_FROM_DELIBERATE)


func test_bands_rise_once_with_a_line_and_a_tag() -> void:
	# [total, band]
	for case: Array in [[0, Politics.HARM_NONE], [1, Politics.HARM_NONE], [2, Politics.HARM_NOTICED],
			[5, Politics.HARM_NOTICED], [6, Politics.HARM_FEARED], [11, Politics.HARM_FEARED],
			[12, Politics.HARM_INFAMOUS]]:
		assert_str(String(Politics.harm_band_of(case[0]))).is_equal(String(case[1]))
	var state := Fx.state()
	var report := PoliticsReport.new()
	state.civilian_harm = 1
	CivilianHarmRules.update_band(state, report)
	assert_array(report.tags).is_empty()
	state.civilian_harm = 7  # Two bands in one dawn: one line, one tag.
	CivilianHarmRules.update_band(state, report)
	assert_str(String(state.harm_band)).is_equal(String(Politics.HARM_FEARED))
	assert_array(report.tags).is_equal([Politics.TAG_HARM_ROSE])
	assert_array(Array(report.harm_lines)).is_equal([CivilianHarmRules.RISE_LINES[Politics.HARM_FEARED]])
	CivilianHarmRules.update_band(state, report)
	assert_int(report.tags.size()).is_equal(1)
	for line: String in CivilianHarmRules.RISE_LINES.values():
		assert_bool(RegEx.create_from_string("[0-9]").search(line) == null).is_true()


func test_a_threat_alone_is_not_harm() -> void:
	var content := Fx.content()
	var state := Fx.state(content)
	# A dawn with a threat recorded only as dialogue's choice tag: no harm event reaches politics.
	var report := PoliticsDawn.run(state, content, Fx.input(3, 0, false, [Fx.queued(&"csq_test_threat", [])]))
	assert_int(state.civilian_harm).is_equal(0)
	assert_array(report.tags).is_empty()
	assert_int(state.reputation[Politics.BUTCHER]).is_equal(0)


func test_reputation_levels_by_absolute_thresholds_several_known_at_once() -> void:
	var state := Fx.state()
	for case: Array in [[0, Politics.UNKNOWN], [2, Politics.UNKNOWN], [3, Politics.WHISPERED],
			[5, Politics.WHISPERED], [6, Politics.KNOWN], [40, Politics.KNOWN]]:
		state.reputation[Politics.GHOST] = case[0]
		assert_str(String(ReputationRules.level(state, Politics.GHOST))).is_equal(String(case[1]))
	ReputationRules.add(state, Politics.ARCHITECT, 6)
	ReputationRules.add(state, Politics.DIPLOMAT, 3)
	assert_array(ReputationRules.at_level(state)).is_equal([Politics.GHOST, Politics.ARCHITECT])
	assert_array(ReputationRules.at_level(state, Politics.WHISPERED)).is_equal([Politics.DIPLOMAT])
	assert_dict(ReputationRules.levels(state)).is_equal({Politics.GHOST: Politics.KNOWN,
			Politics.DIPLOMAT: Politics.WHISPERED, Politics.BUTCHER: Politics.UNKNOWN, Politics.ARCHITECT: Politics.KNOWN})
	await assert_error(func() -> void: ReputationRules.add(state, Politics.GHOST, -1)).is_push_error(
			"ReputationRules.add(ghost, -1): needs a state, a reputation and an amount above 0; nothing changed.")
	assert_int(state.reputation[Politics.GHOST]).is_equal(40)
