extends GdUnitTestSuite
## The Roster's own rules (M10 plan E2–E4, E7): story transitions (met, candidate, refused only; never back,
## never past recruited), loyalty from every path that records a choice tag (GameState.choice_recorded:
## record_choice, a consequence, apply_effects), clamped, for known recruits only; `changed` once per call;
## the dawn's betrayal (only a defector with all its authored conditions, its consequence applied, never a
## HUMAN); the debug setters (which can't make an unloadable save); reset (and GameState.reset). A fresh
## Roster (the autoload's script) with fixture content (roster_fixtures.gd); the real GameState.

const Fixtures := preload("res://tests/m10/fixtures/roster_fixtures.gd")
const FakeHeadquarters := preload("res://tests/m9/fixtures/night_fake_headquarters.gd")
const FakeNight := preload("res://tests/m10/fixtures/roster_fake_night.gd")
const RosterScript := preload("res://systems/roster/roster_manager.gd")
const HUMAN := Fixtures.HUMAN
const DEFECTOR := Fixtures.DEFECTOR

var _fixtures: Fixtures
var _roster: RosterScript
var _changes: int = 0
var _recorded: Array[Array] = []


func before_test() -> void:
	_fixtures = Fixtures.new()
	_fixtures.install()
	var hq := auto_free(FakeHeadquarters.new()) as FakeHeadquarters
	var night := auto_free(FakeNight.new()) as FakeNight
	_roster = auto_free(Fixtures.roster(hq, night)) as RosterScript
	add_child(_roster)
	_changes = 0
	_recorded.clear()
	_roster.changed.connect(func() -> void: _changes += 1)
	GameState.choice_recorded.connect(_on_choice_recorded)


func after_test() -> void:
	GameState.choice_recorded.disconnect(_on_choice_recorded)
	_fixtures.restore()


func _on_choice_recorded(tag: StringName, source: StringName) -> void:
	_recorded.append([tag, source])


func test_the_story_may_set_only_met_candidate_and_refused_forward() -> void:
	# [from, to, allowed]
	var table: Array[Array] = [
		[RecruitState.UNKNOWN, RecruitState.MET, true],
		[RecruitState.UNKNOWN, RecruitState.CANDIDATE, true],
		[RecruitState.UNKNOWN, RecruitState.REFUSED, true],
		[RecruitState.MET, RecruitState.CANDIDATE, true],
		[RecruitState.MET, RecruitState.REFUSED, true],
		[RecruitState.CANDIDATE, RecruitState.REFUSED, true],
		[RecruitState.REFUSED, RecruitState.CANDIDATE, true],
		[RecruitState.CANDIDATE, RecruitState.MET, false],
		[RecruitState.REFUSED, RecruitState.MET, false],
		[RecruitState.RECRUITED, RecruitState.CANDIDATE, false],
		[RecruitState.RECRUITED, RecruitState.REFUSED, false],
		[RecruitState.RECRUITED, RecruitState.MET, false],
		[RecruitState.ACTIVE, RecruitState.REFUSED, false],
		[RecruitState.LOST, RecruitState.CANDIDATE, false],
		[RecruitState.MET, RecruitState.RECRUITED, false],
		[RecruitState.CANDIDATE, RecruitState.RECRUITED, false],
		[RecruitState.CANDIDATE, RecruitState.TRANSITIONING, false],
		[RecruitState.CANDIDATE, RecruitState.ACTIVE, false],
		[RecruitState.CANDIDATE, RecruitState.LOST, false],
		[RecruitState.MET, RecruitState.UNKNOWN, false],
		[RecruitState.MET, &"dead", false],
	]
	var id := HUMAN
	for row: Array in table:
		var label := "%s → %s" % [row[0], row[1]]
		_put(id, row[0])
		assert_str(String(_roster.get_state(id))).append_failure_message(label).is_equal(String(row[0]))
		_changes = 0
		var result := _roster.set_state_from_story(id, row[1])
		assert_int(result).append_failure_message(label).is_equal(OK if row[2] else ERR_UNAVAILABLE)
		assert_str(String(_roster.get_state(id))).append_failure_message(label) \
				.is_equal(String(row[1] if row[2] else row[0]))
		assert_int(_changes).append_failure_message(label).is_equal(1 if row[2] else 0)
	# The same state again is OK and sends nothing; an unknown recruit is refused.
	_changes = 0
	assert_int(_roster.set_state_from_story(id, RecruitState.MET)).is_equal(OK)
	assert_int(_changes).is_equal(0)
	assert_int(_roster.set_state_from_story(&"recruit_test_nobody", RecruitState.MET)).is_equal(ERR_DOES_NOT_EXIST)


