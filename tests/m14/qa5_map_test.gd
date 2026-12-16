extends GdUnitTestSuite
## QA M14 §4E (the illustrated map; the owner's functional list in OB-2026-11-11), in the real game from the title,
## reading what the map draws as data (MapMarks.plan(), bottom to top) and what it says (info lines, texts):
## - nothing undiscovered: at New Game the Sable warehouse is neither marked, a target, nor named anywhere on the map;
## - Adrian's pin follows him HQ -> quay -> warehouse -> quay -> HQ, is drawn last, and stands apart from the
##   selection's brackets and the destination's ring;
## - confirmed places are inked, rumoured ones dotted, unknown ones absent; the destination has its ring;
## - family seals only for districts whose holder Adrian knows (hollow when rumoured), none for an unknown holder;
##   no digit anywhere;
## - selecting a place shows its info;
## - the D-pad (gamepad) reaches every known target, from the HQ's chart table and from the journal (the keyboard is
##   qa_map's).
## Saves: user://test_saves/m14_qa/qa5_map; settings: user://test_settings/m14_qa/qa5_map.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/qa5_map"
const SETTINGS := "user://test_settings/m14_qa/qa5_map.cfg"
const WAREHOUSE := &"place_warehouse"
const PAD: Array[JoyButton] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))


func after_test() -> void:
	await _s.stop()


func test_the_pin_follows_adrian_and_the_marks_follow_what_he_knows() -> void:
	# New Game: Adrian hasn't been to the warehouse. The slice quest's open objective names it (the journal lists it),
	# so the map may know it as a mission place, but only as heard of: never inked as seen (QA pass 5 found it inked).
	var start := await _journal_map("new game")
	_ok(await _d.journal_tab(Journal.OBJECTIVES))
	var objectives := "\n".join(_d.journal().get_detail_texts())
	_ok(await _d.journal_close())
	print("QA5 journal objectives at New Game: %s" % objectives.replace("\n", " | "))
	assert_bool(GameState.has_flag(&"flag_visited_loc_slice_warehouse")).is_false()
	if _has(start["plan"], MapMarks.PLACES, WAREHOUSE):
		assert_str(objectives).override_failure_message("the map names a warehouse the journal doesn't") \
				.contains("Sable warehouse")
	assert_str(String(_kind(start["plan"], WAREHOUSE))).override_failure_message(
			"the unvisited warehouse is inked as seen at New Game").is_not_equal(String(MapKnowledge.CONFIRMED))
	_ok(await _d.read_packet() and await _d.plan_warehouse())
	var hq := await _journal_map("dusk, planned")
	_ok(await _d.hq_to_docks())
	var quay := await _journal_map("the quay")
	_ok(await _d.hanne_tip() and await _d.docks_to_hatch())
	var hold := await _journal_map("the warehouse")
	_ok(await _d.warehouse_to_hatch())
	var back := await _journal_map("the quay again")
	_ok(await _d.docks_to_hq())
	var home := await _journal_map("home")
	var expected := {"dusk, planned": &"place_hq", "the quay": &"place_quay", "the warehouse": WAREHOUSE,
			"the quay again": &"place_quay", "home": &"place_hq"}
	for snap: Dictionary in [hq, quay, hold, back, home]:
		var plan: Array = snap["plan"]
		var last: Array = plan[plan.size() - 1]
		assert_str(String(last[0])).override_failure_message("the pin is not drawn last at %s" % snap["when"]) \
				.is_equal(String(MapMarks.HERE))
		assert_str(String(snap["here"])).is_equal(String(expected[snap["when"]]))
		assert_vector(snap["tip"]).is_not_equal(Vector2(-1, -1))
		for entry: Array in plan:
			if entry[0] == MapMarks.DESTINATION or entry[0] == MapMarks.SELECTION:
				assert_vector(entry[3] as Vector2).override_failure_message("the pin on the %s at %s" % [entry[0],
						snap["when"]]).is_not_equal(snap["tip"] as Vector2)
		assert_bool(RegEx.create_from_string("[0-9]").search(String(snap["text"])) == null) \
				.override_failure_message("a digit at %s" % snap["when"]).is_true()
		_check_seals(snap)
	# The destination's ring is on the planned operation's place: op_slice_warehouse's location is the quay
	# (loc_slice_docks), unchanged since M13. Planned but never visited, the warehouse is dotted; once visited, inked.
	assert_bool(_has(hq["plan"], MapMarks.DESTINATION, &"place_quay")).is_true()
	assert_str(String(_kind(hq["plan"], WAREHOUSE))).is_equal(String(MapKnowledge.RUMOURED))
	assert_str(String(_kind(back["plan"], WAREHOUSE))).is_equal(String(MapKnowledge.CONFIRMED))
	assert_str(String(_kind(back["plan"], &"place_quay"))).is_equal(String(MapKnowledge.CONFIRMED))
	# Selecting a place shows its info.
	assert_str(String(hq["warehouse_info"])).contains("Sable warehouse")


