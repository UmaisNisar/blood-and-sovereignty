extends GdUnitTestSuite
## The pure roster rules (M10 plan E3, E4, E6, E7): LoyaltyRules (rows by value and tag, summed and clamped;
## who reacts), TurningRules (every refusal, in order, and the authored result), BetrayalRules (only a
## defector, recruited or active, warned at the previous dawn, with non-empty conditions all met; never a
## HUMAN, whatever its data says).
## Fixture content only (roster_fixtures.gd); conditions read a WorldView built for the test.

const Fixtures := preload("res://tests/m10/fixtures/roster_fixtures.gd")
const HQ := &"loc_demo_hq"


func _view(flags: Array[StringName] = []) -> WorldView:
	var none: Dictionary[StringName, StringName] = {}
	return WorldView.of(flags, none, [])


func _find(id: StringName) -> RecruitData:
	return Fixtures.recruits().find(id)


func test_a_tag_changes_loyalty_by_the_rows_for_the_recruit_s_values() -> void:
	var table := Fixtures.rules()
	var honest: Array[StringName] = [&"honesty"]
	var both: Array[StringName] = [&"honesty", &"ambition"]
	var humane: Array[StringName] = [&"protects_humans", &"honesty"]
	# A manipulation tag and a kept word move the same recruit in opposite directions.
	assert_int(LoyaltyRules.change_for(honest, Fixtures.BROKE_DEAL, table)).is_equal(-20)
	assert_int(LoyaltyRules.change_for(honest, Fixtures.KEPT_WORD, table)).is_equal(15)
	# The same tag moves recruits with different values differently; matching rows add up.
	assert_int(LoyaltyRules.change_for(both, Fixtures.BROKE_DEAL, table)).is_equal(10)
	assert_int(LoyaltyRules.change_for(humane, Fixtures.THREATENED, table)).is_equal(-15)
	assert_int(LoyaltyRules.matching(humane, Fixtures.THREATENED, table).size()).is_equal(2)
	# No row: no change. No table or no tag: no change.
	assert_int(LoyaltyRules.change_for(honest, &"tag_test_unrelated", table)).is_equal(0)
	var none: Array[StringName] = []
	assert_int(LoyaltyRules.change_for(none, Fixtures.BROKE_DEAL, table)).is_equal(0)
	assert_int(LoyaltyRules.change_for(honest, Fixtures.BROKE_DEAL, null)).is_equal(0)
	assert_int(LoyaltyRules.change_for(honest, &"", table)).is_equal(0)


func test_loyalty_is_clamped_to_0_and_100() -> void:
	assert_int(LoyaltyRules.applied(50, -20)).is_equal(30)
	assert_int(LoyaltyRules.applied(10, -20)).is_equal(0)
	assert_int(LoyaltyRules.applied(95, 15)).is_equal(100)
	assert_int(LoyaltyRules.applied(0, -9223372036854775807)).is_equal(0)
	assert_int(LoyaltyRules.applied(100, 9223372036854775807)).is_equal(100)


func test_every_known_recruit_reacts_and_the_lost_and_unknown_do_not() -> void:
	for state: StringName in RecruitState.ALL:
		var expected := state != RecruitState.UNKNOWN and state != RecruitState.LOST
		assert_bool(LoyaltyRules.reacts(state)).append_failure_message(String(state)).is_equal(expected)
	assert_bool(LoyaltyRules.reacts(&"dead")).is_false()