## Puts `id` (HUMAN) in `state` through a loaded section (only a loaded save or a turning makes it active).
func _put(id: StringName, state: StringName) -> void:
	_roster.reset()
	if state == RecruitState.UNKNOWN:
		return
	_roster.load_save_data({String(id): {"state": String(state), "loyalty": 50, "consent": state == RecruitState.ACTIVE,
			"turning_failed": false, "nights_left": 0, "lost_reason": "left" if state == RecruitState.LOST else "", "warned": false}})


func test_a_recruit_becomes_known_at_their_start_loyalty() -> void:
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(50)  # Not met yet: what they would start at.
	assert_bool(_roster.to_save_data().is_empty()).is_true()
	_roster.set_state_from_story(HUMAN, RecruitState.MET)
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(50)
	assert_str(String(_roster.loyalty_band(HUMAN))).is_equal("steady")
	assert_str(String(_roster.loyalty_band(Fixtures.ALLY))).is_equal("devoted")
	assert_str(String(_roster.loyalty_band(DEFECTOR))).is_equal("wavering")
	assert_int(_roster.get_loyalty(&"recruit_test_nobody")).is_equal(0)


func test_two_tags_move_loyalty_in_opposite_directions_through_every_recording_path() -> void:
	_roster.set_state_from_story(HUMAN, RecruitState.MET)
	_roster.set_state_from_story(DEFECTOR, RecruitState.MET)
	# record_choice (what dialogue's consequences end in; the debug menu).
	_changes = 0
	GameState.record_choice(Fixtures.BROKE_DEAL, &"dlg_test")
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(30)  # honesty -20
	assert_int(_roster.get_loyalty(DEFECTOR)).is_equal(30)  # honesty -20, ambition +30
	assert_int(_changes).is_equal(1)
	# A consequence bundle (dialogue's story.apply).
	assert_bool(GameState.apply_consequence(Fixtures.CSQ_BROKE_DEAL, &"dlg_test")).is_true()
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(10)
	# apply_effects (the debug menu's effects).
	var kept := StoryEffectData.new()
	kept.type = StoryEffectData.Type.RECORD_CHOICE
	kept.subject = Fixtures.KEPT_WORD
	var effects: Array[StoryEffectData] = [kept]
	GameState.apply_effects(effects, &"debug")
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(25)
	assert_int(_roster.get_loyalty(DEFECTOR)).is_equal(55)
	assert_array(_recorded).is_equal([[Fixtures.BROKE_DEAL, &"dlg_test"], [Fixtures.BROKE_DEAL, &"dlg_test"],
			[Fixtures.KEPT_WORD, &"debug"]])
	# A tag no rule mentions changes nothing and sends nothing.
	_changes = 0
	GameState.record_choice(&"tag_test_unrelated", &"dlg_test")
	assert_int(_changes).is_equal(0)


