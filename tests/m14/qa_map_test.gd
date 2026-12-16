extends GdUnitTestSuite
## QA M14, scenario 9 (owner criterion 10: the map), in the real game from the title. The map opens from the HQ's
## chart table ("Study") and from the journal's Map tab; the arrow keys walk every target and each one's info lines
## are recorded. Checks: the five districts; who holds each as Adrian knows it (confirmed / rumoured / unknown) and an
## unknown district names no family anywhere in its lines; no digit anywhere; the quay and the warehouse appear as
## discovered places only after Adrian has been there; the mission pin (the planned operation, the next objective)
## points at the warehouse; Lowtown is confirmed once he has seen the warehouse.
## Saves: user://test_saves/m14_qa/map; settings: user://test_settings/m14_qa/map.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/map"
const SETTINGS := "user://test_settings/m14_qa/map.cfg"
const DISTRICTS: Array[StringName] = [&"dist_old_town", &"dist_heights", &"dist_lowtown", &"dist_garrison",
		&"dist_scholars_hill"]
const FAMILIES: Array[StringName] = [&"family_veyr", &"family_sable", &"family_draven", &"family_morvane"]

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))


func after_test() -> void:
	await _s.stop()


func test_the_map_from_the_chart_table_and_the_journal_through_a_night() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse())
	var dusk := await _from_chart_table("dusk, warehouse planned")
	# Not visited yet, but tonight's mission sends him there (E8): shown as not visited, with the mission.
	var before := "\n".join(dusk.get(&"place_warehouse", PackedStringArray()))
	assert_str(before).contains("Not visited yet.")
	assert_str(before).contains("Mission:")
	assert_bool(dusk.has(&"place_watch_box")).override_failure_message("the watch box shown before the quay") \
			.is_false()
	_ok(await _d.hq_to_docks() and await _d.hanne_tip() and await _d.docks_to_hatch())
	var journal := await _from_journal("night, in the warehouse")
	assert_bool(journal.has(&"place_warehouse")).override_failure_message("the warehouse not shown after a visit") \
			.is_true()
	assert_bool(journal.has(&"place_watch_box")).override_failure_message("the quay's watch box not shown") \
			.is_true()
	var lowtown := "\n".join(journal[&"dist_lowtown"])
	assert_str(lowtown).contains("Confirmed")
	var mission := "\n".join(journal[&"place_warehouse"])
	assert_str(mission).contains("Mission")
	assert_str(mission).contains("Visited.")
	assert_str(mission).not_contains("Not visited")
	_ok(await _d.warehouse_to_hatch() and await _d.docks_to_hq())
	await _from_chart_table("night, back at the HQ")


## Opens the map from the chart table, walks every target, closes it. Returns target → its info lines.
func _from_chart_table(when: String) -> Dictionary[StringName, PackedStringArray]:
	_ok(await _d.use("MapTableStation"))
	_ok(await _d.wait_until(func() -> bool: return _d.map_screen().get_map().is_visible_in_tree(), "the map", 2000))
	var map := _d.map_screen().get_map()
	print("QA_M14 map (%s, chart table): hint '%s'" % [when, _d.map_screen().get_hint()])
	var seen := await _walk(map, when)
	await _d.press(KEY_ESCAPE)
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "the map to close", 2000))
	return seen


func _from_journal(when: String) -> Dictionary[StringName, PackedStringArray]:
	_ok(await _d.journal_tab(Journal.MAP))
	await _d.press(KEY_E)  # into the map
	_ok(await _d.wait_until(_d.journal().is_map_focused, "the journal's map to take the keys", 2000))
	var host := _d.journal().get_map_host()
	var map := host.find_children("*", "GravenholmMap", true, false)[0] as GravenholmMap
	var seen := await _walk(map, when + ", journal")
	_ok(await _d.journal_close())
	return seen


## Every target reached with the arrow keys (each direction from each target reached), its lines checked.
func _walk(map: GravenholmMap, when: String) -> Dictionary[StringName, PackedStringArray]:
	var knowledge := map.get_knowledge()
	var targets := knowledge.targets()
	var seen: Dictionary[StringName, PackedStringArray] = {}
	var frontier: Array[StringName] = [map.get_selected()]
	var keys: Array[Key] = [KEY_W, KEY_S, KEY_A, KEY_D]
	seen[map.get_selected()] = map.get_info_lines()
	while not frontier.is_empty():
		var from: StringName = frontier.pop_back()
		for code: Key in keys:
			map.select(from)
			await _d.frames(1)
			await _d.press(code)
			var now := map.get_selected()
			if not seen.has(now):
				seen[now] = map.get_info_lines()
				frontier.append(now)
	var unreached: Array = targets.keys().filter(func(id: StringName) -> bool: return not seen.has(id))
	print("QA_M14 map (%s): %d targets, reached by keys %d, unreached %s" % [when, targets.size(), seen.size(), unreached])
	assert_array(unreached).override_failure_message("targets the arrows never reach").is_empty()
	var digits := RegEx.create_from_string("[0-9]")
	for id: StringName in seen:
		var text := "\n".join(seen[id])
		print("QA_M14 map (%s) %s: %s" % [when, id, text.replace("\n", " | ")])
		assert_bool(digits.search(text) == null).override_failure_message("a digit: " + text).is_true()
		if id in DISTRICTS:
			var district: MapDistrictData = null
			for each: MapDistrictData in (load("res://content/world/gravenholm_map.tres") as MapData).districts:
				if each.id == id:
					district = each
			var state := knowledge.holder_state(district)
			if state == MapKnowledge.UNKNOWN:
				for family: StringName in FAMILIES:
					assert_str(text).override_failure_message("unknown %s names %s" % [id, family]) \
							.not_contains(Factions.family_name(family))
	for id: StringName in DISTRICTS:
		assert_bool(seen.has(id)).override_failure_message("district %s missing" % id).is_true()
	assert_bool(seen.has(&"place_hq")).is_true()
	return seen


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
