extends GdUnitTestSuite
## QA M14 pass 3 (the owner's acceptance points 1, 2, 4, 6, 7 and 9 of plan §4C), in the real game from the title,
## through the real keys:
## - 7 (G7): at dusk of a New Game the board offers nothing until Hanne's scene by the stove; after it, the warehouse.
## - 6 (G6): the board's choices are cards (and the seal); every frame belongs to a choice; the cursor never lands
##   on information.
## - 9 (G9): no objective is ever drawn over play; the objective changing (Hanne heard, then the plan) is announced
##   once on the notice card as "New objective".
## - 4 (G5): the notebook opens on every section (Objectives, Notes, Pocket, Abilities, Map), each with content.
## - 1 (G1): the map's "you are here" pin is on Adrian's place (the HQ, then the quay), the map opens on it, and it
##   is not the mission ring.
## - 2 (G2): only Veil (Shift), Senses (Q) and Feed (F) exist: no Bolt, Grasp or Frenzy action, nothing on I, O or U,
##   and pressing I, O and U does nothing.
## Saves: user://test_saves/m14_qa/qa3_board; settings: user://test_settings/m14_qa/qa3_board.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/qa3_board"
const SETTINGS := "user://test_settings/m14_qa/qa3_board.cfg"
const HQ := &"loc_demo_hq"
const REMOVED_ACTIONS: Array[StringName] = [&"blood_bolt", &"predatory_grasp", &"blood_frenzy", &"bolt", &"grasp",
		&"frenzy"]

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_d.watch_cards()


func after_test() -> void:
	await _s.stop()


func test_the_board_waits_for_hanne_then_offers_the_warehouse_as_cards() -> void:
	# Point 7: before Hanne's scene the board offers nothing to plan.
	_ok(await _d.open_board())
	var before_ids := _d.board().get_note_ids().filter(func(id: StringName) -> bool:
		return _d.board().is_playable_note(id))
	print("QA3 board before Hanne: playable %s, explanation '%s', message '%s'" % [before_ids,
			_d.board().get_explanation(), _d.board().get_message()])
	assert_array(before_ids).is_empty()
	_ok(await _d.close_screen(_d.board()))
	var line_before := await _d.tracker_now()
	_ok(await _d.read_packet())  # the letter, then Hanne by the stove
	var line_after_hanne := await _d.tracker_now()
	_ok(await _d.open_board())
	print("QA3 board after Hanne: notes %s, explanation '%s'" % [_d.board().get_note_ids(),
			_d.board().get_explanation()])
	assert_bool(_d.board().is_playable_note(Driver.OP_WAREHOUSE)).is_true()
	# Point 6: the choices are cards or the seal; every frame is a choice; information is plain writing.
	var choices := _d.board().get_choice_controls()
	assert_int(choices.size()).is_greater(1)
	for choice: Control in choices:
		assert_bool(choice is OperationCard or choice is OperationsBoardSeal).override_failure_message(str(choice)) \
				.is_true()
	var box := _d.board().get_node(^"Box") as Control
	var stray: Array[String] = []
	for panel: Node in box.find_children("*", "Panel", true, false):
		if not _in_choice(panel, choices):
			stray.append(String(panel.name))
	assert_array(stray).override_failure_message("frames that are no choice: %s" % [stray]).is_empty()
	# The cursor, moved every way with the real keys, only ever rests on a card or the seal.
	var visited: Array[String] = []
	for code: Key in [KEY_S, KEY_S, KEY_S, KEY_D, KEY_S, KEY_W, KEY_A, KEY_W, KEY_W, KEY_W]:
		await _d.press(code)
		var at: String = "seal" if _d.board().is_confirm_selected() else String(_d.board().get_selected_id())
		visited.append(at)
		assert_bool(at == "seal" or StringName(at) in _d.board().get_note_ids()) \
				.override_failure_message("the cursor on information: '%s'" % at).is_true()
	print("QA3 board cursor visited %s" % [visited])
	await _d.press(KEY_ESCAPE)
	_ok(await _d.wait_until(func() -> bool: return not _d.board().is_open(), "the board to close", 2000))
	_ok(await _d.plan_warehouse())
	var line_after_plan := await _d.tracker_now()
	_ok(await _d.drain_cards(120000))  # G10: about 50 s of notices queue at the HQ by now, one at a time
	# Point 9: never drawn over play, and each real change was one "New objective" notice.
	var objective_notices: Array = _d.toasts_shown.filter(func(e: Array) -> bool: return e[0] == ObjectiveTracker.NOTICE_KEY)
	print("QA3 objective lines: '%s' -> '%s' -> '%s'; notices %s" % [line_before, line_after_hanne, line_after_plan,
			objective_notices])
	assert_bool(_d.tracker().is_shown()).is_false()
	assert_str(line_after_hanne).is_not_equal(line_before)
	assert_str(line_after_plan).is_not_equal(line_after_hanne)
	# A change made while an earlier one still waited behind the conversation or the board replaces it (one at a time,
	# never stacked), so at least one notice, the last naming the line now.
	assert_int(objective_notices.size()).is_greater_equal(1)
	for entry: Array in objective_notices:
		assert_str("\n".join(entry[2])).contains(ObjectiveTracker.HEADING)
	assert_str("\n".join(objective_notices[objective_notices.size() - 1][2])).contains(line_after_plan)