func test_loyalty_is_clamped_and_only_known_recruits_who_are_not_lost_react() -> void:
	_roster.set_state_from_story(HUMAN, RecruitState.CANDIDATE)
	_roster.debug_set_state(Fixtures.ALLY, RecruitState.LOST)
	for time: int in 4:
		GameState.record_choice(Fixtures.BROKE_DEAL, &"dlg_test")
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(0)
	assert_str(String(_roster.loyalty_band(HUMAN))).is_equal("wavering")
	for time: int in 8:
		GameState.record_choice(Fixtures.KEPT_WORD, &"dlg_test")
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(100)
	_changes = 0
	GameState.record_choice(Fixtures.KEPT_WORD, &"dlg_test")
	assert_int(_changes).is_equal(0)  # Already 100: nothing changed, nothing sent.
	# The lost ally and the unknown defector don't react.
	GameState.record_choice(Fixtures.THREATENED, &"dlg_test")
	assert_int(_roster.get_loyalty(Fixtures.ALLY)).is_equal(95)
	assert_bool(_roster.to_save_data().has(String(DEFECTOR))).is_false()
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(95)


func test_choice_recorded_is_sent_once_per_tag_and_never_by_a_load() -> void:
	var two := ConsequenceData.new()
	two.id = &"csq_test_two_tags"
	for tag: StringName in [Fixtures.KEPT_WORD, Fixtures.THREATENED]:
		var effect := StoryEffectData.new()
		effect.type = StoryEffectData.Type.RECORD_CHOICE
		effect.subject = tag
		two.story_effects.append(effect)
	GameState.consequence_registry.consequences.append(two)
	GameState.apply_consequence(&"csq_test_two_tags", &"dlg_two")
	assert_array(_recorded).is_equal([[Fixtures.KEPT_WORD, &"dlg_two"], [Fixtures.THREATENED, &"dlg_two"]])
	var saved := GameState.to_save_data()
	_recorded.clear()
	GameState.load_save_data(JSON.parse_string(JSON.stringify(saved)) as Dictionary)
	assert_array(_recorded).is_empty()
	assert_int(GameState.get_choices().size()).is_equal(2)


func test_at_dawn_only_a_defector_whose_conditions_all_hold_betrays_and_its_consequence_applies() -> void:
	_roster.debug_set_state(DEFECTOR, RecruitState.RECRUITED)
	_roster.debug_set_state(Fixtures.QUIET, RecruitState.RECRUITED)
	_roster.debug_set_state(Fixtures.FALSE_HUMAN, RecruitState.RECRUITED)
	_roster.debug_set_loyalty(DEFECTOR, 0)
	# Low loyalty alone, or one condition: no betrayal (the dawn only records the warning, W3).
	GameState.set_flag(Fixtures.FLAG_BETRAY_A)
	_changes = 0
	assert_array(Array(_roster.run_dawn())).is_empty()
	assert_int(_changes).is_equal(1)
	assert_str(String(_roster.get_state(DEFECTOR))).is_equal("recruited")
	assert_array(Array(_roster.run_dawn())).is_empty()  # Still only one condition.
	# Both: the defector betrays; the quiet defector and the HUMAN with conditions that hold never do.
	GameState.set_flag(Fixtures.FLAG_BETRAY_B)
	_changes = 0
	var lines := _roster.run_dawn()
	assert_array(Array(lines)).is_equal(["Name of recruit_test_defector has betrayed you."])
	assert_int(_changes).is_equal(1)
	assert_str(String(_roster.get_state(DEFECTOR))).is_equal("lost")
	assert_str(String(_roster.lost_reason(DEFECTOR))).is_equal("betrayed")
	assert_bool(GameState.has_flag(Fixtures.FLAG_BETRAYED)).is_true()
	assert_str(String(_roster.get_state(Fixtures.QUIET))).is_equal("recruited")
	assert_str(String(_roster.get_state(Fixtures.FALSE_HUMAN))).is_equal("recruited")
	assert_bool(_roster.assignable().has(_roster.find_recruit(DEFECTOR))).is_false()
	# Lost is final for the dawn: no second betrayal, no return rule in code.
	assert_array(Array(_roster.run_dawn())).is_empty()
	assert_str(String(_roster.get_state(DEFECTOR))).is_equal("lost")
	# A defector who hasn't joined never betrays.
	_roster.reset()
	_roster.debug_set_state(DEFECTOR, RecruitState.CANDIDATE)
	assert_array(Array(_roster.run_dawn())).is_empty()


