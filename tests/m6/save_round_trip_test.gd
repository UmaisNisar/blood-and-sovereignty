extends GdUnitTestSuite
## SaveManager's round trip (M6 plan D1, D5, D10; "Done when" 1 and 4): every current manager (GameState:
## flags, counters, items, NPC attitudes, the choice record, the night) and the checkpoint survive a save,
## a reset and a load through the real SceneRouter. Also: the file's format, determinism, play time, the
## signals, ERR_BUSY, and a refused or abandoned trip. Real autoloads; fixture locations; instant fades.
## Version 2 (M7) adds the `quests` section; its round trip with quest state is tests/m7/save_quests_test.gd.
## Version 3 (M8) added `vitals` (Adrian's Blood); version 7 (M14) removed it again (tests/m14/blood_removal_test.gd).

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const ROOM_A := Harness.ROOM_A
const ROOM_B := Harness.ROOM_B

var _h: Harness


func before_test() -> void:
	_h = Harness.new("round_trip")
	add_child(_h)


func after_test() -> void:
	get_tree().paused = false
	_h.close()
	_h.free()


## One of everything GameState holds.
func _fill_game_state() -> void:
	GameState.set_night(3)
	GameState.set_flag(&"flag_test_letter_read")
	GameState.set_flag(&"flag_test_door_open")
	GameState.add_to_counter(&"counter_test_visits", 4)
	GameState.add_to_counter(&"counter_test_debt", -2)
	GameState.add_item(&"item_test_key")
	GameState.add_item(&"item_test_ledger")
	GameState.set_attitude(&"char_test_lamplighter", Attitude.FEARFUL)
	GameState.set_attitude(&"char_test_ferryman", Attitude.TRUSTING)
	GameState.record_choice(&"tag_test_threatened", &"dlg_test_yard")
	GameState.set_night(4)
	GameState.record_choice(&"tag_test_spared", &"")


func test_round_trip_restores_every_manager_and_the_checkpoint() -> void:
	assert_bool(await _h.travel(ROOM_A, &"start")).is_true()
	_fill_game_state()
	var expected := GameState.to_save_data()

	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"by_fire")).is_equal(OK)
	GameState.reset()
	assert_bool(await _h.travel(ROOM_B, &"start")).is_true()
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_dict(GameState.to_save_data()).is_equal(expected)
	assert_int(GameState.get_night()).is_equal(4)
	assert_str(GameState.get_attitude(&"char_test_lamplighter")).is_equal(Attitude.FEARFUL)
	assert_int(GameState.get_choices().size()).is_equal(2)
	var room := SceneRouter.current_location()
	assert_str(String(room.location_id)).is_equal(String(ROOM_A))
	var player := _h.router_harness.player
	assert_vector(player.global_position).is_equal(room.get_spawn(&"by_fire").global_position)
	assert_vector(Vector2(player.facing)).is_equal(Vector2(Vector2i.UP))
	assert_array(_h.loads).is_equal([[1, OK]])


## D5: when GameState changes during the load, the screen is already black and the old location is still
## the current one (so nothing visibly changes, and the new location is built from the loaded state).
func test_the_state_is_applied_while_the_screen_is_black_before_the_location_appears() -> void:
	assert_bool(await _h.travel(ROOM_B, &"start")).is_true()
	var old_room := SceneRouter.current_location()
	GameState.set_flag(&"flag_test_letter_read")
	assert_int(SaveManager.save_checkpoint(2, ROOM_A, &"start")).is_equal(OK)
	GameState.reset()
	assert_bool(_h.router_harness.fade.is_opaque()).is_false()
	# [screen opaque, old location still current, the flag is in]
	var seen: Array[Array] = []
	var record := func() -> void:
		seen.append([_h.router_harness.fade.is_opaque(), SceneRouter.current_location() == old_room,
				GameState.has_flag(&"flag_test_letter_read")])
	GameState.changed.connect(record)

	assert_int(await _h.load_and_wait(2)).is_equal(OK)
	GameState.changed.disconnect(record)

	assert_array(seen).is_equal([[true, true, true]])
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(ROOM_A))


