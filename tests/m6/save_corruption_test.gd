extends GdUnitTestSuite
## Damaged, hostile and newer save files (M6 plan D3): each case is written as slot 1 with no backup, then
## the summary's status, load_slot()'s error and load_finished are checked, and so is that nothing changed:
## GameState, Quests, the HQ (Headquarters; until M14 Adrian's Blood, which version 7 removed), the play time,
## the location, and no transition started. Real autoloads; fixture locations. A bad entry inside the quests
## section (version 2) is tests/m7/save_quests_test.gd.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const ROOM_A := Harness.ROOM_A
const ROOM_B := Harness.ROOM_B
const Status := SaveSlotSummary.Status

var _h: Harness


func before_test() -> void:
	_h = Harness.new("corruption")
	add_child(_h)


func after_test() -> void:
	_h.close()
	_h.free()


## A valid file's text with `change` applied to its envelope (set a key; a value of null removes it).
func _edited(change: Dictionary) -> String:
	var data := _h.envelope(ROOM_A, &"start")
	for key: String in change:
		if typeof(change[key]) == TYPE_NIL:
			data.erase(key)
		else:
			data[key] = change[key]
	return JSON.stringify(data, "\t")


func _checkpoint(location_id: Variant, spawn_id: Variant) -> Dictionary:
	return {"location_id": location_id, "spawn_id": spawn_id}


## [name, file bytes, expected status, expected load error]
func _cases() -> Array[Array]:
	var valid := _edited({})
	var oversized := valid + " ".repeat(SaveManager.MAX_FILE_BYTES + 1 - valid.to_utf8_buffer().size())
	var not_utf8 := valid.to_utf8_buffer()
	var at := valid.find("0.1.0")
	not_utf8[at] = 0xFF
	not_utf8[at + 1] = 0xFE
	var corrupt := [Status.DAMAGED, ERR_FILE_CORRUPT]
	var invalid := [Status.DAMAGED, ERR_INVALID_DATA]
	var too_new := [Status.TOO_NEW, ERR_UNAVAILABLE]
	var table: Array[Array] = [
		["empty file", PackedByteArray()] + corrupt,
		["truncated JSON", valid.left(floori(valid.length() / 2.0)).to_utf8_buffer()] + corrupt,
		["JSON list", "[1, 2, 3]".to_utf8_buffer()] + corrupt,
		["JSON string", "\"save\"".to_utf8_buffer()] + corrupt,
		["JSON null", "null".to_utf8_buffer()] + corrupt,
		["oversized", oversized.to_utf8_buffer()] + corrupt,
		["not UTF-8", not_utf8] + corrupt,
		["NUL byte", valid.to_utf8_buffer() + PackedByteArray([0])] + corrupt,
		["save_version missing", _edited({"save_version": null}).to_utf8_buffer()] + corrupt,
		["save_version 0", _edited({"save_version": 0}).to_utf8_buffer()] + corrupt,
		["save_version negative", _edited({"save_version": -1}).to_utf8_buffer()] + corrupt,
		["save_version float", _edited({"save_version": 1.5}).to_utf8_buffer()] + corrupt,
		["save_version string", _edited({"save_version": "1"}).to_utf8_buffer()] + corrupt,
		["save_version bool", _edited({"save_version": true}).to_utf8_buffer()] + corrupt,
		["save_version huge", _edited({"save_version": 1e300}).to_utf8_buffer()] + corrupt,
		["save_version above current", _edited({"save_version": SaveManager.SAVE_VERSION + 1}).to_utf8_buffer()]
				+ too_new,
		["game_version number", _edited({"game_version": 1}).to_utf8_buffer()] + corrupt,
		["game_version missing", _edited({"game_version": null}).to_utf8_buffer()] + corrupt,
		["saved_at number", _edited({"saved_at": 1793600000}).to_utf8_buffer()] + corrupt,
		["saved_at other format", _edited({"saved_at": "02/11/2026 21:14"}).to_utf8_buffer()] + corrupt,
		["saved_at no zone", _edited({"saved_at": "2026-11-02T21:14:00"}).to_utf8_buffer()] + corrupt,
		["saved_at month 13", _edited({"saved_at": "2026-13-02T21:14:00Z"}).to_utf8_buffer()] + corrupt,
		["playtime string", _edited({"playtime_seconds": "61"}).to_utf8_buffer()] + corrupt,
		["playtime negative", _edited({"playtime_seconds": -1}).to_utf8_buffer()] + corrupt,
		["playtime fraction", _edited({"playtime_seconds": 1.5}).to_utf8_buffer()] + corrupt,
		["checkpoint string", _edited({"checkpoint": "loc_save_a"}).to_utf8_buffer()] + corrupt,
		["checkpoint missing", _edited({"checkpoint": null}).to_utf8_buffer()] + corrupt,
		["location_id number", _edited({"checkpoint": _checkpoint(3, "start")}).to_utf8_buffer()] + corrupt,
		["spawn_id empty", _edited({"checkpoint": _checkpoint("loc_save_a", "")}).to_utf8_buffer()] + corrupt,
		["spawn_id missing", _edited({"checkpoint": {"location_id": "loc_save_a"}}).to_utf8_buffer()] + corrupt,
		["game_state missing", _edited({"game_state": null}).to_utf8_buffer()] + corrupt,
		["game_state list", _edited({"game_state": []}).to_utf8_buffer()] + corrupt,
		["quests missing", _edited({"quests": null}).to_utf8_buffer()] + corrupt,
		["quests list", _edited({"quests": []}).to_utf8_buffer()] + corrupt,
		["quests string", _edited({"quests": "none"}).to_utf8_buffer()] + corrupt,
		# M14: `vitals` is no longer a section (version 7); the same three shapes for a section that still is.
		["headquarters missing", _edited({"headquarters": null}).to_utf8_buffer()] + corrupt,
		["headquarters list", _edited({"headquarters": [30]}).to_utf8_buffer()] + corrupt,
		["headquarters number", _edited({"headquarters": 30}).to_utf8_buffer()] + corrupt,
		["unknown location", _edited({"checkpoint": _checkpoint("loc_save_gone", "start")}).to_utf8_buffer()]
				+ invalid,
		["location without a scene", _edited({"checkpoint": _checkpoint("loc_save_no_scene", "start")})
				.to_utf8_buffer()] + invalid,
		["unknown spawn", _edited({"checkpoint": _checkpoint("loc_save_a", "gone")}).to_utf8_buffer()] + invalid,
	]
	# Ids are a-z, 0-9 and _ (damage otherwise). "../SpawnPoints/start" and "./start" reach a real spawn point
	# through a NodePath, so without the check they would load.
	for spawn: String in ["../SpawnPoints/start", "start/..", "./start", "start\\x", "%start", "a:b", "Start",
			"start ", "start.", "stärt", "a".repeat(65)]:
		table.append(["spawn_id '%s'" % spawn,
				_edited({"checkpoint": _checkpoint("loc_save_a", spawn)}).to_utf8_buffer()] + corrupt)
	for location: String in ["loc_save_a/..", "../loc_save_a", "LOC_SAVE_A", "res://loc_save_a", "loc_save_a\\"]:
		table.append(["location_id '%s'" % location,
				_edited({"checkpoint": _checkpoint(location, "start")}).to_utf8_buffer()] + corrupt)
	return table


