extends GdUnitTestSuite
## F3 (M14 §4G): the roster's dossiers and the informant assignment, with a fake Roster that has the §4G contract.
## - Each person's dossier: portrait (their own, a stand-in, or "no likeness"), name, kind and role, who they are,
##   Now / Standing / Lately in words, and their actions. Never a number (Q-17).
## - "Listen in a district": offered to someone who has joined while the Roster has the contract; the chooser lists the
##   map's districts with the Roster's reasons; choosing calls `assign_informant`; "Bring them home" recalls.
## - Keyboard and gamepad; fixed sizes in every state.
## The recruitment flow is the M10 screen with its fake flow (its rules are M10's tests').

const PANEL_SCENE := "res://ui/hq/roster_panel.tscn"
const FLOW_SCENE := "res://ui/hq/recruitment_flow_screen.tscn"
const Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const M9Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const MapFakes := preload("res://tests/m14/fixtures/map_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const MARA := &"recruit_t_mara"
const IVO := &"recruit_t_ivo"
const VEX := &"recruit_t_vex"
const SEL := &"recruit_t_sel"
const NO_WAY := "Adrian has no way into that district yet."


## The M10 Roster stand-in plus the §4G informant contract, answering as the test sets.
class InformantRoster:
	extends Fakes.FakeRoster
	var listening: Dictionary[StringName, StringName] = {}
	## District → why no one can go there now; missing: open.
	var closed: Dictionary[StringName, String] = {}
	var statuses: Dictionary[StringName, String] = {}
	var posts: PackedStringArray = []

	func informant_district(id: StringName) -> StringName:
		return listening.get(id, &"")

	func informant_problem(_id: StringName, district: StringName) -> String:
		return closed.get(district, "")

	func assign_informant(id: StringName, district: StringName) -> Error:
		posts.append("%s %s" % [id, district])
		if not district.is_empty() and not informant_problem(id, district).is_empty():
			return ERR_UNAVAILABLE
		if district.is_empty():
			listening.erase(id)
		else:
			listening[id] = district
		changed.emit()
		return OK

	func informant_status(id: StringName) -> String:
		return statuses.get(id, "")

	var long_purpose: String = ""
	var long_risk: String = ""

	func informant_purpose(district: StringName) -> String:
		return long_purpose if not long_purpose.is_empty() else "Listen to the %s." % district

	func informant_risk(id: StringName, _district: StringName) -> String:
		return long_risk if not long_risk.is_empty() else "Risky for %s." % names.get(id, "")


var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _roster: InformantRoster
var _cycle: Fakes.FakeCycle
var _hq: M9Fakes.FakeHeadquarters
var _flow_screen: RecruitmentFlowScreen
var _panel: RosterPanel
var _face: Texture2D


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_roster = InformantRoster.new()
	var mara := Fakes.recruit(MARA, RecruitData.Kind.HUMAN, &"broker")
	mara.values = [&"honesty", &"protects_humans"]
	_roster.put(mara, "Mara", RecruitState.RECRUITED, 47)
	_roster.put(Fakes.recruit(IVO, RecruitData.Kind.HUMAN, &"scholar"), "Ivo", RecruitState.CANDIDATE, 83)
	_roster.put(Fakes.recruit(VEX, RecruitData.Kind.DEFECTOR, &"infiltrator", false), "Vex", RecruitState.ACTIVE, 12)
	_roster.put(Fakes.recruit(SEL, RecruitData.Kind.HUMAN, &"medic"), "Sel", RecruitState.TRANSITIONING, 60)
	_roster.entries[SEL]["nights"] = 2
	_roster.closed[&"dist_west"] = NO_WAY
	_cycle = Fakes.FakeCycle.new()
	_hq = M9Fakes.FakeHeadquarters.new()
	_hq.blood_reserve = 40
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_roster, _cycle, _hq]:
		_layer.add_child(node)
	_flow_screen = (load(FLOW_SCENE) as PackedScene).instantiate() as RecruitmentFlowScreen
	_flow_screen.roster = _roster
	_flow_screen.headquarters = _hq
	_flow_screen.flow_factory = func() -> Object: return Fakes.FakeFlow.new()
	_panel = (load(PANEL_SCENE) as PackedScene).instantiate() as RosterPanel
	_panel.roster = _roster
	_panel.night_cycle = _cycle
	_panel.headquarters = _hq
	_panel.flow_screen = _flow_screen
	_panel.map_data = MapFakes.data()
	_face = load("res://assets/portraits/portrait_ida.png") as Texture2D
	var characters := CharacterRegistry.new()
	var character := CharacterData.new()
	character.id = &"char_t_mara"
	character.portrait = _face
	characters.characters.append(character)
	_panel.character_registry = characters
	_panel.stand_in_portraits = {&"char_t_ivo": load("res://assets/portraits/portrait_unseen_contact.png") as Texture2D}
	_layer.add_child(_panel)
	_layer.add_child(_flow_screen)


