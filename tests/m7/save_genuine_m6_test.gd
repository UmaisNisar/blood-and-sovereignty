extends GdUnitTestSuite
## Genuine version-1 saves (M7 "Done when" 6; plan D5): the three files the unchanged M6 build wrote
## (tests/m7/fixtures/m6_genuine_*.json, read-only) load through the real SaveManager.load_slot, from a copy
## in a test slot, with the game's own locations. Each migrates to version 2 and restores exactly the
## game_state section it holds, its checkpoint and its play time; every quest is inactive afterwards; and
## the next save writes the current version (2 in M7; 3 since M8, through 1 → 2 → 3: tests/m8/
## save_genuine_m7_test.gd checks the whole chain on these files) with a quests section and keeps the
## version-1 file as the backup. End to end: version 1 loaded, saved and loaded again gives the same state.
## One crash case shows the atomic save and the backup still hold with the current version
## (save_atomic_test.gd covers the rest).

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const QuestFixture := preload("res://tests/m7/fixtures/save_quest_fixture.gd")
const Status := SaveSlotSummary.Status
## [fixture, the slot it is copied to]; slot 0 is the autosave (SaveManager.AUTOSAVE_SLOT).
const GENUINE: Array[Array] = [
	["res://tests/m7/fixtures/m6_genuine_restart_slot_1.json", 1],
	["res://tests/m7/fixtures/m6_genuine_restart_autosave.json", 0],
	["res://tests/m7/fixtures/m6_genuine_rich_slot_2.json", 2],
]

var _h: Harness


func before_test() -> void:
	_h = Harness.new("m7_genuine")
	add_child(_h)
	# The genuine saves stand in the game's own study; the harness puts its registry back in close().
	SceneRouter.registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	Quests.registry = QuestFixture.registry()
	Quests.reset()


func after_test() -> void:
	_h.close()
	_h.free()


func _text(fixture: String) -> String:
	return FileAccess.get_file_as_string(fixture)


func _data(fixture: String) -> Dictionary:
	var data: Variant = JSON.parse_string(_text(fixture))
	assert_bool(data is Dictionary).append_failure_message(fixture).is_true()
	return data if data is Dictionary else {}


## GameState's section after a JSON round trip (numbers as floats), as text: comparable with a file's.
func _game_state_json() -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(GameState.to_save_data())))


## State the load must replace: a flag, an attitude, the night, and quests in every status.
func _set_other_state() -> void:
	GameState.set_flag(&"flag_test_before_load")
	GameState.set_attitude(&"char_demo_lamplighter", Attitude.HOSTILE)
	GameState.set_night(9)
	QuestFixture.fill(Quests.book(), GameState.world_view())
	assert_dict(Quests.to_save_data()).is_not_empty()


## The fixtures are what M6 wrote: version 1, no quests section, the study's rest checkpoint.
func test_the_fixtures_are_genuine_version_1_saves() -> void:
	for entry: Array in GENUINE:
		var data := _data(entry[0])
		assert_float(float(data["save_version"])).append_failure_message(entry[0]).is_equal(1.0)
		assert_bool(data.has("quests")).append_failure_message(entry[0]).is_false()
		assert_dict(data["checkpoint"]).append_failure_message(entry[0]) \
				.is_equal({"location_id": "loc_demo_study", "spawn_id": "rest"})


func test_each_genuine_save_loads_migrated_with_everything_it_holds() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		var data := _data(fixture)
		var game_state: Dictionary = data["game_state"]
		var playtime := int(data["playtime_seconds"])
		_h.write_text(_h.slot_path(slot), _text(fixture))
		GameState.reset()
		Quests.reset()
		_set_other_state()
		_h.loads.clear()

		var summary := SaveManager.get_summary(slot)
		assert_int(summary.status).append_failure_message(label).is_equal(Status.READY)
		assert_int(summary.save_version).append_failure_message(label).is_equal(1)
		assert_str(String(summary.location_id)).append_failure_message(label).is_equal("loc_demo_study")
		assert_int(summary.playtime_seconds).append_failure_message(label).is_equal(playtime)
		assert_int(summary.night).append_failure_message(label).is_equal(int(game_state["night"]))
		assert_int(summary.saved_at_unix).append_failure_message(label) \
				.is_equal(SaveEnvelope.parse_time(data["saved_at"]))
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		assert_array(_h.loads).append_failure_message(label).is_equal([[slot, OK]])

		# Every flag, attitude, choice, item, counter and the night, exactly as the file holds them.
		assert_str(_game_state_json()).append_failure_message(label).is_equal(JSON.stringify(game_state))
		assert_bool(GameState.has_flag(&"flag_test_before_load")).append_failure_message(label).is_false()
		# The checkpoint and the play time.
		var room := SceneRouter.current_location()
		assert_str(String(room.location_id)).append_failure_message(label).is_equal("loc_demo_study")
		assert_vector(_h.router_harness.player.global_position).append_failure_message(label) \
				.is_equal(room.get_spawn(&"rest").global_position)
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label) \
				.is_between(playtime, playtime + 1)
		# No quest in a version-1 save: everything that was started before the load is gone.
		assert_dict(Quests.to_save_data()).append_failure_message(label).is_empty()
		assert_array(Quests.book().quest_ids()).append_failure_message(label).is_empty()
		for quest_id: StringName in QuestFixture.ALL:
			assert_str(Quests.status(quest_id)).append_failure_message(label).is_equal(QuestStatus.INACTIVE)
		# Loading never writes: the slot still holds the genuine file, alone.
		assert_str(_h.read_text(_h.slot_path(slot))).append_failure_message(label).is_equal(_text(fixture))
		assert_bool(FileAccess.file_exists(_h.slot_path(slot) + SaveFile.BACKUP_SUFFIX)) \
				.append_failure_message(label).is_false()