func test_debug_setters_change_state_and_loyalty_but_never_make_an_unloadable_save() -> void:
	_roster.debug_set_state(HUMAN, RecruitState.RECRUITED)
	assert_str(String(_roster.get_state(HUMAN))).is_equal("recruited")
	_roster.debug_set_loyalty(HUMAN, 250)
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(100)
	_roster.debug_set_loyalty(HUMAN, -4)
	assert_int(_roster.get_loyalty(HUMAN)).is_equal(0)
	_roster.debug_set_state(Fixtures.ALLY, RecruitState.LOST)
	assert_str(String(_roster.lost_reason(Fixtures.ALLY))).is_equal("left")
	var before := _roster.to_save_data()
	_changes = 0
	# Turned without the flow (with or without consent), a defector turned, unknown ids or states: refused.
	_roster.debug_set_state(HUMAN, RecruitState.TRANSITIONING)
	_roster.debug_set_state(HUMAN, RecruitState.ACTIVE)
	_roster.debug_set_state(DEFECTOR, RecruitState.ACTIVE)
	_roster.debug_set_state(&"recruit_test_nobody", RecruitState.MET)
	_roster.debug_set_state(HUMAN, &"dead")
	_roster.debug_set_loyalty(DEFECTOR, 40)  # Not known yet.
	assert_dict(_roster.to_save_data()).is_equal(before)
	assert_int(_changes).is_equal(0)
	assert_str(_roster.validate_save_data(JSON.parse_string(JSON.stringify(before)) as Dictionary)).is_empty()
	# Back to unknown forgets them.
	_roster.debug_set_state(HUMAN, RecruitState.UNKNOWN)
	assert_bool(_roster.to_save_data().has(String(HUMAN))).is_false()


func test_reset_forgets_every_recruit_and_game_state_reset_resets_the_autoload() -> void:
	_roster.debug_set_state(HUMAN, RecruitState.RECRUITED)
	_changes = 0
	_roster.reset()
	assert_int(_changes).is_equal(1)
	assert_dict(_roster.to_save_data()).is_empty()
	_roster.reset()
	assert_int(_changes).is_equal(1)  # Nothing to forget: nothing sent.
	# GameState.reset() resets the Roster autoload (this test's fresh instance is not it).
	var saved := Roster.recruit_registry
	Roster.recruit_registry = Fixtures.recruits()
	Roster.debug_set_state(HUMAN, RecruitState.MET)
	assert_str(String(Roster.get_state(HUMAN))).is_equal("met")
	GameState.reset()
	assert_str(String(Roster.get_state(HUMAN))).is_equal("unknown")
	Roster.recruit_registry = saved


func test_the_assignable_recruits_are_recruited_or_active_in_registry_order() -> void:
	_roster.debug_set_state(DEFECTOR, RecruitState.RECRUITED)
	_roster.debug_set_state(Fixtures.ALLY, RecruitState.RECRUITED)
	_roster.debug_set_state(HUMAN, RecruitState.CANDIDATE)
	var ids: Array[StringName] = []
	for recruit: RecruitData in _roster.assignable():
		ids.append(recruit.id)
	assert_array(ids).is_equal([Fixtures.ALLY, DEFECTOR])
	assert_str(_roster.display_name(DEFECTOR)).is_equal("Name of recruit_test_defector")
	assert_str(_roster.display_name(Fixtures.ALLY)).is_equal("recruit_test_ally")  # No character: the id.


func test_the_hq_location_matches_the_night_cycle_s() -> void:
	assert_str(String(RosterScript.HQ_LOCATION)).is_equal(String(NightCycle.HQ_LOCATION))


