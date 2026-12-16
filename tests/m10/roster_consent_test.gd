extends GdUnitTestSuite
## Informed consent and turning (M10 plan E5, E6; the fixed points): the real Roster autoload with fixture
## recruits (roster_fixtures.gd), a stand-in Headquarters (its Blood reserve) and a stand-in NightCycle (dusk
## at the HQ unless a test says otherwise), driven through a RecruitmentFlow. Every refusal on the way is
## covered: no disclosure, conditions unmet, a forged, foreign, reused or out-of-order record, a defector, a
## human who can't be turned, no consent, already failed, short of Blood, not dusk, not at the HQ, and every
## call that doesn't come from the flow. Then the whole path: met → candidate → recruited → disclosed →
## consent → turned → transitioning for three dawns → active, and an authored failure (alive, never again).
## Finally no StoryEffectData type, with any value, records consent or recruits.

const Fixtures := preload("res://tests/m10/fixtures/roster_fixtures.gd")
const FakeHeadquarters := preload("res://tests/m9/fixtures/night_fake_headquarters.gd")
const FakeNight := preload("res://tests/m10/fixtures/roster_fake_night.gd")
const HUMAN := Fixtures.HUMAN

var _fixtures: Fixtures
var _hq: FakeHeadquarters
var _night: FakeNight
var _flow: RecruitmentFlow
var _changes: int = 0
var _saved: Array = []


func before_test() -> void:
	_saved = [Roster.recruit_registry, Roster.loyalty_rules, Roster.character_registry, Roster.headquarters,
			Roster.night_cycle]
	_fixtures = Fixtures.new()
	_fixtures.install()
	_hq = auto_free(FakeHeadquarters.new()) as FakeHeadquarters
	_hq.fake_blood_reserve = 100
	_night = auto_free(FakeNight.new()) as FakeNight
	Roster.recruit_registry = Fixtures.recruits()
	Roster.loyalty_rules = Fixtures.rules()
	Roster.character_registry = Fixtures.characters()
	Roster.headquarters = _hq
	Roster.night_cycle = _night
	Roster.reset()
	_flow = RecruitmentFlow.new()
	_changes = 0
	Roster.changed.connect(_on_changed)


func after_test() -> void:
	Roster.changed.disconnect(_on_changed)
	_fixtures.restore()
	Roster.recruit_registry = _saved[0]
	Roster.loyalty_rules = _saved[1]
	Roster.character_registry = _saved[2]
	Roster.headquarters = _saved[3]
	Roster.night_cycle = _saved[4]
	Roster.reset()


func _on_changed() -> void:
	_changes += 1


## HUMAN met, made a candidate and recruited through the flow.
func _recruited(id: StringName = HUMAN) -> void:
	assert_int(Roster.set_state_from_story(id, RecruitState.MET)).is_equal(OK)
	assert_int(Roster.set_state_from_story(id, RecruitState.CANDIDATE)).is_equal(OK)
	GameState.set_flag(Fixtures.FLAG_RECRUIT_OK)
	assert_int(_flow.recruit(id)).is_equal(OK)
	assert_str(String(Roster.get_state(id))).is_equal("recruited")


## HUMAN recruited and consenting, through the flow.
func _consenting() -> void:
	_recruited()
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	assert_int(_flow.disclosure(HUMAN).size()).is_equal(3)
	assert_int(_flow.ask_consent(HUMAN)).is_equal(OK)
	assert_bool(Roster.has_consent(HUMAN)).is_true()


## A record as the flow would issue it, put in the flow's issued list by hand (only tests do this).
func _issued_record(id: StringName) -> RecruitmentFlow.ConsentRecord:
	var record := RecruitmentFlow.ConsentRecord.new()
	record.recruit_id = id
	record.flow = _flow
	record.disclosed_at = 1
	record.made_at = 2
	_flow._issued.append(record)
	return record