func test_the_file_has_the_envelope_and_every_manager_s_section() -> void:
	_fill_game_state()
	SaveManager._playtime = 125.9
	assert_int(SaveManager.autosave(ROOM_A, &"by_fire")).is_equal(OK)

	var data := _h.read_json(_h.slot_path(SaveManager.AUTOSAVE_SLOT))
	assert_array(data.keys()).contains_exactly_in_any_order(
			["save_version", "game_version", "saved_at", "playtime_seconds", "checkpoint", "game_state", "quests",
			"headquarters", "roster", "night_cycle", "factions"])
	assert_float(data["save_version"]).is_equal(float(SaveManager.SAVE_VERSION))
	assert_str(data["game_version"]).is_equal(str(ProjectSettings.get_setting("application/config/version")))
	assert_float(data["playtime_seconds"]).is_equal(125.0)
	assert_dict(data["checkpoint"]).is_equal({"location_id": "loc_save_a", "spawn_id": "by_fire"})
	# Saved within the last minute, in UTC.
	var saved_at := SaveEnvelope.parse_time(data["saved_at"])
	assert_int(absi(saved_at - int(Time.get_unix_time_from_system()))).is_less(60)
	# The section is GameState's own, through JSON (numbers come back as floats).
	assert_str(JSON.stringify(data["game_state"])).is_equal(
			JSON.stringify(JSON.parse_string(JSON.stringify(GameState.to_save_data()))))
	# No quest started: the quests section is there, and empty (Quests', M7 plan D5).
	assert_dict(data["quests"]).is_empty()
	# The HQ, Headquarters' section (M9 plan D9): a new game's, through JSON. (night_cycle: NightCycle's.)
	assert_dict(data["headquarters"]).is_equal({"money": 30.0, "blood_reserve": 20.0, "notoriety": 0.0,
			"facilities": []})
	# The night number lives only in game_state (M6 plan D11).
	assert_bool((data["checkpoint"] as Dictionary).has("night")).is_false()
	assert_array(_h.saves).is_equal([[SaveManager.AUTOSAVE_SLOT, OK]])


func test_summary_reads_the_header_without_loading() -> void:
	_fill_game_state()
	SaveManager._playtime = 3725.2
	assert_int(SaveManager.save_checkpoint(3, ROOM_B, &"start")).is_equal(OK)
	GameState.reset()

	var summary := SaveManager.get_summary(3)

	assert_int(summary.status).is_equal(SaveSlotSummary.Status.READY)
	assert_int(summary.slot).is_equal(3)
	assert_str(String(summary.location_id)).is_equal(String(ROOM_B))
	assert_int(summary.playtime_seconds).is_equal(3725)
	assert_int(summary.night).is_equal(4)
	assert_int(summary.save_version).is_equal(SaveManager.SAVE_VERSION)
	assert_int(absi(summary.saved_at_unix - int(Time.get_unix_time_from_system()))).is_less(60)
	assert_bool(GameState.has_flag(&"flag_test_letter_read")).is_false()
	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.EMPTY)


## The same state always writes the same file, apart from saved_at and the play time.
func test_the_same_state_writes_the_same_file() -> void:
	_fill_game_state()
	SaveManager._playtime = 10.0
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	var first := _normalised(_h.read_text(_h.slot_path(1)))
	GameState.reset()
	_fill_game_state()
	SaveManager._playtime = 99999.0
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)

	assert_str(_normalised(_h.read_text(_h.slot_path(1)))).is_equal(first)
	assert_str(first).contains("\"flag_test_door_open\",\n\t\t\t\"flag_test_letter_read\"")


func _normalised(text: String) -> String:
	var regex := RegEx.create_from_string("\"(saved_at|playtime_seconds)\": [^,\\n]+")
	return regex.sub(text, "\"$1\": X", true)


func test_play_time_is_saved_in_whole_seconds_and_restored_on_load() -> void:
	SaveManager._playtime = 754.8
	assert_int(SaveManager.get_playtime_seconds()).is_equal(754)
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	SaveManager._playtime = 5.0

	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_int(SaveManager.get_playtime_seconds()).is_between(754, 756)