func test_the_notebook_opens_every_section_and_the_map_pin_follows_adrian() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse())
	# Point 4: every section opens with something on it.
	var sections: Dictionary = {}
	for tab: StringName in Journal.TABS:
		_ok(await _d.journal_tab(tab))
		await _d.frames(2)
		var texts := _d.journal().get_detail_texts()
		if tab == Journal.MAP:
			texts = _d.journal().get_map_texts()
		elif tab == Journal.ABILITIES:
			texts = _d.journal().get_abilities_texts()
		sections[tab] = [_d.journal().get_listed().size(), texts.size()]
		assert_int(texts.size()).override_failure_message("the %s section is empty" % tab).is_greater(0)
	print("QA3 notebook sections [listed, texts]: %s" % [sections])
	assert_array(sections.keys()).is_equal(Array(Journal.TABS))
	# Point 1: the pin on the HQ, the map open on it, not the mission ring.
	var at_hq := _pin()
	_ok(await _d.journal_close())
	_ok(await _d.hq_to_docks())
	_ok(await _d.journal_tab(Journal.MAP))
	var at_quay := _pin()
	_ok(await _d.journal_close())
	print("QA3 map pin at the HQ %s; on the quay %s" % [at_hq, at_quay])
	for pin: Dictionary in [at_hq, at_quay]:
		assert_str(String(pin["here"])).is_equal(String(pin["expected"]))
		assert_str(String(pin["selected"])).is_equal(String(pin["here"]))
		assert_int(int(pin["pixels"])).is_greater(0)
		assert_bool(String(pin["info"]).contains("You are here")).override_failure_message(str(pin)).is_true()
	assert_str(String(at_quay["here"])).is_not_equal(String(at_hq["here"]))
	# The quay is where tonight's operation starts from; the pin still stands apart from the mission ring.
	assert_bool(at_quay["tip"] != at_quay["ring_centre"]).is_true()


func test_only_shift_q_and_f_abilities_exist_and_i_o_u_do_nothing() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	for action: StringName in REMOVED_ACTIONS:
		assert_bool(InputMap.has_action(action)).override_failure_message("%s still exists" % action).is_false()
	var bound: Array[String] = []
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("ui_"):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			var key := event as InputEventKey
			if key != null and key.physical_keycode in [KEY_I, KEY_O, KEY_U]:
				bound.append("%s on %s" % [action, OS.get_keycode_string(key.physical_keycode)])
	assert_array(bound).override_failure_message("I, O or U bound: %s" % [bound]).is_empty()
	var keys: Array = _d.ability_bar().get_slots().map(func(s: AbilityBarSlot) -> String:
		return "%s %s" % [s.get_status().id, s.get_key_text()])
	print("QA3 the bar: %s" % [keys])
	assert_array(keys).contains_exactly_in_any_order(["blood_veil Shift", "enhanced_senses Q", "feed F"])
	# Pressing I, O and U on the quay changes nothing: no move of his, no state, no sound, no refusal.
	_d.player().place_at(Vector2(300, 200), Vector2i.RIGHT)
	await _d.physics_frames(6)
	_d.watch_refusals()
	var feet := _d.player().global_position
	var state := _d.player().get_state()
	var sound_mark: int = _d.sfx.size()
	for code: Key in [KEY_I, KEY_O, KEY_U]:
		await _d.press(code)
		await _d.physics_frames(10)
	print("QA3 after I, O, U: moved %.1f px, state %s -> %s, sounds %s, refusals %s" % [
			_d.player().global_position.distance_to(feet), state, _d.player().get_state(), _d.sfx_ids(sound_mark),
			_d.refusals])
	assert_float(_d.player().global_position.distance_to(feet)).is_less(0.5)
	assert_int(_d.player().get_state()).is_equal(state)
	assert_array(_d.sfx_ids(sound_mark)).is_empty()
	assert_array(_d.refusals).is_empty()


## The map's pin now: what it is on, what it should be on, the selection, its pixel count, the info column.
func _pin() -> Dictionary:
	var map := _d.journal().get_map_host().get_page() as GravenholmMap
	var knowledge := map.get_knowledge()
	var canvas := map.get_map_canvas()
	var place: MapPlaceData = knowledge.data.place_for_location(_d.here())
	var destination: MapPlaceData = knowledge.data.find_place(knowledge.destination)
	return {"location": _d.here(), "here": knowledge.here(), "expected": place.id if place != null else &"",
			"selected": map.get_selected(), "pixels": canvas.here_pixels()[1].size(), "tip": canvas.here_point(),
			"ring_centre": MapCanvas.footprint(destination).get_center() if destination != null else Vector2(-1, -1),
			"info": " | ".join(map.get_info_lines())}


func _in_choice(node: Node, choices: Array[Control]) -> bool:
	for choice: Control in choices:
		if node == choice or choice.is_ancestor_of(node):
			return true
	return false


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
