extends GdUnitTestSuite
## FamilyTurn (GDD §12.4.5, M11 plan F6): priority, the tie-break (never fired, then oldest, then id), cooldowns,
## at most two per dawn and one per family, shared events, paralysis, the succession filter, story conditions,
## forced events, and firing. Fixture content only (rules_fixtures.gd).

const Fx := preload("res://tests/m11/rules_fixtures.gd")
const E := PoliticalEffectData.Type
const C := PoliticalConditionData.Type
const DRAVEN := Fx.DRAVEN
const SABLE := Fx.SABLE
const VEYR := Fx.VEYR
const MORVANE := Fx.MORVANE


func _ids(events: Array[FamilyEventData]) -> Array:
	return events.map(func(event: FamilyEventData) -> String: return String(event.id))


func _pick(content: PoliticsContent, state: PoliticsState, night: int = 5,
		forced: Array[StringName] = []) -> Array:
	return _ids(FamilyTurn.pick(state, content, Fx.input(night), forced))


func test_priority_then_one_per_family_then_two_in_all() -> void:
	var content := Fx.content(Fx.events([
		Fx.event(&"fe_a_draven_low", DRAVEN, 1), Fx.event(&"fe_b_draven_high", DRAVEN, 9),
		Fx.event(&"fe_c_sable", SABLE, 5), Fx.event(&"fe_d_veyr", VEYR, 2),
	]))
	assert_array(_pick(content, Fx.state(content))).is_equal(["fe_b_draven_high", "fe_c_sable"])


func test_ties_break_never_fired_then_oldest_then_id() -> void:
	var content := Fx.content(Fx.events([
		Fx.event(&"fe_z", DRAVEN, 3), Fx.event(&"fe_y", SABLE, 3), Fx.event(&"fe_x", VEYR, 3),
		Fx.event(&"fe_w", MORVANE, 3),
	]))
	var state := Fx.state(content)
	# None fired: by id.
	assert_array(_pick(content, state)).is_equal(["fe_w", "fe_x"])
	# Fired ones go after the never-fired; among fired, the oldest first.
	state.event_nights = {&"fe_w": 1, &"fe_x": 0}
	assert_array(_pick(content, state)).is_equal(["fe_y", "fe_z"])
	state.event_nights = {&"fe_w": 1, &"fe_x": 0, &"fe_y": 2, &"fe_z": 1}
	assert_array(_pick(content, state)).is_equal(["fe_x", "fe_w"])


func test_cooldowns_and_once_only() -> void:
	var content := Fx.content(Fx.events([Fx.event(&"fe_cool", DRAVEN, 1, 3), Fx.event(&"fe_once", SABLE, 1, 0)]))
	var state := Fx.state(content)
	state.event_nights = {&"fe_cool": 5, &"fe_once": 1}
	# Fired at night 5 with cooldown 3: not at 6 or 7, again at 8. Once only: never again.
	for case: Array in [[6, []], [7, []], [8, ["fe_cool"]], [40, ["fe_cool"]]]:
		assert_array(_pick(content, state, case[0])).override_failure_message("night %d" % case[0]) \
				.is_equal(case[1])


func test_shared_events_count_against_the_total_only() -> void:
	var content := Fx.content(Fx.events([
		Fx.event(&"fe_shared_a", &"", 9), Fx.event(&"fe_shared_b", &"", 8), Fx.event(&"fe_draven", DRAVEN, 7),
	]))
	assert_array(_pick(content, Fx.state(content))).is_equal(["fe_shared_a", "fe_shared_b"])
	content = Fx.content(Fx.events([Fx.event(&"fe_shared", &"", 1), Fx.event(&"fe_draven", DRAVEN, 7),
			Fx.event(&"fe_draven_2", DRAVEN, 6)]))
	assert_array(_pick(content, Fx.state(content))).is_equal(["fe_draven", "fe_shared"])