func after_test() -> void:
	_layer.free()


# --- The dossier ---------------------------------------------------------------------------------------------

func test_each_dossier_shows_a_face_who_they_are_and_where_they_stand_in_words() -> void:
	_panel.open()
	var dossier: RosterDossier = _panel.get_dossier()
	assert_object(dossier.get_portrait()).is_same(_face)
	assert_object(_panel.get_note(MARA).get_portrait()).is_same(_face)
	assert_bool("Mara" in dossier.find_children("Name", "Label", false, false).map(
			func(label: Node) -> String: return (label as Label).text)).is_true()
	assert_array(Array(dossier.get_sections())).is_equal(["At the HQ, free for work.",
			"Steady. Mara trusts you, within reason. What matters to them: being told the truth and people kept from harm.",
			"Mara has joined you and is settling in at the HQ."])
	assert_array(Array(dossier.get_actions())).is_equal(["Turn", "Listen in a district"])
	# A stand-in (the unseen contact's letter) and, for anyone else, no likeness.
	_panel.select_note(IVO)
	assert_object(dossier.get_portrait()).is_same(_panel.stand_in_portraits[&"char_t_ivo"])
	assert_str(dossier.get_sections()[0]).is_equal("Ivo is not one of yours yet, and is waiting on your word.")
	assert_array(Array(dossier.get_actions())).is_equal(["Recruit"])
	_panel.select_note(VEX)
	assert_object(dossier.get_portrait()).is_same(_panel.no_likeness)
	assert_str(dossier.get_sections()[1]).is_equal("Wavering. A defector who doubts you may turn on you.")
	_panel.select_note(SEL)
	assert_str(dossier.get_sections()[2]).is_equal("Still weak from the turning. A few more nights yet.")
	_roster.set_value(SEL, "nights", 1)
	assert_str(_panel.get_dossier().get_sections()[2]).is_equal("Nearly through the turning.")


## QA S4: the dossier names the person, uses her or his pronoun from the Narrative Bible, and says what has happened
## to them rather than "Nothing new".
func test_the_dossier_names_ida_as_her_and_says_what_has_happened() -> void:
	var ida := Fakes.recruit(&"recruit_t_ida", RecruitData.Kind.HUMAN, &"broker", false)
	ida.character = &"char_slice_ida"
	_roster.put(ida, "Ida", RecruitState.CANDIDATE)
	var state := MapFakes.FakeState.new()
	_layer.add_child(state)
	_panel.game_state = state
	_panel.open()
	_panel.select_note(&"recruit_t_ida")
	var dossier: RosterDossier = _panel.get_dossier()
	assert_str(dossier.get_sections()[0]).is_equal("Ida is not one of yours yet, and is waiting on your word.")
	assert_str(dossier.get_sections()[2]).is_equal("Ida is weighing your offer.")
	state.flags[&"flag_slice_captives_freed"] = true
	_roster.set_value(&"recruit_t_ida", "state", RecruitState.RECRUITED)
	assert_str(dossier.get_sections()[1]).is_equal("Steady. Ida trusts you, within reason.")
	assert_str(dossier.get_sections()[2]).is_equal("You got her out of Sable's warehouse with the others.")
	_roster.listening[&"recruit_t_ida"] = &"dist_east"
	_roster.changed.emit()
	assert_array(Array(dossier.get_actions())).is_equal(["Where Ida listens"])
	_panel.choose()
	assert_array(_panel.get_choices()[-1]).is_equal([&"", "Bring her home", "", true])
	for text: String in _panel.get_texts():
		assert_bool(" they " in (" %s " % text.to_lower()) or " them " in (" %s " % text.to_lower())) \
				.override_failure_message("a 'they' for Ida: " + text).is_false()
	var bram := Fakes.recruit(&"recruit_t_bram")
	bram.character = &"char_slice_bram"
	assert_str(RosterWords.say("Bring {them} home; {their} post.", bram, "Bram")).is_equal("Bring him home; his post.")


