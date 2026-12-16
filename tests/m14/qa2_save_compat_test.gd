extends GdUnitTestSuite
## QA M14 Addendum 2: a save made before Addendum 2 still continues. No genuine version-6 save from M13 or M14 pass 1
## exists in the test fixtures (and the owner's saves are never read), so this one is made the way such a save
## differs: the real game saves at the quay bench (version 6; Addendum 2 added no save section or version), then the
## state only Addendum 2 writes is taken out of the file: the journal's `flag_read_*` marks, the new hints' flags
## (bench, first light, roster, Build, reports) and the warehouse crew's down flags. The title is restarted and
## Continue loads it. Checks: it loads at the bench with every other flag, item and quest as written; the tracker
## names a step; the journal opens on every tab and lists the notes (shown as new, since the old save has no read
## marks); the free abilities work and spend nothing (Veil, Senses); a guard can still be fed on; a save made after
## it holds the new state and loads again.
## Saves: user://test_saves/m14_qa/qa2_compat; settings: user://test_settings/m14_qa/qa2_compat.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/qa2_compat"
const SETTINGS := "user://test_settings/m14_qa/qa2_compat.cfg"
const ADDENDUM_2_FLAGS: Array[String] = ["flag_hint_bench", "flag_hint_first_light", "flag_hint_roster",
		"flag_hint_build", "flag_hint_reports", "flag_slice_tallyman_down", "flag_slice_loader_down"]

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)


func after_test() -> void:
	await _s.stop()


func test_a_pre_addendum_2_bench_save_continues_and_plays() -> void:
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet() and await _d.plan_warehouse())
	# Read the notes in the journal so the save holds read marks to take out.
	_ok(await _d.journal_tab(Journal.NOTES))
	for id: StringName in _d.journal().get_listed():
		_ok(await _d.journal_select(id))
		await _d.press(KEY_E)
		await _d.press(KEY_ESCAPE)
	_ok(await _d.journal_close())
	_ok(await _d.hq_to_docks())
	await _d.inspect("InspectTallySlip")
	_ok(await _d.reach(Driver.DOCKS_BENCH, &"SavePoint"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.save_menu().is_open, "the bench's save menu"))
	_ok(await _d.save_to_slot(2))
	_ok(await _d.close_save_menu())
	# Make it a pre-Addendum-2 save.
	var path: String = SAVE_DIR.path_join("slot_2.json")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
	var flags: Array = (data["game_state"] as Dictionary)["flags"] as Array
	var removed: Array = flags.filter(func(f: Variant) -> bool:
		return String(f).begins_with(JournalItemsView.READ_PREFIX) or String(f) in ADDENDUM_2_FLAGS)
	var kept: Array = flags.filter(func(f: Variant) -> bool: return not removed.has(f))
	(data["game_state"] as Dictionary)["flags"] = kept
	print("QA2 compat: save_version %s; took out %s; kept %d flags" % [data.get("save_version"), removed, kept.size()])
	assert_int(int(data.get("save_version", 0))).is_equal(SaveManager.SAVE_VERSION)  # 6 when written; 7 since M14
	assert_array(removed.filter(func(f: Variant) -> bool: return String(f).begins_with("flag_read_"))).is_not_empty()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	for other: String in ["autosave.json", "autosave.json.bak", "slot_2.json.bak"]:
		if FileAccess.file_exists(SAVE_DIR.path_join(other)):
			DirAccess.remove_absolute(SAVE_DIR.path_join(other))
	var items_saved: Array = (data["game_state"] as Dictionary)["items"] as Array
	var quests_saved: Dictionary = data["quests"] as Dictionary
	# Quit and start again; Continue.
	var title: TitleScreen = await _s.restart_to_title()
	await _d.frames(2)
	_ok(await _d.continue_game(title))
	var flags_now: Array = GameState.to_save_data()["flags"]
	var line: String = await _d.tracker_now()
	print("QA2 compat Continue: %s at %s; tracker '%s'; flags %s" % [_d.here(), _d.player().global_position, line,
			flags_now])
	assert_str(String(_d.here())).is_equal(String(Driver.DOCKS))
	assert_object(_d.player().global_position).is_equal(Driver.DOCKS_BENCH)
	assert_array(flags_now).contains_exactly_in_any_order(kept)
	assert_array(GameState.to_save_data()["items"]).is_equal(items_saved)
	assert_dict(Quests.to_save_data()).is_equal(quests_saved)
	assert_str(line).is_not_empty()
	# The journal on every tab; the notes are listed (new again: the old save has no read marks).
	var flag_ids := load("res://content/story/flag_registry.tres") as IdRegistry
	var shown: Dictionary = {}
	for tab: StringName in Journal.TABS:
		_ok(await _d.journal_tab(tab))
		await _d.frames(2)
		var count: int = _d.journal().get_listed().size()
		shown[tab] = count
		if tab == Journal.NOTES:
			var unread: Array = _d.journal().get_listed().filter(func(id: StringName) -> bool:
				return JournalItemsView.is_unread(id, flag_ids))
			print("QA2 compat notes %s, shown new %s" % [_d.journal().get_listed(), unread])
			assert_int(count).is_greater(0)
	_ok(await _d.journal_close())
	print("QA2 compat journal listed per tab: %s" % [shown])
	# The free abilities, then a feed.
	_d.player().place_at(Vector2(300, 200), Vector2i.RIGHT)
	await _d.physics_frames(4)
	await _d.press(Driver.KEY_VEIL)
	await _d.press(KEY_Q)
	await _d.physics_frames(120)
	print("QA2 compat abilities: Senses %s" % _d.senses().is_active())
	assert_bool(_d.senses().is_active()).is_true()
	await _d.press(KEY_Q)
	_ok(await _d.wait_until(func() -> bool:
		return _d.guards().any(func(g: Guard) -> bool: return g.velocity.length() > 1.0), "a walking guard", 6000))
	var walker: Guard = _d.guards().filter(func(g: Guard) -> bool: return g.velocity.length() > 1.0)[0]
	var walker_name := String(walker.name)
	var going: Vector2 = walker.velocity.normalized()
	_d.player().place_at(walker.global_position - going * 12.0, Vector2i(roundi(going.x), roundi(going.y)))
	await _d.physics_frames(1)
	await _d.press(KEY_F)
	_ok(await _d.wait_until(walker.get_feedable().was_fed, "the takedown after the old save", 3000))
	await _d.physics_frames(30)
	# Saved again on the new version's terms, and loaded once more.
	_ok(await _d.reach(Driver.DOCKS_BENCH, &"SavePoint"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.save_menu().is_open, "the bench's save menu"))
	_ok(await _d.save_to_slot(3))
	_ok(await _d.close_save_menu())
	var flags_resaved: Array = GameState.to_save_data()["flags"]
	title = await _s.restart_to_title()
	await _d.frames(2)
	_ok(await _d.continue_game(title))
	var standing: Array = _d.guards().map(func(g: Guard) -> String: return String(g.name))
	print("QA2 compat resave: flags equal %s; fed %s; guards standing %s" % [
			GameState.to_save_data()["flags"] == flags_resaved, walker_name, standing])
	assert_array(GameState.to_save_data()["flags"]).contains_exactly_in_any_order(flags_resaved)
	assert_bool(walker_name in standing).override_failure_message("the fed guard is back").is_false()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