func test_play_time_counts_only_while_the_tree_is_not_paused() -> void:
	SaveManager._playtime = 0.0
	await get_tree().process_frame
	get_tree().paused = true
	var paused_at := SaveManager._playtime
	for frame: int in 5:
		await get_tree().process_frame
	assert_float(SaveManager._playtime).is_equal(paused_at)
	get_tree().paused = false
	for frame: int in 5:
		await get_tree().process_frame
	assert_float(SaveManager._playtime).is_greater(paused_at)


func test_save_finished_is_sent_once_with_the_result() -> void:
	assert_int(SaveManager.save_checkpoint(2, ROOM_A, &"start")).is_equal(OK)
	assert_int(SaveManager.save_checkpoint(2, ROOM_A, &"nowhere")).is_equal(ERR_INVALID_PARAMETER)
	assert_int(SaveManager.save_checkpoint(7, ROOM_A, &"start")).is_equal(ERR_INVALID_PARAMETER)

	assert_array(_h.saves).is_equal([[2, OK], [2, ERR_INVALID_PARAMETER], [7, ERR_INVALID_PARAMETER]])


func test_save_refuses_an_unknown_checkpoint_and_keeps_the_old_save() -> void:
	GameState.set_flag(&"flag_test_letter_read")
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	var before := _h.read_text(_h.slot_path(1))
	GameState.set_flag(&"flag_test_door_open")

	assert_int(SaveManager.save_checkpoint(1, &"loc_save_unknown", &"start")).is_equal(ERR_INVALID_PARAMETER)
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"no_such_spawn")).is_equal(ERR_INVALID_PARAMETER)
	assert_int(SaveManager.save_checkpoint(1, &"loc_save_no_scene", &"start")).is_equal(ERR_INVALID_PARAMETER)
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"")).is_equal(ERR_INVALID_PARAMETER)
	# Not ids: "../SpawnPoints/start" would reach a real spawn point through the NodePath without the check.
	var not_ids: Array[StringName] = [&"../SpawnPoints/start", &"start/..", &"Start", &"%start", &"a:b",
			&"start\\x", &"start.", &"a".repeat(65)]
	for spawn: StringName in not_ids:
		var error := SaveManager.save_checkpoint(1, ROOM_A, spawn)
		assert_int(error).append_failure_message(spawn).is_equal(ERR_INVALID_PARAMETER)
	for location: StringName in [&"loc_save_a/..", &"LOC_SAVE_A", &"loc save a", &"res://loc_save_a"]:
		var error := SaveManager.save_checkpoint(1, location, &"start")
		assert_int(error).append_failure_message(location).is_equal(ERR_INVALID_PARAMETER)

	assert_str(_h.read_text(_h.slot_path(1))).is_equal(before)


func test_load_finished_is_sent_once_with_the_error_for_a_refused_load() -> void:
	assert_int(SaveManager.load_slot(2)).is_equal(ERR_FILE_NOT_FOUND)
	assert_int(SaveManager.load_slot(9)).is_equal(ERR_INVALID_PARAMETER)

	assert_array(_h.loads).is_equal([[2, ERR_FILE_NOT_FOUND], [9, ERR_INVALID_PARAMETER]])
	assert_bool(SaveManager.is_busy()).is_false()


func test_saves_and_loads_are_busy_during_a_transition() -> void:
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	_h.saves.clear()
	SceneRouter.go_to(ROOM_B, &"start")
	assert_bool(SceneRouter.is_transitioning()).is_true()

	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(ERR_BUSY)
	assert_int(SaveManager.autosave(ROOM_A, &"start")).is_equal(ERR_BUSY)
	assert_int(SaveManager.load_slot(1)).is_equal(ERR_BUSY)

	assert_bool(await _h.wait_until(func() -> bool: return not SceneRouter.is_transitioning())).is_true()
	assert_array(_h.saves).is_empty()
	assert_array(_h.loads).is_empty()
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(ROOM_B))


func test_saves_and_loads_are_busy_during_a_load() -> void:
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	_h.saves.clear()

	assert_int(SaveManager.load_slot(1)).is_equal(OK)
	assert_bool(SaveManager.is_busy()).is_true()
	assert_int(SaveManager.save_checkpoint(2, ROOM_A, &"start")).is_equal(ERR_BUSY)
	assert_int(SaveManager.load_slot(1)).is_equal(ERR_BUSY)

	assert_bool(await _h.wait_until(func() -> bool: return not SaveManager.is_busy())).is_true()
	assert_array(_h.loads).is_equal([[1, OK]])
	assert_array(_h.saves).is_empty()
	assert_bool(FileAccess.file_exists(_h.slot_path(2))).is_false()