## QA S3: the post's purpose and its risk are shown whole before posting (the real Lowtown lines' length), in fixed
## places: the purpose beside the portrait, the risk under the rows.
func test_the_purpose_and_risk_are_never_cut_off() -> void:
	var purpose := "Listen on the quay for Sable's trade: who comes and goes after the bell, who owes the counting-house, who goes missing."
	var risk := "Ida knows every ledger and lighterman on the quay. Sable knows her face too. Quiet for now; if Sable starts asking after its clerks, she will be the first they look for."
	_roster.long_purpose = purpose
	_roster.long_risk = risk
	_panel.open()
	_panel.select_action(RosterPanel.Action.LISTEN)
	_panel.choose()
	var dossier: RosterDossier = _panel.get_dossier()
	var size: Vector2 = dossier.size
	await get_tree().process_frame
	assert_str(dossier.get_identity()).is_equal(purpose)
	assert_str(dossier.get_detail()).is_equal(risk)
	assert_bool(dossier.fits()).override_failure_message("the purpose or the risk is cut off").is_true()
	assert_vector(dossier.size).is_equal(size)


func test_no_number_in_any_state_but_the_reserve() -> void:
	var digits := RegEx.create_from_string("[0-9]")
	_roster.listening[MARA] = &"dist_east"
	_roster.statuses[MARA] = "Mara has heard talk of Sable's carts."
	for phase: StringName in [NightPhase.DUSK, NightPhase.NIGHT]:
		_cycle.phase = phase
		_panel.open()
		for id: StringName in _panel.get_note_ids():
			_panel.select_note(id)
			for text: String in _panel.get_texts():
				if text != "Blood reserve 40":
					assert_object(digits.search(text)).override_failure_message(text).is_null()
		_panel.select_note(MARA)
		_panel.select_action(RosterPanel.Action.LISTEN)
		_panel.choose()
		assert_bool(_panel.is_choosing_district()).is_true()
		for text: String in _panel.get_texts():
			if text != "Blood reserve 40":
				assert_object(digits.search(text)).override_failure_message(text).is_null()
		_panel.close()


func test_the_box_the_list_and_the_dossier_never_change_size() -> void:
	var box := _panel.get_node(^"Box") as Panel
	var dossier: RosterDossier = _panel.get_dossier()
	_panel.open()
	var sizes: Array = [box.size, dossier.size, _panel.get_node(^"Box/Scroll").size]
	assert_vector(box.size).is_equal(Vector2(592, 322))
	assert_vector(dossier.size).is_equal(RosterDossier.SIZE)
	_roster.statuses[MARA] = "A very long account of everything Mara heard on the quay tonight, and more, and more, and more, and still more after that."
	_panel.refresh()
	_panel.select_action(RosterPanel.Action.LISTEN)
	_panel.choose()
	for id: StringName in [IVO, VEX, SEL]:
		_panel.select_note(id)
		assert_array([box.size, dossier.size, _panel.get_node(^"Box/Scroll").size]).is_equal(sizes)
	assert_vector(_panel.get_note(MARA).size).is_equal(RosterCard.CARD_SIZE)