## After a genuine save loads, the next save at the same checkpoint is the current version with a quests
## section and the same game_state; the genuine file becomes its backup, byte for byte.
func test_the_next_save_writes_the_current_version_and_keeps_the_version_1_file_as_the_backup() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		_h.write_text(_h.slot_path(slot), _text(fixture))
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)

		assert_int(SaveManager.save_checkpoint(slot, &"loc_demo_study", &"rest")).append_failure_message(label) \
				.is_equal(OK)

		var written := _h.read_json(_h.slot_path(slot))
		assert_float(float(written["save_version"])).append_failure_message(label) 				.is_equal(float(SaveManager.SAVE_VERSION))
		assert_dict(written["quests"]).append_failure_message(label).is_empty()
		assert_str(JSON.stringify(written["game_state"])).append_failure_message(label) \
				.is_equal(JSON.stringify(_data(fixture)["game_state"]))
		assert_dict(written["checkpoint"]).append_failure_message(label) \
				.is_equal({"location_id": "loc_demo_study", "spawn_id": "rest"})
		assert_str(_h.read_text(_h.slot_path(slot) + SaveFile.BACKUP_SUFFIX)).append_failure_message(label) \
				.is_equal(_text(fixture))
		var summary := SaveManager.get_summary(slot)
		assert_int(summary.status).append_failure_message(label).is_equal(Status.READY)
		assert_int(summary.save_version).append_failure_message(label).is_equal(SaveManager.SAVE_VERSION)


## Backward compatibility end to end: version 1 loaded, saved as the current version, everything reset, and loaded
## again gives the same GameState, quests, checkpoint and play time as the first load.
func test_a_genuine_save_loaded_saved_and_loaded_again_gives_the_same_state() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		_h.write_text(_h.slot_path(slot), _text(fixture))
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		var game_state := GameState.to_save_data()
		var quests := Quests.to_save_data()
		var playtime := SaveManager.get_playtime_seconds()
		assert_int(SaveManager.save_checkpoint(slot, &"loc_demo_study", &"rest")).append_failure_message(label) \
				.is_equal(OK)
		GameState.reset()
		_set_other_state()
		SaveManager._playtime = 99999.0
		assert_bool(await _h.travel(&"loc_demo_yard", &"from_street")).append_failure_message(label).is_true()

		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)

		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(game_state)
		assert_dict(Quests.to_save_data()).append_failure_message(label).is_equal(quests)
		assert_str(String(SceneRouter.current_location().location_id)).append_failure_message(label) \
				.is_equal("loc_demo_study")
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label) \
				.is_between(playtime, playtime + 2)


## The atomic save still holds at the current version: a crash before the new file is moved into place
## leaves the genuine version-1 save as the backup, offered and loaded; the next save goes through.
func test_a_crash_during_the_first_current_version_save_keeps_the_version_1_save() -> void:
	var fixture: String = GENUINE[2][0]
	_h.write_text(_h.slot_path(2), _text(fixture))
	assert_int(await _h.load_and_wait(2)).is_equal(OK)
	var game_state := GameState.to_save_data()
	SaveManager.save_file.crash_before = SaveFile.Step.MOVE_INTO_PLACE
	GameState.set_flag(&"flag_test_after_load")

	assert_int(SaveManager.save_checkpoint(2, &"loc_demo_study", &"rest")).is_equal(ERR_FILE_CANT_WRITE)

	SaveManager.save_file.crash_before = SaveFile.Step.NONE
	assert_bool(FileAccess.file_exists(_h.slot_path(2))).is_false()
	assert_str(_h.read_text(_h.slot_path(2) + SaveFile.BACKUP_SUFFIX)).is_equal(_text(fixture))
	var summary := SaveManager.get_summary(2)
	assert_int(summary.status).is_equal(Status.BACKUP)
	assert_int(summary.save_version).is_equal(1)
	GameState.reset()
	assert_int(await _h.load_and_wait(2)).is_equal(OK)
	assert_dict(GameState.to_save_data()).is_equal(game_state)

	GameState.set_flag(&"flag_test_after_load")
	assert_int(SaveManager.save_checkpoint(2, &"loc_demo_study", &"rest")).is_equal(OK)
	assert_float(float(_h.read_json(_h.slot_path(2))["save_version"])).is_equal(float(SaveManager.SAVE_VERSION))
	assert_bool(FileAccess.file_exists(_h.slot_path(2) + SaveFile.TEMP_SUFFIX)).is_false()
	assert_str(_h.read_text(_h.slot_path(2) + SaveFile.BACKUP_SUFFIX)).is_equal(_text(fixture))
	GameState.reset()
	assert_int(await _h.load_and_wait(2)).is_equal(OK)
	assert_bool(GameState.has_flag(&"flag_test_after_load")).is_true()
