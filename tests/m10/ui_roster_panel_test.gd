extends GdUnitTestSuite
## The roster panel (M10 plan E2, E3, E5, E6; GDD §10.2–§10.4; Q-17): opened by EventBus.roster_requested;
## each known recruit's name, kind and role, state and loyalty band in words, never a number; "Recruit" for a
## candidate and "Turn" for a recruited human who can be turned, offered only when possible and otherwise the
## Roster's reason in words; the action opens the flow screen while the panel waits, dimmed. Fake Roster,
## NightCycle and Headquarters; the real flow screen with a fake flow.

const PANEL_SCENE := "res://ui/hq/roster_panel.tscn"
const FLOW_SCENE := "res://ui/hq/recruitment_flow_screen.tscn"
const Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const M9Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const BOX_SIZE := Vector2(592, 322)  # M14 §4G (F3): the dossier layout
const MARA := &"recruit_t_mara"
const IVO := &"recruit_t_ivo"

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _roster: Fakes.FakeRoster
var _cycle: Fakes.FakeCycle
var _hq: M9Fakes.FakeHeadquarters
var _flow: Fakes.FakeFlow
var _flow_screen: RecruitmentFlowScreen
var _panel: RosterPanel


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_roster = Fakes.FakeRoster.new()
	_roster.put(Fakes.recruit(&"recruit_t_unknown"), "Nobody", RecruitState.UNKNOWN)
	_roster.put(Fakes.recruit(MARA, RecruitData.Kind.HUMAN, &"fighter"), "Mara", RecruitState.RECRUITED, 47)
	_roster.put(Fakes.recruit(IVO, RecruitData.Kind.HUMAN, &"scholar"), "Ivo", RecruitState.CANDIDATE, 83)
	_roster.put(Fakes.recruit(&"recruit_t_sel", RecruitData.Kind.HUMAN, &"medic"), "Sel", RecruitState.TRANSITIONING, 12)
	_roster.put(Fakes.recruit(&"recruit_t_vex", RecruitData.Kind.DEFECTOR, &"infiltrator", false), "Vex",
			RecruitState.LOST, 29)
	_roster.entries[&"recruit_t_sel"]["nights"] = 2
	_roster.entries[&"recruit_t_vex"]["lost"] = RecruitState.LOST_BETRAYED
	_cycle = Fakes.FakeCycle.new()
	_hq = M9Fakes.FakeHeadquarters.new()
	_hq.blood_reserve = 40
	_flow = Fakes.FakeFlow.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_roster, _cycle, _hq]:
		_layer.add_child(node)
	_flow_screen = (load(FLOW_SCENE) as PackedScene).instantiate() as RecruitmentFlowScreen
	_flow_screen.roster = _roster
	_flow_screen.headquarters = _hq
	_flow_screen.flow_factory = func() -> Object: return _flow
	_panel = (load(PANEL_SCENE) as PackedScene).instantiate() as RosterPanel
	_panel.roster = _roster
	_panel.night_cycle = _cycle
	_panel.headquarters = _hq
	_panel.flow_screen = _flow_screen
	_layer.add_child(_panel)
	_layer.add_child(_flow_screen)


func after_test() -> void:
	_layer.free()


func _note_texts(id: StringName) -> PackedStringArray:
	var texts := PackedStringArray()
	for node: Node in _panel.get_note(id).find_children("*", "Label", false, false):
		texts.append((node as Label).text)
	return texts


# --- Words ------------------------------------------------------------------------------------------------

func test_the_request_opens_it_with_each_known_recruit_in_words() -> void:
	var opened: Array[StringName] = []
	var on_opened := func(id: StringName) -> void: opened.append(id)
	EventBus.menu_opened.connect(on_opened)
	EventBus.roster_requested.emit()
	EventBus.menu_opened.disconnect(on_opened)
	assert_bool(_panel.is_open()).is_true()
	assert_array(opened).is_equal([RosterPanel.MENU_ID])
	assert_bool(get_tree().paused).is_false()
	assert_array(_panel.get_note_ids()).is_equal([MARA, IVO, &"recruit_t_sel", &"recruit_t_vex"])
	# Cursor, name, mark, kind and role, state and loyalty band.
	assert_array(Array(_note_texts(MARA))).is_equal([">", "Mara", "Turn", "Human, fighter",
			"Recruited. Loyalty: steady."])
	assert_array(Array(_note_texts(IVO))).is_equal(["", "Ivo", "Recruit", "Human, scholar",
			"A candidate. Loyalty: devoted."])
	assert_array(Array(_note_texts(&"recruit_t_sel")).slice(3)).is_equal(["Turned, medic",
			"Recovering from the turning. Loyalty: wavering."])
	assert_array(Array(_note_texts(&"recruit_t_vex")).slice(2)).is_equal(["", "Defector, infiltrator",
			"Betrayed you."])
	assert_str(_panel.get_hint()).is_equal("[E] Turn  [Esc] Back")
	assert_bool("Blood reserve 40" in _panel.get_texts()).is_true()


func test_no_loyalty_number_or_any_other_number_but_the_reserve_is_ever_shown() -> void:
	for phase: StringName in [NightPhase.DUSK, NightPhase.NIGHT]:
		_cycle.phase = phase
		_panel.open()
		for text: String in _panel.get_texts():
			if text == "Blood reserve 40":
				continue
			var digits := RegEx.create_from_string("[0-9]")
			assert_object(digits.search(text)).override_failure_message(text).is_null()
		_panel.close()


func test_an_empty_roster_says_so() -> void:
	_roster.entries.clear()
	_panel.open()
	assert_array(_panel.get_note_ids()).is_empty()
	assert_bool("No one has joined you yet." in _panel.get_texts()).is_true()
	assert_str(_panel.get_hint()).is_equal("[Esc] Back")