# --- Listen in a district --------------------------------------------------------------------------------------

func test_listen_opens_the_chooser_with_the_rosters_reasons_and_posts_through_the_roster() -> void:
	_panel.open()
	await _keys.next_frame()
	assert_str(_panel.get_hint()).is_equal("[A] [D] Action  [E] Turn  [Esc] Back")
	await _keys.press_later(&"move_right")
	assert_int(_panel.get_selected_action()).is_equal(RosterPanel.Action.LISTEN)
	assert_str(_panel.get_hint()).is_equal("[A] [D] Action  [E] Listen in a district  [Esc] Back")
	await _keys.press_later(&"interact")
	assert_bool(_panel.is_choosing_district()).is_true()
	assert_bool(_flow_screen.is_open()).is_false()
	# Every district of the map, the closed one saying so; the cursor starts on the first open one.
	assert_array(_panel.get_choices()).is_equal([[&"dist_west", "The West", "Closed", false],
			[&"dist_east", "The East", "", true]])
	assert_str(_panel.get_hint()).is_equal("[E] Choose  [Esc] Back")
	# What the post is for and its risk, said before posting; the action row gives way to it.
	assert_str(_panel.get_dossier().get_detail()).is_equal("Risky for Mara.")
	assert_str(_panel.get_dossier().get_identity()).is_equal("Listen to the dist_east.")  # beside the portrait
	# A closed district: the Roster's reason, and nothing is posted.
	await _keys.press_later(&"move_up")
	assert_str(_panel.get_hint()).is_equal("[Esc] Back")
	assert_str(_panel.get_dossier().get_detail()).is_equal(NO_WAY)
	await _keys.press_later(&"interact")
	assert_str(_panel.get_message()).is_equal(NO_WAY)
	assert_array(Array(_roster.posts)).is_empty()
	# The open one: posted through the Roster, and the dossier says so.
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	assert_array(Array(_roster.posts)).is_equal(["%s dist_east" % MARA])
	assert_bool(_panel.is_choosing_district()).is_false()
	assert_str(_panel.get_message()).is_equal("Mara will listen in the East.")
	assert_str(_panel.get_dossier().get_sections()[0]).is_equal("Listening for you in the East.")
	_roster.statuses[MARA] = "Mara hears the carters talk."
	_roster.changed.emit()
	assert_str(_panel.get_dossier().get_sections()[2]).is_equal("Mara hears the carters talk.")
	assert_array(Array(_panel.get_dossier().get_actions())).is_equal(["Turn", "Where Mara listens"])
	# Bring them home, by gamepad: the D-pad and A.
	await _keys.send_later(Keys.button(JOY_BUTTON_A, true))
	await _keys.send_later(Keys.button(JOY_BUTTON_A, false))
	assert_bool(_panel.is_choosing_district()).is_true()
	assert_array(_panel.get_choices()[1]).is_equal([&"dist_east", "The East", "Listening", false])
	assert_array(_panel.get_choices()[2]).is_equal([&"", "Bring them home", "", true])
	for i: int in 2:
		await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_DOWN, true))
		await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_DOWN, false))
	await _keys.send_later(Keys.button(JOY_BUTTON_A, true))
	await _keys.send_later(Keys.button(JOY_BUTTON_A, false))
	assert_str(String(_roster.posts[-1])).is_equal("%s " % MARA)
	assert_str(_panel.get_message()).is_equal("Mara comes home.")
	assert_str(_panel.get_dossier().get_sections()[0]).is_equal("At the HQ, free for work.")


