extends GdUnitTestSuite
## The recruitment flow screen (M10 plan E5, E6; GDD §10.5; the informed-consent fixed point): turning opens
## on the flow's full disclosure; "Ask them" is the only way on; a declined answer offers only "Close"; only
## after they agree do the cost, the risk and "Turn" appear; the result says turned (recovering) or that it did
## not take (they live, stay human, never again). Recruiting is a short confirm. Every choice opens on the safe
## one. A fake flow logs every call; one test uses the real RecruitmentFlow over a fake Roster.

const FLOW_SCENE := "res://ui/hq/recruitment_flow_screen.tscn"
const Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const M9Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const ID := &"recruit_t_mara"
const RISK := "Her heart is weak."
const CONSENT_FLAG := &"flag_demo_read_letter"
const RosterScript := preload("res://systems/roster/roster_manager.gd")

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _roster: Fakes.FakeRoster
var _hq: M9Fakes.FakeHeadquarters
var _flow: Fakes.FakeFlow
var _screen: RecruitmentFlowScreen


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_roster = Fakes.FakeRoster.new()
	_roster.put(Fakes.recruit(ID, RecruitData.Kind.HUMAN, &"fighter", true, RISK), "Mara", RecruitState.RECRUITED)
	_roster.put(Fakes.recruit(&"recruit_t_ivo"), "Ivo", RecruitState.CANDIDATE)
	_hq = M9Fakes.FakeHeadquarters.new()
	_hq.blood_reserve = 40
	_flow = Fakes.FakeFlow.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_layer.add_child(_roster)
	_layer.add_child(_hq)
	_screen = (load(FLOW_SCENE) as PackedScene).instantiate() as RecruitmentFlowScreen
	_screen.roster = _roster
	_screen.headquarters = _hq
	_screen.flow_factory = func() -> Object: return _flow
	_layer.add_child(_screen)


func after_test() -> void:
	_layer.free()
	GameState.clear_flag(CONSENT_FLAG)


func _calls() -> Array:
	return Array(_flow.calls)


# --- Turning: disclosure, ask, answer, cost, turn ----------------------------------------------------------

func test_turning_opens_on_the_full_disclosure_and_nothing_reaches_turn_from_there() -> void:
	_screen.open_for_turn(ID)
	assert_bool(_screen.is_open()).is_true()
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.DISCLOSURE)
	assert_str(_screen.get_text()).is_equal("You tell them what turning means.\n\nIt may not take.")
	assert_array(_screen.get_choices()).is_equal([RecruitmentFlowScreen.ASK, RecruitmentFlowScreen.NOT_NOW])
	assert_str(_screen.get_selected_choice()).is_equal(RecruitmentFlowScreen.NOT_NOW)
	_screen.turn_now()
	_screen.select_choice(RecruitmentFlowScreen.TURN)  # not offered: ignored
	assert_str(_screen.get_selected_choice()).is_equal(RecruitmentFlowScreen.NOT_NOW)
	assert_array(_calls()).is_equal(["disclosure %s" % ID])
	_screen.choose()  # "Not now"
	assert_bool(_screen.is_open()).is_false()
	assert_array(_calls()).is_equal(["disclosure %s" % ID])


func test_a_declined_answer_offers_only_close_and_turn_is_never_called() -> void:
	_flow.agrees = false
	_screen.open_for_turn(ID)
	_screen.select_choice(RecruitmentFlowScreen.ASK)
	_screen.choose()
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.DECLINED)
	assert_str(_screen.get_text()).starts_with("Mara says no.")
	assert_array(_screen.get_choices()).is_equal([RecruitmentFlowScreen.CLOSE])
	_screen.turn_now()
	_screen.ask()  # the disclosure is used up: no second ask from here
	assert_array(_calls()).is_equal(["disclosure %s" % ID, "ask %s" % ID])
	assert_bool(_screen.get_text().contains("Turning costs")).is_false()


func test_only_after_they_agree_do_the_cost_the_risk_and_turn_appear() -> void:
	_screen.open_for_turn(ID)
	assert_bool(_screen.get_text().contains("Turning costs")).is_false()
	_screen.ask()
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.CONSENTED)
	var text := _screen.get_text()
	assert_str(text).starts_with("Mara agrees.")
	assert_str(text).contains("Turning costs %d of the Blood reserve. You have 40." % RosterScript.TURNING_COST)
	assert_str(text).contains("The risk: " + RISK)
	assert_array(_screen.get_choices()).is_equal([RecruitmentFlowScreen.TURN, RecruitmentFlowScreen.NOT_NOW])
	assert_str(_screen.get_selected_choice()).is_equal(RecruitmentFlowScreen.NOT_NOW)
	_screen.select_choice(RecruitmentFlowScreen.TURN)
	_screen.choose()
	assert_array(_calls()).is_equal(["disclosure %s" % ID, "ask %s" % ID, "turn %s" % ID])
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.RESULT)
	assert_str(_screen.get_text()).is_equal("Mara is turned. They are recovering, and will need a few nights.")
	assert_array(_screen.get_choices()).is_equal([RecruitmentFlowScreen.CLOSE])


func test_a_failed_turning_says_they_live_and_stay_human_for_good() -> void:
	_flow.turn_result = ERR_CANT_CREATE
	_screen.open_for_turn(ID)
	_screen.ask()
	_screen.turn_now()
	assert_str(_screen.get_text()).is_equal(
			"The turning did not take. Mara lives and stays human. It can never be tried again.")