func test_a_dawn_with_a_transition_and_a_betrayal_sends_changed_once() -> void:
	_roster.load_save_data({String(HUMAN): {"state": "transitioning", "loyalty": 50, "consent": true,
			"turning_failed": false, "nights_left": 1, "lost_reason": "", "warned": false},
			String(DEFECTOR): {"state": "recruited", "loyalty": 10, "consent": false, "turning_failed": false,
			"nights_left": 0, "lost_reason": "", "warned": true}})
	GameState.set_flag(Fixtures.FLAG_BETRAY_A)
	GameState.set_flag(Fixtures.FLAG_BETRAY_B)
	_changes = 0
	assert_int(_roster.run_dawn().size()).is_equal(2)
	assert_int(_changes).is_equal(1)
	assert_str(String(_roster.get_state(HUMAN))).is_equal("active")
	assert_str(String(_roster.get_state(DEFECTOR))).is_equal("lost")


## W3: a defector betrays only if already wavering at the previous dawn; the first wavering dawn is the warning.
func test_the_first_wavering_dawn_warns_and_only_the_next_one_can_betray() -> void:
	_roster.debug_set_state(DEFECTOR, RecruitState.RECRUITED)
	GameState.set_flag(Fixtures.FLAG_BETRAY_A)
	GameState.set_flag(Fixtures.FLAG_BETRAY_B)
	_roster.debug_set_loyalty(DEFECTOR, 50)
	assert_array(Array(_roster.run_dawn())).is_empty()  # Steady: no warning.
	assert_bool(bool(_roster.to_save_data()[String(DEFECTOR)]["warned"])).is_false()
	_roster.debug_set_loyalty(DEFECTOR, 10)
	# First wavering dawn: every condition holds, but this is the warning.
	assert_array(Array(_roster.run_dawn())).is_empty()
	assert_str(String(_roster.get_state(DEFECTOR))).is_equal("recruited")
	assert_bool(bool(_roster.to_save_data()[String(DEFECTOR)]["warned"])).is_true()
	# Second: betrayal.
	assert_array(Array(_roster.run_dawn())).is_equal(["Name of recruit_test_defector has betrayed you."])
	assert_str(String(_roster.get_state(DEFECTOR))).is_equal("lost")
	assert_bool(bool(_roster.to_save_data()[String(DEFECTOR)]["warned"])).is_false()


func test_recovering_to_steady_between_dawns_clears_the_warning() -> void:
	_roster.debug_set_state(DEFECTOR, RecruitState.RECRUITED)
	_roster.debug_set_loyalty(DEFECTOR, 10)
	_roster.run_dawn()  # Warned.
	assert_bool(bool(_roster.to_save_data()[String(DEFECTOR)]["warned"])).is_true()
	GameState.record_choice(Fixtures.BROKE_DEAL, &"dlg_test")  # honesty -20, ambition +30: 20.
	GameState.record_choice(Fixtures.BROKE_DEAL, &"dlg_test")  # 30, still wavering.
	assert_bool(bool(_roster.to_save_data()[String(DEFECTOR)]["warned"])).is_true()
	GameState.record_choice(Fixtures.BROKE_DEAL, &"dlg_test")  # 40: steady; the warning goes at once.
	assert_str(String(_roster.loyalty_band(DEFECTOR))).is_equal("steady")
	assert_bool(bool(_roster.to_save_data()[String(DEFECTOR)]["warned"])).is_false()
	_roster.debug_set_loyalty(DEFECTOR, 5)  # Wavering again, but not warned at the last dawn.
	GameState.set_flag(Fixtures.FLAG_BETRAY_A)
	GameState.set_flag(Fixtures.FLAG_BETRAY_B)
	assert_array(Array(_roster.run_dawn())).is_empty()
	assert_str(String(_roster.get_state(DEFECTOR))).is_equal("recruited")
	assert_array(Array(_roster.run_dawn())).is_equal(["Name of recruit_test_defector has betrayed you."])