## SceneRouter.go_to() returns quietly when it refuses; SaveManager must notice, not report success.
func test_a_refused_trip_is_an_error_and_changes_nothing() -> void:
	GameState.set_flag(&"flag_test_letter_read")
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	GameState.reset()
	GameState.set_flag(&"flag_test_door_open")
	var before := GameState.to_save_data()
	SceneRouter.setup(null, null, null, null)  # Not set up: go_to() refuses with an error.
	var result: Array[Error] = []

	var load := func() -> void: result.append(SaveManager.load_slot(1))
	await assert_error(load).is_push_error("SceneRouter.go_to(loc_save_a): setup() has not been called.")

	assert_array(result).is_equal([ERR_CANT_RESOLVE])

	assert_dict(GameState.to_save_data()).is_equal(before)
	assert_array(_h.loads).is_equal([[1, ERR_CANT_RESOLVE]])
	assert_bool(SaveManager.is_busy()).is_false()


## A new SceneRouter.setup() (a new Main) mid-load abandons the trip without transition_finished.
func test_an_abandoned_trip_ends_the_load_with_an_error() -> void:
	GameState.set_flag(&"flag_test_letter_read")
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	GameState.reset()
	var before := GameState.to_save_data()

	assert_int(SaveManager.load_slot(1)).is_equal(OK)
	_h.attach_router()  # Before the fade-out ends, so the state was never applied.

	assert_bool(await _h.wait_until(func() -> bool: return not SaveManager.is_busy())).is_true()
	assert_array(_h.loads).is_equal([[1, ERR_CANT_RESOLVE]])
	assert_dict(GameState.to_save_data()).is_equal(before)
	# SaveManager is usable again.
	assert_int(await _h.load_and_wait(1)).is_equal(OK)
	assert_bool(GameState.has_flag(&"flag_test_letter_read")).is_true()


## The finishing transition must be this load's: here a new setup() abandons the load during its fade-in
## (after the state was applied) and a new trip to room B finishes instead. That is not a successful load.
func test_a_transition_that_is_not_the_load_s_does_not_finish_it_as_ok() -> void:
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	SceneRouter.fade_in_seconds = 5.0  # Long enough to step in while the load fades in.

	assert_int(SaveManager.load_slot(1)).is_equal(OK)
	var arrived := func() -> bool:
		var room := SceneRouter.current_location()
		return room != null and room.location_id == ROOM_A
	assert_bool(await _h.wait_until(arrived)).is_true()
	assert_bool(SaveManager.is_busy()).is_true()
	_h.attach_router()  # A new Main: the load's trip is abandoned (and fades are instant again).
	SceneRouter.go_to(ROOM_B, &"start")

	assert_bool(await _h.wait_until(func() -> bool: return not SaveManager.is_busy())).is_true()
	assert_array(_h.loads).is_equal([[1, ERR_CANT_RESOLVE]])
	assert_bool(await _h.wait_until(func() -> bool: return not SceneRouter.is_transitioning())).is_true()
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(ROOM_B))


## A manager missing from the tree: saving writes nothing and loading changes nothing (ERR_UNCONFIGURED).
func test_a_missing_manager_is_unconfigured_for_save_and_load() -> void:
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	var before := _h.read_text(_h.slot_path(1))
	_h.saves.clear()
	var manager := get_tree().root.get_node(^"GameState")
	manager.name = "GameStateMovedByTest"
	var save_error := SaveManager.save_checkpoint(1, ROOM_A, &"start")
	var load_error := SaveManager.load_slot(1)
	manager.name = "GameState"

	assert_int(save_error).is_equal(ERR_UNCONFIGURED)
	assert_int(load_error).is_equal(ERR_UNCONFIGURED)
	assert_array(_h.saves).is_equal([[1, ERR_UNCONFIGURED]])
	assert_array(_h.loads).is_equal([[1, ERR_UNCONFIGURED]])
	assert_str(_h.read_text(_h.slot_path(1))).is_equal(before)
	assert_bool(SceneRouter.is_transitioning()).is_false()