func test_with_keys_the_opening_press_and_a_fast_double_press_never_turn() -> void:
	await _keys.next_frame()
	_screen.open_for_turn(ID)
	_keys.press(&"interact")  # same frame as the open: ignored
	await _keys.press_later(&"move_left")
	assert_str(_screen.get_hint()).is_equal("[E] Ask them  [Esc] Back")
	await _keys.press_later(&"interact")  # ask: they agree
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.CONSENTED)
	await _keys.press_later(&"interact")  # opens on "Not now": closes, no turn
	assert_bool(_screen.is_open()).is_false()
	assert_array(_calls()).is_equal(["disclosure %s" % ID, "ask %s" % ID])


func test_when_the_flow_discloses_nothing_nothing_can_be_asked() -> void:
	_flow.lines = PackedStringArray()
	_flow.last_problem = "Their turning failed. They can never be turned again."
	_screen.open_for_turn(ID)
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.RESULT)
	assert_str(_screen.get_text()).is_equal("Their turning failed. They can never be turned again.")
	assert_array(_screen.get_choices()).is_equal([RecruitmentFlowScreen.CLOSE])
	_screen.ask()
	_screen.turn_now()
	assert_array(_calls()).is_equal(["disclosure %s" % ID])


## Lead, M10: consent must be current. Real flow over the fake Roster; the consent condition is a story flag,
## so the second answer can differ from the first.
func test_agree_then_not_now_reopening_needs_disclosure_and_asking_again_and_a_decline_refuses_turn() -> void:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = CONSENT_FLAG
	_roster.find_recruit(ID).consent_conditions = [condition]
	_screen.flow_factory = func() -> Object: return RecruitmentFlow.new(_roster)
	GameState.set_flag(CONSENT_FLAG)
	_screen.open_for_turn(ID)
	_screen.ask()
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.CONSENTED)
	assert_bool(_roster.has_consent(ID)).is_true()
	_screen.choose()  # opens on "Not now"
	assert_bool(_screen.is_open()).is_false()
	# Reopened: the recorded consent counts for nothing; it starts at the disclosure again.
	_screen.open_for_turn(ID)
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.DISCLOSURE)
	assert_str(_screen.get_text()).contains(RecruitmentFlow.DISCLOSURE_TERMS)
	assert_array(_screen.get_choices()).is_equal([RecruitmentFlowScreen.ASK, RecruitmentFlowScreen.NOT_NOW])
	_screen.turn_now()
	assert_array(Array(_roster.calls)).is_equal(["record_consent %s" % ID])
	# Asked again, they decline: the earlier consent is withdrawn and Turn is refused.
	GameState.clear_flag(CONSENT_FLAG)
	_screen.ask()
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.DECLINED)
	assert_array(_screen.get_choices()).is_equal([RecruitmentFlowScreen.CLOSE])
	_screen.turn_now()
	assert_array(Array(_roster.calls)).is_equal(["record_consent %s" % ID, "withdraw_consent %s" % ID])
	assert_bool(_roster.has_consent(ID)).is_false()


func test_with_the_real_flow_consent_is_recorded_only_by_asking_and_turn_follows_it() -> void:
	_screen.flow_factory = func() -> Object: return RecruitmentFlow.new(_roster)
	_screen.open_for_turn(ID)
	assert_str(_screen.get_text()).contains(RecruitmentFlow.DISCLOSURE_TERMS)
	assert_str(_screen.get_text()).contains(RISK)
	_screen.turn_now()
	assert_array(Array(_roster.calls)).is_empty()
	_screen.ask()
	assert_array(Array(_roster.calls)).is_equal(["record_consent %s" % ID])
	_screen.turn_now()
	assert_array(Array(_roster.calls)).is_equal(["record_consent %s" % ID, "turn %s" % ID])
	assert_str(_screen.get_text()).contains("is turned")


# --- Recruiting --------------------------------------------------------------------------------------------

func test_recruiting_is_a_short_confirm_through_the_flow() -> void:
	_screen.open_for_recruit(&"recruit_t_ivo")
	assert_int(_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.RECRUIT_CONFIRM)
	assert_str(_screen.get_text()).is_equal("Ask Ivo to join you?")
	assert_array(_screen.get_choices()).is_equal([RecruitmentFlowScreen.RECRUIT, RecruitmentFlowScreen.NOT_NOW])
	assert_str(_screen.get_selected_choice()).is_equal(RecruitmentFlowScreen.NOT_NOW)
	_screen.ask()
	_screen.turn_now()
	assert_array(_calls()).is_empty()
	_screen.recruit_now()
	assert_array(_calls()).is_equal(["recruit recruit_t_ivo"])
	assert_str(_screen.get_text()).is_equal("Ivo joins you.")


func test_a_refused_recruit_says_why() -> void:
	_flow.recruit_result = ERR_UNAVAILABLE
	_screen.open_for_recruit(&"recruit_t_ivo")
	_screen.recruit_now()
	assert_str(_screen.get_text()).is_equal("They are not ready to join you.")


# --- Menu behaviour ---------------------------------------------------------------------------------------

func test_it_is_a_menu_and_the_box_never_changes_size() -> void:
	var opened: Array[StringName] = []
	var on_opened := func(id: StringName) -> void: opened.append(id)
	EventBus.menu_opened.connect(on_opened)
	var box := _screen.get_node(^"Box") as Panel
	_screen.open_for_turn(ID)
	assert_vector(box.size).is_equal(Vector2(400, 300))
	_flow.lines = PackedStringArray(["A long line of disclosure. ".repeat(60)])
	_screen.close()
	_screen.open_for_turn(ID)
	assert_vector(box.size).is_equal(Vector2(400, 300))
	EventBus.menu_opened.disconnect(on_opened)
	assert_array(opened).is_equal([RecruitmentFlowScreen.MENU_ID, RecruitmentFlowScreen.MENU_ID])