func test_every_damaged_or_newer_file_is_refused_and_changes_nothing() -> void:
	assert_bool(await _h.travel(ROOM_B, &"start")).is_true()
	GameState.set_flag(&"flag_test_current")
	GameState.set_attitude(&"char_test_lamplighter", Attitude.HOSTILE)
	GameState.set_night(6)
	Headquarters.set_money(37)
	var hq_before := Headquarters.to_save_data()
	var before := GameState.to_save_data()
	var quests_before := Quests.to_save_data()
	var room := SceneRouter.current_location()
	for case: Array in _cases():
		var label := "case '%s'" % case[0]
		_h.loads.clear()
		_h.write_bytes(_h.slot_path(1), case[1])
		SaveManager._playtime = 42.0

		var summary := SaveManager.get_summary(1)
		assert_int(summary.status).append_failure_message(label).is_equal(case[2])
		assert_int(SaveManager.load_slot(1)).append_failure_message(label).is_equal(case[3])

		assert_array(_h.loads).append_failure_message(label).is_equal([[1, case[3]]])
		assert_bool(SceneRouter.is_transitioning()).append_failure_message(label).is_false()
		assert_bool(SaveManager.is_busy()).append_failure_message(label).is_false()
		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(before)
		assert_dict(Quests.to_save_data()).append_failure_message(label).is_equal(quests_before)
		assert_dict(Headquarters.to_save_data()).append_failure_message(label).is_equal(hq_before)
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label).is_equal(42)
		assert_object(SceneRouter.current_location()).append_failure_message(label).is_same(room)


func test_a_newer_save_reports_its_version() -> void:
	_h.write_text(_h.slot_path(2), _edited({"save_version": SaveManager.SAVE_VERSION + 1}))  # 7 until M14

	var summary := SaveManager.get_summary(2)

	assert_int(summary.status).is_equal(Status.TOO_NEW)
	assert_int(summary.save_version).is_equal(SaveManager.SAVE_VERSION + 1)


func test_unknown_extra_keys_are_ignored() -> void:
	GameState.set_flag(&"flag_test_saved")
	# (Until M7 this used "quests", and until M11 "factions"; both are sections now, so "finale" stands in for a
	# future one.)
	var text := _edited({"finale": {"family_test": {"standing": "hostile"}}, "modded": [1, 2],
			"chapter": "act_9"})
	var data: Dictionary = JSON.parse_string(text)
	(data["checkpoint"] as Dictionary)["chapter"] = "act_2"
	_h.write_text(_h.slot_path(1), JSON.stringify(data))
	GameState.reset()

	assert_int(SaveManager.get_summary(1).status).is_equal(Status.READY)
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_bool(GameState.has_flag(&"flag_test_saved")).is_true()
	assert_array(_h.loads).is_equal([[1, OK]])


## Some editors save UTF-8 with a byte-order mark; the file is still a save.
func test_a_byte_order_mark_is_accepted() -> void:
	var bytes := PackedByteArray([0xEF, 0xBB, 0xBF]) + _edited({}).to_utf8_buffer()
	_h.write_bytes(_h.slot_path(1), bytes)

	assert_int(SaveManager.get_summary(1).status).is_equal(Status.READY)


## Bad entries inside game_state are GameState's to skip (M5 behaviour, D3); the rest of the save loads.
func test_a_bad_entry_inside_game_state_is_skipped_and_the_rest_loads() -> void:
	var section := {"flags": ["flag_test_good", 5], "night": 2}
	_h.write_text(_h.slot_path(1), _edited({"game_state": section}))

	assert_int(SaveManager.get_summary(1).status).is_equal(Status.READY)
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_bool(GameState.has_flag(&"flag_test_good")).is_true()
	assert_int(GameState.get_night()).is_equal(2)


## A summary of a slot number that doesn't exist is EMPTY, with an error.
func test_summary_of_a_slot_that_doesnt_exist_is_empty() -> void:
	var result: Array[SaveSlotSummary] = []
	await assert_error(func() -> void: result.append(SaveManager.get_summary(4))) \
			.is_push_error("SaveManager.get_summary(4): not a save slot.")
	assert_int(result[0].status).is_equal(Status.EMPTY)