# --- Actions: enabled only when possible, with the reason ------------------------------------------------

func test_turn_is_not_offered_when_it_cannot_be_done_and_says_why() -> void:
	var cases: Array[Array] = [
		["night", "A turning can only be done at dusk."],
		["away", "A turning can only be done at the HQ."],
		["reserve", "The HQ's Blood reserve is too low for a turning."],
		["failed", "Their turning failed. They can never be turned again."],
	]
	for case: Array in cases:
		_cycle.phase = NightPhase.NIGHT if case[0] == "night" else NightPhase.DUSK
		_cycle.location = &"loc_t_street" if case[0] == "away" else &"loc_demo_hq"
		_hq.blood_reserve = 10 if case[0] == "reserve" else 40
		_roster.entries[MARA]["failed"] = case[0] == "failed"
		_panel.open()
		assert_str(_note_texts(MARA)[2]).override_failure_message(case[0]).is_empty()  # no "Turn" mark
		assert_str(_note_texts(MARA)[4]).is_equal("Recruited. Loyalty: steady.\n" + String(case[1]))
		assert_str(_panel.get_hint()).is_equal("[Esc] Back")
		_panel.choose()
		assert_str(_panel.get_message()).is_equal(case[1])
		assert_bool(_flow_screen.is_open()).override_failure_message(case[0]).is_false()
		_panel.close()
	assert_array(Array(_flow.calls)).is_empty()


func test_a_candidate_not_ready_says_so_and_a_human_ally_or_defector_offers_nothing() -> void:
	_roster.not_ready[IVO] = true
	var ally := Fakes.recruit(&"recruit_t_ally", RecruitData.Kind.HUMAN, &"broker", false)
	_roster.put(ally, "Ally", RecruitState.RECRUITED)
	_roster.put(Fakes.recruit(&"recruit_t_def", RecruitData.Kind.DEFECTOR, &"fighter", false), "Def",
			RecruitState.RECRUITED)
	_panel.open()
	assert_str(_note_texts(IVO)[2]).is_empty()
	assert_str(_note_texts(IVO)[4]).ends_with("\nThey are not ready to join you.")
	assert_str(_note_texts(&"recruit_t_ally")[4]).is_equal("Recruited. A human ally. Loyalty: steady.")
	for id: StringName in [&"recruit_t_ally", &"recruit_t_def"]:
		assert_int(_panel.action_of(id)).is_equal(RosterPanel.Action.NONE)
		_panel.select_note(id)
		_panel.choose()
		assert_bool(_flow_screen.is_open()).is_false()


func test_turn_opens_the_flow_on_the_disclosure_and_the_panel_waits_then_refreshes() -> void:
	_panel.open()
	await _keys.press_later(&"interact")
	assert_bool(_flow_screen.is_open()).is_true()
	assert_int(_flow_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.DISCLOSURE)
	assert_str(_flow_screen.get_recruit_id()).is_equal(MARA)
	assert_bool(_panel.is_in_flow()).is_true()
	assert_object(_panel.get_node(^"Box").modulate).is_equal(MenuStyle.DIMMED)
	await _keys.press_later(&"move_down")  # the flow scrolls; the panel's selection stays
	assert_str(_panel.get_selected_id()).is_equal(MARA)
	await _keys.press_later(&"cancel")  # closes the flow only
	assert_bool(_flow_screen.is_open()).is_false()
	assert_bool(_panel.is_open()).is_true()
	assert_bool(_panel.is_in_flow()).is_false()
	assert_object(_panel.get_node(^"Box").modulate).is_equal(Color.WHITE)
	assert_array(Array(_flow.calls)).is_equal(["disclosure %s" % MARA])
	await _keys.press_later(&"cancel")
	assert_bool(_panel.is_open()).is_false()


func test_recruit_opens_the_short_confirm() -> void:
	_panel.open()
	await _keys.press_later(&"move_down")
	assert_str(_panel.get_hint()).is_equal("[E] Recruit  [Esc] Back")
	await _keys.press_later(&"interact")
	assert_int(_flow_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.RECRUIT_CONFIRM)
	assert_str(_flow_screen.get_recruit_id()).is_equal(IVO)


func test_it_refreshes_when_the_roster_changes_and_the_box_never_changes_size() -> void:
	var box := _panel.get_node(^"Box") as Panel
	_panel.open()
	assert_vector(box.size).is_equal(BOX_SIZE)
	_roster.set_value(IVO, "state", RecruitState.RECRUITED)
	assert_str(_note_texts(IVO)[4]).is_equal("Recruited. Loyalty: devoted.")
	_cycle.phase = NightPhase.NIGHT
	_cycle.phase_changed.emit(NightPhase.NIGHT)
	assert_str(_note_texts(MARA)[2]).is_empty()
	assert_vector(box.size).is_equal(BOX_SIZE)
	_panel.close()
	assert_bool(_roster.changed.is_connected(_panel.refresh)).is_false()


func test_closing_while_the_flow_is_up_closes_both_and_freed_it_still_sends_menu_closed() -> void:
	var closed: Array[StringName] = []
	var on_closed := func(id: StringName) -> void: closed.append(id)
	EventBus.menu_closed.connect(on_closed)
	_panel.open()
	_panel.choose()
	_panel.close()
	assert_bool(_flow_screen.is_open()).is_false()
	_panel.open()
	_panel.free()
	EventBus.menu_closed.disconnect(on_closed)
	assert_array(closed).is_equal([RecruitmentFlowScreen.MENU_ID, RosterPanel.MENU_ID, RosterPanel.MENU_ID])