func test_conditions_paralysis_and_succession_filter_events() -> void:
	var weak := Fx.condition(C.ATTRIBUTE_AT_LEAST, DRAVEN, Politics.MILITARY, [], 2, true)  # Military at most 1.
	var content := Fx.content(Fx.events([
		Fx.event(&"fe_needs_weak", DRAVEN, 9, 3, [], [weak]), Fx.event(&"fe_draven", DRAVEN, 1),
		Fx.event(&"fe_sable", SABLE, 1), Fx.event(&"fe_sable_contender", SABLE, 0, 3, [], [], true),
	]))
	var state := Fx.state(content)
	assert_array(_ids(FamilyTurn.eligible(state, content, Fx.input(5), DRAVEN))).is_equal(["fe_draven"])
	state.set_attribute(DRAVEN, Politics.MILITARY, 1)
	assert_array(_ids(FamilyTurn.eligible(state, content, Fx.input(5), DRAVEN))).is_equal(["fe_needs_weak",
			"fe_draven"])
	# Out of succession, a during_succession event may fire too; in succession, only those.
	assert_array(_ids(FamilyTurn.eligible(state, content, Fx.input(5), SABLE))).is_equal(["fe_sable",
			"fe_sable_contender"])
	Fx.apply(state, content, [Fx.effect(E.REMOVE_HEAD, SABLE)])
	assert_array(_ids(FamilyTurn.eligible(state, content, Fx.input(5), SABLE))).is_equal(["fe_sable_contender"])
	# Paralysed: none at all.
	state.crises_of(DRAVEN)[Politics.PARALYSED] = 2
	assert_array(_ids(FamilyTurn.eligible(state, content, Fx.input(5), DRAVEN))).is_empty()
	assert_array(_pick(content, state)).is_equal(["fe_sable_contender"])


func test_story_conditions_read_the_view() -> void:
	var flag := ConditionData.new()
	flag.type = ConditionData.Type.FLAG_SET
	flag.subject = &"flag_test_rules"
	var event := Fx.event(&"fe_flagged", DRAVEN, 1)
	event.conditions.append(flag)
	var content := Fx.content(Fx.events([event]))
	var state := Fx.state(content)
	var input := Fx.input(5)
	assert_array(_ids(FamilyTurn.pick(state, content, input))).is_empty()
	input.view = WorldView.of([&"flag_test_rules"], {}, [])
	assert_array(_ids(FamilyTurn.pick(state, content, input))).is_equal(["fe_flagged"])
	input.view = null
	assert_array(_ids(FamilyTurn.pick(state, content, input))).is_empty()


func test_forced_events_fire_first_regardless_and_count_against_the_limits() -> void:
	var never := Fx.condition(C.NOTORIETY_AT_LEAST, &"", &"", [], 999)
	var content := Fx.content(Fx.events([
		Fx.event(&"fe_blocked", DRAVEN, 0, 0, [], [never]), Fx.event(&"fe_draven", DRAVEN, 9),
		Fx.event(&"fe_sable", SABLE, 5), Fx.event(&"fe_veyr", VEYR, 4),
	]))
	var state := Fx.state(content)
	state.event_nights = {&"fe_blocked": 4}
	state.crises_of(DRAVEN)[Politics.PARALYSED] = 1
	var forced: Array[StringName] = [&"fe_blocked", &"fe_blocked"]
	assert_array(_pick(content, state, 5, forced)).is_equal(["fe_blocked", "fe_sable"])
	forced = [&"fe_veyr", &"fe_blocked"]
	assert_array(_pick(content, state, 5, forced)).is_equal(["fe_veyr", "fe_blocked"])
	forced = [&"fe_nobody"]
	var picked: Array = []
	await assert_error(func() -> void: picked.append_array(_pick(content, state, 5, forced))).is_push_error(
			"FamilyTurn.pick(): forced event 'fe_nobody' is not in the content; skipped.")
	assert_array(picked).is_equal(["fe_sable", "fe_veyr"])


func test_firing_applies_effects_records_the_night_and_reports() -> void:
	var event := Fx.event(&"fe_raid", DRAVEN, 1, 3, [Fx.effect(E.SHIFT_RELATION, DRAVEN, &"", -1, 0, &"", VEYR)],
			[], false, Politics.RETALIATE, "{family} raids the docks.")
	event.consequence = &"csq_test_raid"
	var content := Fx.content(Fx.events([event]))
	var state := Fx.state(content)
	var report := PoliticsReport.new()
	var input := Fx.input(6)
	FamilyTurn.fire(state, content, input, FamilyTurn.pick(state, content, input), report)
	assert_str(String(state.relation(DRAVEN, VEYR))).is_equal(String(Politics.HOSTILE))
	assert_int(state.event_nights[&"fe_raid"]).is_equal(6)
	assert_array(report.fired_events).is_equal([&"fe_raid"])
	assert_array(report.consequences).is_equal([&"csq_test_raid"])
	assert_array(Array(report.event_lines)).is_equal(["Test Draven raids the docks."])