func test_the_d_pad_reaches_every_target_from_the_chart_table_and_the_journal() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse())
	_ok(await _d.use("MapTableStation"))
	_ok(await _d.wait_until(func() -> bool: return _d.map_screen().get_map().is_visible_in_tree(), "the map", 2000))
	# A real left click on the opera house's colonnade, at the west edge of its drawing, selects it (map review fix 1).
	var table_map := _d.map_screen().get_map()
	var opera: MapPlaceData = table_map.get_knowledge().data.find_place(&"place_opera")
	var box: Rect2 = MapCanvas.footprint(opera)
	var edge := Vector2(box.position.x + 1.0, box.get_center().y)
	var canvas := table_map.get_map_canvas()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = canvas.get_global_transform_with_canvas() * edge
		click.global_position = click.position
		get_viewport().push_input(click, true)
		await _d.frames(2)
	print("QA5 click at the opera's west edge %s (footprint %s): selected %s, info %s" % [edge, box,
			table_map.get_selected(), table_map.get_info_lines()])
	assert_str(String(table_map.get_selected())).is_equal("place_opera")
	assert_str("\n".join(table_map.get_info_lines()).to_lower()).contains("opera")
	await _pad_walk(table_map, "chart table")
	await _d.press(KEY_ESCAPE)
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "the map to close", 2000))
	_ok(await _d.journal_tab(Journal.MAP))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.journal().is_map_focused, "the journal's map to take the keys", 2000))
	await _pad_walk(_d.journal().get_map_host().find_children("*", "GravenholmMap", true, false)[0] as GravenholmMap,
			"journal")
	_ok(await _d.journal_close())


## Opens the journal's map, reads it, closes it.
func _journal_map(when: String) -> Dictionary:
	_ok(await _d.journal_tab(Journal.MAP))
	await _d.frames(2)
	var map := _d.journal().get_map_host().find_children("*", "GravenholmMap", true, false)[0] as GravenholmMap
	var knowledge := map.get_knowledge()
	var marks := map.get_map_canvas().get_marks()
	var lines := PackedStringArray(map.get_texts())
	var targets := knowledge.targets()
	for id: StringName in targets:
		map.select(id)
		lines.append_array(map.get_info_lines())
	var warehouse_info := ""
	if targets.has(WAREHOUSE):
		map.select(WAREHOUSE)
		warehouse_info = "\n".join(map.get_info_lines())
	map.select(knowledge.here())
	await _d.frames(1)
	var states: Dictionary = {}
	for district: MapDistrictData in knowledge.data.districts:
		states[district.id] = knowledge.holder_state(district)  # as it is now: the night changes what Adrian knows
	var snap := {"when": when, "plan": marks.plan(), "states": states, "here": knowledge.here(), "tip": marks.here_point(),
			"targets": targets, "text": "\n".join(lines), "warehouse_info": warehouse_info, "knowledge": knowledge}
	print("QA5 map at %s: here %s, pin %s, plan %s" % [when, snap["here"], snap["tip"],
			(snap["plan"] as Array).map(func(e: Array) -> String: return "%s/%s/%s" % [e[0], e[1], e[2]])])
	_ok(await _d.journal_close())
	return snap


## Seals only for districts with a known holder: filled when confirmed, hollow when rumoured, none when unknown.
func _check_seals(snap: Dictionary) -> void:
	var knowledge: MapKnowledge = snap["knowledge"]
	for district: MapDistrictData in knowledge.data.districts:
		var state: StringName = snap["states"][district.id]
		var seals: Array = (snap["plan"] as Array).filter(func(e: Array) -> bool:
			return e[0] == MapMarks.SEALS_LAYER and e[2] == district.id)
		if state == MapKnowledge.UNKNOWN:
			assert_array(seals).override_failure_message("a seal for unknown %s" % district.id).is_empty()
		else:
			assert_int(seals.size()).override_failure_message("no seal for %s (%s)" % [district.id, state]).is_equal(1)
			assert_str(String(seals[0][1])).override_failure_message("%s at %s: holder %s, seal %s" % [district.id,
					snap["when"], state, seals[0][1]]).is_equal(String(state))


func _has(plan: Array, layer: StringName, id: StringName) -> bool:
	return plan.any(func(e: Array) -> bool: return e[0] == layer and e[2] == id)


func _kind(plan: Array, id: StringName) -> StringName:
	for e: Array in plan:
		if e[0] == MapMarks.PLACES and e[2] == id:
			return e[1]
	return &""


## Every target reached with the D-pad (each direction from each target reached).
func _pad_walk(map: GravenholmMap, where: String) -> void:
	var targets := map.get_knowledge().targets()
	var seen: Dictionary[StringName, bool] = {map.get_selected(): true}
	var frontier: Array[StringName] = [map.get_selected()]
	while not frontier.is_empty():
		var from: StringName = frontier.pop_back()
		for button: JoyButton in PAD:
			map.select(from)
			await _d.frames(1)
			await _d.pad_tap_button(button)
			var now := map.get_selected()
			if not seen.has(now):
				seen[now] = true
				frontier.append(now)
	var unreached: Array = targets.keys().filter(func(id: StringName) -> bool: return not seen.has(id))
	print("QA5 D-pad (%s): %d targets, reached %d, unreached %s" % [where, targets.size(), seen.size(), unreached])
	assert_int(seen.size()).override_failure_message("the D-pad moved nowhere").is_greater(1)
	assert_array(unreached).override_failure_message("targets the D-pad never reaches").is_empty()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