func test_turning_refuses_in_order_and_says_why() -> void:
	var human := _find(Fixtures.HUMAN)
	var ok := [human, RecruitState.RECRUITED, true, false, NightPhase.DUSK, HQ, HQ, 30, 30]
	assert_str(_turning(ok)).is_empty()
	# [what, the argument changed, its value, the reason's start]
	var table: Array[Array] = [
		["no recruit", 0, null, "There is no such recruit."],
		["a defector", 0, _find(Fixtures.DEFECTOR), "They are already a vampire."],
		["a human ally who can't be turned", 0, _find(Fixtures.ALLY), "Turning is not something"],
		["a failed turning", 3, true, "Their turning failed. They can never be turned again."],
		["a candidate", 1, RecruitState.CANDIDATE, "Only a recruit who has joined you"],
		["transitioning", 1, RecruitState.TRANSITIONING, "Only a recruit who has joined you"],
		["active", 1, RecruitState.ACTIVE, "Only a recruit who has joined you"],
		["lost", 1, RecruitState.LOST, "Only a recruit who has joined you"],
		["no consent", 2, false, "They have not given their informed consent."],
		["at night", 4, NightPhase.NIGHT, "A turning can only be done at dusk."],
		["at dawn", 4, NightPhase.DAWN, "A turning can only be done at dusk."],
		["away from the HQ", 5, &"loc_demo_yard", "A turning can only be done at the HQ."],
		["short of Blood", 7, 29, "The HQ's Blood reserve is too low"],
	]
	for row: Array in table:
		var args := ok.duplicate()
		args[row[1]] = row[2]
		assert_str(_turning(args)).append_failure_message(row[0]).starts_with(row[3])
	# A failed turning is reported before anything else about the recruit (it is final).
	var failed_candidate := ok.duplicate()
	failed_candidate[1] = RecruitState.CANDIDATE
	failed_candidate[3] = true
	assert_str(_turning(failed_candidate)).starts_with("Their turning failed")


func _turning(args: Array) -> String:
	return TurningRules.problem(args[0], args[1], args[2], args[3], args[4], args[5], args[6], args[7], args[8])


func test_the_turning_result_is_authored() -> void:
	var human := _find(Fixtures.HUMAN)
	assert_bool(TurningRules.fails(human, _view())).is_false()
	assert_bool(TurningRules.fails(human, _view([Fixtures.FLAG_TURN_FAILS]))).is_true()
	# Same inputs, same result, every time (Q-21).
	for attempt: int in 20:
		assert_bool(TurningRules.fails(human, _view())).is_false()
	# No fail conditions: it never fails.
	assert_bool(TurningRules.fails(_find(Fixtures.ALLY), _view([Fixtures.FLAG_TURN_FAILS]))).is_false()
	assert_bool(TurningRules.fails(null, _view())).is_false()


func test_only_a_defector_with_all_its_conditions_met_betrays() -> void:
	var defector := _find(Fixtures.DEFECTOR)
	var both := _view([Fixtures.FLAG_BETRAY_A, Fixtures.FLAG_BETRAY_B])
	assert_bool(BetrayalRules.betrays(defector, RecruitState.RECRUITED, true, both)).is_true()
	assert_bool(BetrayalRules.betrays(defector, RecruitState.ACTIVE, true, both)).is_true()
	# Not warned at the previous dawn (W3): never, whatever holds.
	assert_bool(BetrayalRules.betrays(defector, RecruitState.RECRUITED, false, both)).is_false()
	# One condition alone is not enough.
	assert_bool(BetrayalRules.betrays(defector, RecruitState.RECRUITED, true, _view([Fixtures.FLAG_BETRAY_A]))).is_false()
	assert_bool(BetrayalRules.betrays(defector, RecruitState.RECRUITED, true, _view([Fixtures.FLAG_BETRAY_B]))).is_false()
	# Only from recruited or active.
	for state: StringName in [RecruitState.UNKNOWN, RecruitState.MET, RecruitState.CANDIDATE, RecruitState.REFUSED,
			RecruitState.TRANSITIONING, RecruitState.LOST]:
		assert_bool(BetrayalRules.betrays(defector, state, true, both)).append_failure_message(String(state)).is_false()
	# A defector with no conditions never betrays (all_met of nothing would be met).
	assert_bool(BetrayalRules.betrays(_find(Fixtures.QUIET), RecruitState.RECRUITED, true, both)).is_false()
	# A HUMAN never betrays, even with conditions that hold.
	var false_human := _find(Fixtures.FALSE_HUMAN)
	assert_bool(ConditionEvaluator.all_met(false_human.betrayal_conditions, _view())).is_true()
	assert_bool(BetrayalRules.betrays(false_human, RecruitState.RECRUITED, true, _view())).is_false()
	assert_bool(BetrayalRules.betrays(false_human, RecruitState.ACTIVE, true, _view())).is_false()
	assert_bool(BetrayalRules.betrays(null, RecruitState.RECRUITED, true, both)).is_false()