func test_the_whole_path_recruits_consents_turns_and_comes_through_the_transition() -> void:
	assert_str(String(Roster.get_state(HUMAN))).is_equal("unknown")
	_consenting()
	assert_str(_flow.turning_problem(HUMAN)).is_empty()
	_changes = 0

	assert_int(_flow.turn(HUMAN)).is_equal(OK)

	assert_int(_changes).is_equal(1)
	assert_str(String(Roster.get_state(HUMAN))).is_equal("transitioning")
	assert_int(Roster.nights_left(HUMAN)).is_equal(3)
	assert_int(_hq.fake_blood_reserve).is_equal(70)
	assert_array(_hq.fake_calls).is_equal([[&"change_blood_reserve", -30]])
	assert_bool(Roster.assignable().has(Roster.find_recruit(HUMAN))).is_false()
	assert_array(Array(Roster.run_dawn())).is_equal(["Name of recruit_test_human is still in the transition."])
	assert_int(Roster.nights_left(HUMAN)).is_equal(2)
	Roster.run_dawn()
	assert_str(String(Roster.get_state(HUMAN))).is_equal("transitioning")
	assert_array(Array(Roster.run_dawn())).is_equal(
			["Name of recruit_test_human has come through the transition, and stands with you."])
	assert_str(String(Roster.get_state(HUMAN))).is_equal("active")
	assert_int(Roster.nights_left(HUMAN)).is_equal(0)
	assert_bool(Roster.assignable().has(Roster.find_recruit(HUMAN))).is_true()
	assert_array(Array(Roster.run_dawn())).is_empty()
	# Turned once; never again.
	assert_int(_flow.turn(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_int(_hq.fake_blood_reserve).is_equal(70)


func test_the_disclosure_tells_what_turning_means_the_failure_and_their_risk() -> void:
	_recruited()
	var lines := _flow.disclosure(HUMAN)
	assert_array(Array(lines)).is_equal([RecruitmentFlow.DISCLOSURE_TERMS, RecruitmentFlow.DISCLOSURE_FAILURE,
			Fixtures.RISK_TEXT])
	assert_str(lines[0]).contains("the hunger, the sunlight, the risk, the war they are joining")
	assert_str(lines[1]).contains("they live and stay human").contains("never be turned again")
	assert_bool(_flow.was_disclosed(HUMAN)).is_true()


## When a turning_fails_if already holds, the disclosure says the turning will fail, not that it is uncertain;
## the order (disclosure, ask, turn) is unchanged and the authored result is what it said.
func test_the_disclosure_tells_a_known_failure_as_known() -> void:
	_recruited()
	GameState.set_flag(Fixtures.FLAG_TURN_FAILS)
	var lines := _flow.disclosure(HUMAN)
	assert_array(Array(lines)).is_equal([RecruitmentFlow.DISCLOSURE_TERMS,
			RecruitmentFlow.DISCLOSURE_KNOWN_FAILURE, Fixtures.RISK_TEXT])
	assert_str(" ".join(lines)).not_contains("not certain")
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	assert_int(_flow.ask_consent(HUMAN)).is_equal(OK)
	assert_int(_flow.turn(HUMAN)).is_equal(ERR_CANT_CREATE)


func test_asking_without_the_disclosure_records_nothing() -> void:
	_recruited()
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	_changes = 0
	assert_int(_flow.ask_consent(HUMAN)).is_equal(ERR_UNAUTHORIZED)
	assert_str(_flow.last_problem).contains("told what turning means")
	assert_bool(Roster.has_consent(HUMAN)).is_false()
	# A disclosure by another flow doesn't count for this one.
	var other := RecruitmentFlow.new()
	other.disclosure(HUMAN)
	assert_int(_flow.ask_consent(HUMAN)).is_equal(ERR_UNAUTHORIZED)
	assert_bool(Roster.has_consent(HUMAN)).is_false()
	assert_int(_changes).is_equal(0)


func test_a_candidate_whose_conditions_do_not_hold_declines_and_must_be_told_again() -> void:
	_recruited()
	_flow.disclosure(HUMAN)
	_changes = 0
	assert_int(_flow.ask_consent(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_str(_flow.last_problem).is_equal("They decline.")
	assert_bool(Roster.has_consent(HUMAN)).is_false()
	assert_int(_changes).is_equal(0)
	# The conditions now hold, but the disclosure was used by the ask.
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	assert_int(_flow.ask_consent(HUMAN)).is_equal(ERR_UNAUTHORIZED)
	_flow.disclosure(HUMAN)
	assert_int(_flow.ask_consent(HUMAN)).is_equal(OK)
	assert_bool(Roster.has_consent(HUMAN)).is_true()
	assert_int(_changes).is_equal(1)
	# Consent must be current: they can always be told and asked again.
	assert_int(_flow.disclosure(HUMAN).size()).is_equal(3)


func test_asked_again_and_agreeing_replaces_the_consent_and_the_turning_goes_ahead() -> void:
	_consenting()
	# "Not now": a new screen (a new flow) can't turn on the old consent.
	var later := RecruitmentFlow.new()
	assert_bool(Roster.has_consent(HUMAN)).is_true()
	assert_str(later.turning_problem(HUMAN)).is_equal("They must be told what turning means and asked again, now.")
	assert_int(later.turn(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_array(_hq.fake_calls).is_empty()
	# Told and asked again, they agree: the turning goes ahead.
	assert_int(later.disclosure(HUMAN).size()).is_equal(3)
	assert_int(later.ask_consent(HUMAN)).is_equal(OK)
	assert_bool(later.has_current_consent(HUMAN)).is_true()
	assert_bool(Roster.has_consent(HUMAN)).is_true()
	assert_str(later.turning_problem(HUMAN)).is_empty()
	assert_int(later.turn(HUMAN)).is_equal(OK)
	assert_str(String(Roster.get_state(HUMAN))).is_equal("transitioning")
	assert_bool(later.has_current_consent(HUMAN)).is_false()  # Used by the turning.


func test_asked_again_and_declining_withdraws_the_consent_and_the_turning_is_refused() -> void:
	_consenting()
	GameState.clear_flag(Fixtures.FLAG_CONSENT_OK)  # Their reasons have changed.
	assert_int(_flow.disclosure(HUMAN).size()).is_equal(3)
	_changes = 0
	assert_int(_flow.ask_consent(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_str(_flow.last_problem).is_equal("They decline.")
	assert_bool(Roster.has_consent(HUMAN)).is_false()
	assert_bool(_flow.has_current_consent(HUMAN)).is_false()
	assert_int(_changes).is_equal(1)
	assert_int(_flow.turn(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_str(_flow.last_problem).is_equal("They have not given their informed consent.")
	assert_str(String(Roster.get_state(HUMAN))).is_equal("recruited")
	assert_array(_hq.fake_calls).is_empty()
	# Declining with no consent recorded changes nothing.
	_flow.disclosure(HUMAN)
	_changes = 0
	assert_int(_flow.ask_consent(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_int(_changes).is_equal(0)


func test_only_the_flow_that_asked_can_withdraw_or_turn() -> void:
	_consenting()
	assert_int(Roster.withdraw_consent(HUMAN, null)).is_equal(ERR_UNAUTHORIZED)
	assert_int(Roster.withdraw_consent(HUMAN, _flow)).is_equal(ERR_UNAUTHORIZED)  # Not passing that call.
	assert_bool(Roster.has_consent(HUMAN)).is_true()
	# A flow passing the turn call that never asked them is refused by the Roster itself.
	var other := RecruitmentFlow.new()
	other._acting_id = HUMAN
	other._acting_action = RecruitmentFlow.ACTION_TURN
	assert_int(Roster.turn(HUMAN, other)).is_equal(ERR_UNAUTHORIZED)
	assert_str(String(Roster.get_state(HUMAN))).is_equal("recruited")
	assert_array(_hq.fake_calls).is_empty()


func test_only_a_recruited_human_who_can_be_turned_can_be_told_and_asked() -> void:
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	# Not met; then a candidate who hasn't joined.
	assert_int(_flow.disclosure(HUMAN).size()).is_equal(0)
	Roster.set_state_from_story(HUMAN, RecruitState.CANDIDATE)
	assert_int(_flow.disclosure(HUMAN).size()).is_equal(0)
	assert_str(_flow.last_problem).contains("joined you")
	assert_bool(_flow.was_disclosed(HUMAN)).is_false()
	# A defector, a human ally who can't be turned, an unknown id.
	Roster.debug_set_state(Fixtures.DEFECTOR, RecruitState.RECRUITED)
	assert_int(_flow.disclosure(Fixtures.DEFECTOR).size()).is_equal(0)
	assert_str(_flow.last_problem).is_equal("They are already a vampire.")
	assert_int(_flow.ask_consent(Fixtures.DEFECTOR)).is_equal(ERR_UNAUTHORIZED)
	Roster.debug_set_state(Fixtures.ALLY, RecruitState.RECRUITED)
	assert_int(_flow.disclosure(Fixtures.ALLY).size()).is_equal(0)
	assert_str(_flow.last_problem).starts_with("Turning is not something")
	assert_int(_flow.disclosure(&"recruit_test_nobody").size()).is_equal(0)
	assert_bool(Roster.has_consent(Fixtures.DEFECTOR) or Roster.has_consent(Fixtures.ALLY)).is_false()


func test_the_roster_refuses_a_forged_foreign_reused_or_out_of_order_record() -> void:
	_recruited()
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	_changes = 0
	# Not a record at all, or a made-up one the flow never issued.
	assert_int(Roster.record_consent(HUMAN, null)).is_equal(ERR_UNAUTHORIZED)
	assert_int(Roster.record_consent(HUMAN, RefCounted.new())).is_equal(ERR_UNAUTHORIZED)
	assert_int(Roster.record_consent(HUMAN, _flow)).is_equal(ERR_UNAUTHORIZED)
	var forged := RecruitmentFlow.ConsentRecord.new()
	forged.recruit_id = HUMAN
	forged.flow = _flow
	forged.disclosed_at = 1
	forged.made_at = 2
	assert_int(Roster.record_consent(HUMAN, forged)).is_equal(ERR_UNAUTHORIZED)
	forged.flow = null
	assert_int(Roster.record_consent(HUMAN, forged)).is_equal(ERR_UNAUTHORIZED)
	# Issued, but for someone else; or made before the disclosure.
	assert_int(Roster.record_consent(HUMAN, _issued_record(Fixtures.ALLY))).is_equal(ERR_UNAUTHORIZED)
	var early := _issued_record(HUMAN)
	early.made_at = early.disclosed_at
	assert_int(Roster.record_consent(HUMAN, early)).is_equal(ERR_UNAUTHORIZED)
	assert_bool(Roster.has_consent(HUMAN)).is_false()
	assert_int(_changes).is_equal(0)
	# A genuine record works once; used again (even after a reset) it is refused.
	var record := _issued_record(HUMAN)
	assert_int(Roster.record_consent(HUMAN, record)).is_equal(OK)
	assert_bool(record.used).is_true()
	assert_int(_changes).is_equal(1)
	GameState.reset()
	_recruited()
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	assert_int(Roster.record_consent(HUMAN, record)).is_equal(ERR_UNAUTHORIZED)
	assert_bool(Roster.has_consent(HUMAN)).is_false()


func test_the_roster_refuses_consent_for_a_defector_or_ally_even_with_an_issued_record() -> void:
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	Roster.debug_set_state(Fixtures.DEFECTOR, RecruitState.RECRUITED)
	Roster.debug_set_state(Fixtures.ALLY, RecruitState.RECRUITED)
	assert_int(Roster.record_consent(Fixtures.DEFECTOR, _issued_record(Fixtures.DEFECTOR))).is_equal(ERR_UNAVAILABLE)
	assert_int(Roster.record_consent(Fixtures.ALLY, _issued_record(Fixtures.ALLY))).is_equal(ERR_UNAVAILABLE)
	# Nor for a candidate who hasn't joined, nor when their conditions don't hold.
	Roster.set_state_from_story(HUMAN, RecruitState.CANDIDATE)
	assert_int(Roster.record_consent(HUMAN, _issued_record(HUMAN))).is_equal(ERR_UNAVAILABLE)
	GameState.clear_flag(Fixtures.FLAG_CONSENT_OK)
	GameState.set_flag(Fixtures.FLAG_RECRUIT_OK)
	assert_int(_flow.recruit(HUMAN)).is_equal(OK)
	assert_int(Roster.record_consent(HUMAN, _issued_record(HUMAN))).is_equal(ERR_UNAVAILABLE)
	assert_bool(Roster.has_consent(Fixtures.DEFECTOR) or Roster.has_consent(Fixtures.ALLY)
			or Roster.has_consent(HUMAN)).is_false()


func test_recruit_and_turn_refuse_any_caller_but_the_flow_passing_that_call() -> void:
	Roster.set_state_from_story(HUMAN, RecruitState.CANDIDATE)
	GameState.set_flag(Fixtures.FLAG_RECRUIT_OK)
	# No flow, something else, or a real flow that isn't passing this call.
	assert_int(Roster.recruit(HUMAN, null)).is_equal(ERR_UNAUTHORIZED)
	assert_int(Roster.recruit(HUMAN, RefCounted.new())).is_equal(ERR_UNAUTHORIZED)
	assert_int(Roster.recruit(HUMAN, _flow)).is_equal(ERR_UNAUTHORIZED)
	assert_str(String(Roster.get_state(HUMAN))).is_equal("candidate")
	assert_int(_flow.recruit(HUMAN)).is_equal(OK)
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	_flow.disclosure(HUMAN)
	assert_int(_flow.ask_consent(HUMAN)).is_equal(OK)
	assert_int(Roster.turn(HUMAN, null)).is_equal(ERR_UNAUTHORIZED)
	assert_int(Roster.turn(HUMAN, _flow)).is_equal(ERR_UNAUTHORIZED)
	# Passing a recruit call doesn't authorise a turning.
	_flow._acting_id = HUMAN
	_flow._acting_action = RecruitmentFlow.ACTION_RECRUIT
	assert_int(Roster.turn(HUMAN, _flow)).is_equal(ERR_UNAUTHORIZED)
	_flow._acting_id = &""
	assert_str(String(Roster.get_state(HUMAN))).is_equal("recruited")
	assert_array(_hq.fake_calls).is_empty()


func test_recruiting_needs_a_candidate_whose_conditions_hold() -> void:
	assert_int(_flow.recruit(HUMAN)).is_equal(ERR_UNAVAILABLE)  # Unknown.
	Roster.set_state_from_story(HUMAN, RecruitState.MET)
	assert_int(_flow.recruit(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_str(_flow.last_problem).is_equal("Only a candidate can be recruited.")
	Roster.set_state_from_story(HUMAN, RecruitState.CANDIDATE)
	assert_int(_flow.recruit(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_str(_flow.last_problem).is_equal("They are not ready to join you.")
	assert_int(_flow.recruit(&"recruit_test_nobody")).is_equal(ERR_UNAVAILABLE)
	assert_str(String(Roster.get_state(HUMAN))).is_equal("candidate")
	GameState.set_flag(Fixtures.FLAG_RECRUIT_OK)
	_changes = 0
	assert_int(_flow.recruit(HUMAN)).is_equal(OK)
	assert_int(_changes).is_equal(1)
	assert_str(_flow.last_problem).is_empty()


func test_turning_is_refused_without_consent_and_away_from_dusk_at_the_hq_and_short_of_blood() -> void:
	_recruited()
	assert_int(_flow.turn(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_str(_flow.last_problem).is_equal("They have not given their informed consent.")
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	_flow.disclosure(HUMAN)
	_flow.ask_consent(HUMAN)
	# [what, set up, the reason]
	var table: Array[Array] = [
		["at night", func() -> void: _night.fake_phase = NightPhase.NIGHT, "A turning can only be done at dusk."],
		["at dawn", func() -> void: _night.fake_phase = NightPhase.DAWN, "A turning can only be done at dusk."],
		["away from the HQ", func() -> void: _night.fake_location = &"loc_demo_yard",
				"A turning can only be done at the HQ."],
		["short of Blood", func() -> void: _hq.fake_blood_reserve = 29, "The HQ's Blood reserve is too low for a turning."],
		["no reserve", func() -> void: _hq.fake_blood_reserve = 0, "The HQ's Blood reserve is too low for a turning."],
	]
	for row: Array in table:
		_night.fake_phase = NightPhase.DUSK
		_night.fake_location = &"loc_demo_hq"
		_hq.fake_blood_reserve = 100
		(row[1] as Callable).call()
		_changes = 0
		assert_int(_flow.turn(HUMAN)).append_failure_message(row[0]).is_equal(ERR_UNAVAILABLE)
		assert_str(_flow.last_problem).append_failure_message(row[0]).is_equal(row[2])
		assert_str(String(Roster.get_state(HUMAN))).append_failure_message(row[0]).is_equal("recruited")
		assert_int(_changes).append_failure_message(row[0]).is_equal(0)
	assert_array(_hq.fake_calls).is_empty()
	# Exactly the cost is enough.
	_night.fake_phase = NightPhase.DUSK
	_night.fake_location = &"loc_demo_hq"
	_hq.fake_blood_reserve = 30
	assert_int(_flow.turn(HUMAN)).is_equal(OK)
	assert_int(_hq.fake_blood_reserve).is_equal(0)


func test_an_authored_failure_leaves_them_human_alive_and_never_turnable_again() -> void:
	_consenting()
	GameState.set_flag(Fixtures.FLAG_TURN_FAILS)
	_changes = 0

	assert_int(_flow.turn(HUMAN)).is_equal(ERR_CANT_CREATE)

	assert_str(_flow.last_problem).contains("live, and stay human")
	assert_int(_changes).is_equal(1)
	assert_str(String(Roster.get_state(HUMAN))).is_equal("recruited")
	assert_bool(Roster.turning_failed(HUMAN)).is_true()
	assert_int(_hq.fake_blood_reserve).is_equal(70)  # The cost is paid either way.
	assert_bool(Roster.assignable().has(Roster.find_recruit(HUMAN))).is_true()
	# Never again, whatever changes: the failure condition gone, Blood refilled, consent asked again.
	GameState.clear_flag(Fixtures.FLAG_TURN_FAILS)
	assert_int(_flow.turn(HUMAN)).is_equal(ERR_UNAVAILABLE)
	assert_str(_flow.last_problem).is_equal("Their turning failed. They can never be turned again.")
	assert_int(_flow.disclosure(HUMAN).size()).is_equal(0)
	assert_int(Roster.record_consent(HUMAN, _issued_record(HUMAN))).is_equal(ERR_UNAVAILABLE)
	assert_int(_hq.fake_blood_reserve).is_equal(70)
	# Dawns change nothing: no transition, and nothing sets them dead or lost.
	for dawn: int in 4:
		Roster.run_dawn()
	assert_str(String(Roster.get_state(HUMAN))).is_equal("recruited")


func test_no_story_effect_records_consent_or_recruits_whatever_its_value() -> void:
	# The closed list has no consent effect (Q-10, Q-53), and the only recruit effect is the state one.
	for key: String in StoryEffectData.Type.keys():
		assert_str(key).append_failure_message(key).not_contains("CONSENT")
		assert_bool(key.contains("RECRUIT") and key != "SET_RECRUIT_STATE").append_failure_message(key).is_false()
	_recruited()
	GameState.set_flag(Fixtures.FLAG_CONSENT_OK)
	var values: Array[StringName] = [&"consent", &"recruited", &"transitioning", &"active", &"lost", &"true", &""]
	values.append_array(RecruitState.ALL)
	for type: int in StoryEffectData.Type.values():
		for value: StringName in values:
			var effect := StoryEffectData.new()
			effect.type = type as StoryEffectData.Type
			effect.subject = HUMAN
			effect.value = value
			var effects: Array[StoryEffectData] = [effect]
			GameState.apply_effects(effects, &"test_effects")
			assert_bool(Roster.has_consent(HUMAN)).append_failure_message("%d %s" % [type, value]).is_false()
	# Nor does any effect move a recruit on to recruited or later (the story may set met, candidate, refused).
	assert_str(String(Roster.get_state(Fixtures.ALLY))).is_equal("unknown")
	for value: StringName in [RecruitState.RECRUITED, RecruitState.TRANSITIONING, RecruitState.ACTIVE, RecruitState.LOST]:
		var effect := StoryEffectData.new()
		effect.type = StoryEffectData.Type.SET_RECRUIT_STATE
		effect.subject = Fixtures.ALLY
		effect.value = value
		var effects: Array[StoryEffectData] = [effect]
		GameState.apply_effects(effects, &"test_effects")
		assert_bool(RecruitState.ASSIGNABLE.has(Roster.get_state(Fixtures.ALLY)) \
				or Roster.get_state(Fixtures.ALLY) == RecruitState.LOST).append_failure_message(String(value)).is_false()


## W1: agreed, then "Not now": the debug menu's next state can't turn them; only the flow's turn does, and only
## then may the debug menu move them on to active.
func test_a_stale_consent_never_lets_the_debug_menu_turn_anyone() -> void:
	_consenting()
	_changes = 0
	for state: StringName in [RecruitState.TRANSITIONING, RecruitState.ACTIVE]:
		await assert_error(func() -> void: Roster.debug_set_state(HUMAN, state)).is_push_error(
				"Roster.debug_set_state(%s, %s): only a turning through the recruitment flow makes a recruit " % [HUMAN, state]
				+ "transitioning, and only a transitioning one becomes active; nothing changed.")
	assert_str(String(Roster.get_state(HUMAN))).is_equal("recruited")
	assert_int(_changes).is_equal(0)
	assert_array(_hq.fake_calls).is_empty()
	assert_int(_flow.turn(HUMAN)).is_equal(OK)
	Roster.debug_set_state(HUMAN, RecruitState.ACTIVE)
	assert_str(String(Roster.get_state(HUMAN))).is_equal("active")
	Roster.debug_set_state(HUMAN, RecruitState.TRANSITIONING)  # Not back from active either.
	assert_str(String(Roster.get_state(HUMAN))).is_equal("active")
