extends GdUnitTestSuite
## IntelAssessment (GDD §12.4.8, Q-51; M11 plan F10): each path to each tier, the recent-operation window's
## boundary, and the phrases per tier (vague only at limited, skipping empty; specific at reliable; excellent
## adds vulnerabilities and likely reactions). Fixture content only (rules_fixtures.gd).

const Fx := preload("res://tests/m11/rules_fixtures.gd")
const E := PoliticalEffectData.Type
const K := AssessmentPhraseData.Kind
const DRAVEN := Fx.DRAVEN
const SABLE := Fx.SABLE


func test_each_path_to_each_tier() -> void:
	var content := Fx.content()
	# [informant, double agent, last intel night, map room, night, tier]
	var cases: Array = [
		[false, false, -1, false, 5, Politics.LIMITED], [false, false, -1, true, 5, Politics.LIMITED],
		[true, false, -1, false, 5, Politics.RELIABLE], [true, false, -1, true, 5, Politics.EXCELLENT],
		[false, true, -1, false, 5, Politics.EXCELLENT],
		[false, false, 5, false, 5, Politics.RELIABLE], [false, false, 2, false, 5, Politics.RELIABLE],
		[false, false, 1, false, 5, Politics.LIMITED], [false, false, 2, true, 5, Politics.EXCELLENT],
		[false, false, 6, false, 5, Politics.LIMITED],
	]
	for case: Array in cases:
		var state := Fx.state(content)
		state.families[DRAVEN][PoliticsState.KEY_INFORMANT] = case[0]
		state.families[DRAVEN][PoliticsState.KEY_DOUBLE_AGENT] = case[1]
		state.families[DRAVEN][PoliticsState.KEY_LAST_INTEL_NIGHT] = case[2]
		assert_str(String(IntelAssessment.tier(state, DRAVEN, case[4], case[3]))) \
				.override_failure_message(str(case)).is_equal(String(case[5]))
	assert_str(String(IntelAssessment.tier(Fx.state(content), &"family_nobody", 1, true))).is_equal(
			String(Politics.LIMITED))


func _phrases() -> Array[AssessmentPhraseData]:
	var list: Array[AssessmentPhraseData] = [
		Fx.phrase(K.ATTRIBUTE, Politics.MILITARY, "{family}'s army is at full strength.", "{family} seems strong.", 5),
		Fx.phrase(K.ATTRIBUTE, Politics.MILITARY, "{family}'s forces are strong.", "{family} seems strong.", 4),
		Fx.phrase(K.ATTRIBUTE, Politics.INFLUENCE, "{family} holds few officials.", "", 2),
		Fx.phrase(K.STANDING, Politics.UNAWARE, "{family} does not know of you.", ""),
		Fx.phrase(K.RELATION, Politics.HOSTILE, "{family} and {other} are at each other's throats.",
				"There is bad blood between {family} and {other}."),
		Fx.phrase(K.CRISIS, Politics.ISOLATED, "{family} has no friends left.", "{family} seems alone."),
		Fx.phrase(K.HEAD, Politics.HEAD_SUCCESSION, "{family} has no head.", "{family}'s leadership is unclear."),
		Fx.phrase(K.REACTION, Politics.RETALIATE, "{family} is likely to strike back.", ""),
		Fx.phrase(K.REACTION, Politics.NEGOTIATE, "{family} may seek a deal.", ""),
	]
	return list


func test_assessments_per_tier() -> void:
	var raid := Fx.event(&"fe_test_raid", DRAVEN, 1, 3, [], [], false, Politics.RETALIATE)
	var content := Fx.content(Fx.events([raid]), [], _phrases())
	var state := Fx.state(content)
	var limited := IntelAssessment.assess(state, content, DRAVEN, Politics.LIMITED, 5)
	assert_array(Array(limited)).is_equal(["Test Draven seems strong.",
			"There is bad blood between Test Draven and Test Sable.", "Test Draven seems alone."])
	var reliable := [
		"Test Draven's army is at full strength.", "Test Draven holds few officials.", "Test Draven does not know of you.",
		"Test Draven and Test Sable are at each other's throats.", "Test Draven has no friends left.",
	]
	assert_array(Array(IntelAssessment.assess(state, content, DRAVEN, Politics.RELIABLE, 5))).is_equal(reliable)
	# Excellent without an input: the figure's vulnerability, no reactions.
	var excellent := reliable + ["Test Draven's test lieutenant is hated by their own."]
	assert_array(Array(IntelAssessment.assess(state, content, DRAVEN, Politics.EXCELLENT, 5))).is_equal(excellent)
	# With an input: the categories its events could fire now.
	assert_array(Array(IntelAssessment.assess(state, content, DRAVEN, Politics.EXCELLENT, 5, Fx.input(5)))) \
			.is_equal(excellent + ["Test Draven is likely to strike back."])
	state.event_nights[&"fe_test_raid"] = 4
	assert_array(Array(IntelAssessment.assess(state, content, DRAVEN, Politics.EXCELLENT, 5, Fx.input(5)))) \
			.is_equal(excellent)
	# A vacant figure has no vulnerability to read; the succession has its phrase.
	Fx.apply(state, content, [Fx.effect(E.REMOVE_FIGURE, &"", Fx.FIGURE), Fx.effect(E.REMOVE_HEAD, DRAVEN)])
	var lines := Array(IntelAssessment.assess(state, content, DRAVEN, Politics.EXCELLENT, 5))
	assert_array(lines).not_contains(["Test Draven's test lieutenant is hated by their own."])
	assert_array(lines).contains(["Test Draven has no head."])
	for line: String in lines:
		assert_bool(RegEx.create_from_string("[0-9]").search(line) == null).override_failure_message(line).is_true()