## Review S4: the chooser never starts on a row that does nothing; their current post says why it can't be taken.
func test_the_chooser_starts_on_an_actionable_row_and_the_current_post_says_so() -> void:
	_roster.listening[MARA] = &"dist_east"
	_panel.open()
	await _keys.next_frame()
	_panel.select_action(RosterPanel.Action.LISTEN)
	await _keys.press_later(&"interact")
	assert_bool(_panel.is_choosing_district()).is_true()
	# The West is closed and the East is where she listens: the cursor starts on "Bring them home".
	assert_str(String(_panel.get_choice())).is_empty()
	assert_str(_panel.get_hint()).is_equal("[E] Choose  [Esc] Back")
	await _keys.press_later(&"move_up")
	assert_str(String(_panel.get_choice())).is_equal("dist_east")
	assert_str(_panel.get_dossier().get_detail()).is_equal(RosterInformants.ALREADY_HERE)
	await _keys.press_later(&"interact")
	assert_str(_panel.get_message()).is_equal(RosterInformants.ALREADY_HERE)
	assert_array(Array(_roster.posts)).is_empty()
	assert_bool(_panel.is_choosing_district()).is_true()


func test_back_closes_the_chooser_first_then_the_panel() -> void:
	_panel.open()
	await _keys.next_frame()
	_panel.select_action(RosterPanel.Action.LISTEN)
	await _keys.press_later(&"interact")
	assert_bool(_panel.is_choosing_district()).is_true()
	await _keys.press_later(&"cancel")
	assert_bool(_panel.is_choosing_district()).is_false()
	assert_bool(_panel.is_open()).is_true()
	await _keys.press_later(&"cancel")
	assert_bool(_panel.is_open()).is_false()


func test_listen_waits_with_the_rosters_reason_when_no_district_is_open() -> void:
	_roster.closed[&"dist_east"] = NO_WAY
	_panel.open()
	_panel.select_action(RosterPanel.Action.LISTEN)
	assert_str(_panel.reason_for(MARA, RosterPanel.Action.LISTEN)).is_equal(NO_WAY)
	assert_str(_panel.get_hint()).is_equal("[A] [D] Action  [Esc] Back")
	_panel.choose()
	assert_bool(_panel.is_choosing_district()).is_false()
	assert_str(_panel.get_message()).is_equal(NO_WAY)
	# Different reasons per district: one plain line instead.
	_roster.closed[&"dist_east"] = "Too dangerous tonight."
	assert_str(_panel.listen_reason(MARA)).is_equal("No district is open to them now.")


func test_only_someone_who_has_joined_is_offered_listen_and_only_with_the_contract() -> void:
	_panel.open()
	assert_bool(RosterPanel.Action.LISTEN in _panel.actions_of(MARA)).is_true()
	assert_bool(RosterPanel.Action.LISTEN in _panel.actions_of(VEX)).is_true()  # active
	assert_bool(RosterPanel.Action.LISTEN in _panel.actions_of(IVO)).is_false()  # a candidate
	assert_bool(RosterPanel.Action.LISTEN in _panel.actions_of(SEL)).is_false()  # transitioning
	_panel.close()
	var plain := Fakes.FakeRoster.new()  # the M10 Roster, without the §4G contract
	plain.put(Fakes.recruit(MARA), "Mara", RecruitState.RECRUITED)
	_layer.add_child(plain)
	_panel.roster = plain
	_panel.recruit_registry = null
	_panel.open()
	assert_array(_panel.actions_of(MARA)).is_equal([RosterPanel.Action.TURN])
	assert_str(_panel.get_hint()).is_equal("[E] Turn  [Esc] Back")


func test_turn_still_opens_the_flow_and_the_panel_waits() -> void:
	_panel.open()
	await _keys.next_frame()
	await _keys.press_later(&"interact")
	assert_bool(_flow_screen.is_open()).is_true()
	assert_int(_flow_screen.get_step()).is_equal(RecruitmentFlowScreen.Step.DISCLOSURE)
	assert_bool(_panel.is_in_flow()).is_true()
	await _keys.press_later(&"cancel")
	assert_bool(_panel.is_in_flow()).is_false()
	assert_array(Array(_roster.posts)).is_empty()
