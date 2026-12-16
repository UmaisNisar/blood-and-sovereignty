extends GdUnitTestSuite
## Genuine version-2 saves (M8 plan D9): the four files the unchanged M7 build wrote
## (tests/m8/fixtures/m7_genuine_*.json, read-only) load through the real SaveManager.load_slot, from a copy
## in a test slot, with the game's own locations and quest registry. Each migrates to version 3 and restores
## exactly the game_state and quests sections it holds (every flag, attitude, choice, item, the night, and
## the quest's status, objectives, approach and outcome), its checkpoint and its play time, with a new
## game's Blood (100); the next save writes version 3 (4 since M9) and keeps the version-2 file as the
## backup, byte for byte. The genuine M6 files (tests/m7/fixtures/m6_genuine_*.json) still load, through
## 1 → 2 → 3 (→ 4 since M9; tests/m9/save_genuine_m8_test.gd checks the M9 sections on all of them).
## M14 (version 7): Adrian's Blood is gone, so the migrated saves end without `vitals` and the Blood checks went.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const Status := SaveSlotSummary.Status
const STUDY := {"location_id": "loc_demo_study", "spawn_id": "rest"}
const QUEST := &"quest_demo_broken_seal"
## [fixture, the slot it is copied to]; slot 0 is the autosave (SaveManager.AUTOSAVE_SLOT).
const GENUINE: Array[Array] = [
	["res://tests/m8/fixtures/m7_genuine_midquest_slot_1.json", 1],
	["res://tests/m8/fixtures/m7_genuine_midquest_autosave.json", 0],
	["res://tests/m8/fixtures/m7_genuine_completed_slot_2.json", 2],
	["res://tests/m8/fixtures/m7_genuine_failed_slot_3.json", 3],
]
const GENUINE_M6: Array[Array] = [
	["res://tests/m7/fixtures/m6_genuine_restart_slot_1.json", 1],
	["res://tests/m7/fixtures/m6_genuine_restart_autosave.json", 0],
	["res://tests/m7/fixtures/m6_genuine_rich_slot_2.json", 2],
]

var _h: Harness


func before_test() -> void:
	_h = Harness.new("m8_genuine")
	add_child(_h)
	# The genuine saves stand in the game's own study with the game's quest; close() puts both back.
	SceneRouter.registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	Quests.registry = load(QuestRegistry.PATH) as QuestRegistry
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


## `value` after a JSON round trip (numbers as floats, ids as Strings), as text: comparable with a file's.
static func _json(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)))


## State the load must replace: a flag, an attitude, the night, the quest in another status.
func _set_other_state(file_quest_status: String) -> void:
	GameState.set_flag(&"flag_test_before_load")
	GameState.set_attitude(&"char_demo_lamplighter", Attitude.HOSTILE)
	GameState.set_night(9)
	if file_quest_status != "active":
		Quests.book().start(QUEST, GameState.world_view())


## The fixtures are what M7 wrote: version 2, a quests section and no vitals, the study's rest checkpoint.
func test_the_fixtures_are_genuine_version_2_saves() -> void:
	var statuses: Array[String] = []
	for entry: Array in GENUINE:
		var data := _data(entry[0])
		assert_float(float(data["save_version"])).append_failure_message(entry[0]).is_equal(2.0)
		assert_bool(data["quests"] is Dictionary).append_failure_message(entry[0]).is_true()
		assert_bool(data.has("vitals")).append_failure_message(entry[0]).is_false()
		assert_dict(data["checkpoint"]).append_failure_message(entry[0]).is_equal(STUDY)
		statuses.append(str((data["quests"] as Dictionary)[String(QUEST)]["status"]))
	# Between them: a quest mid-way (twice: slot and autosave), completed and failed.
	assert_array(statuses).is_equal(["active", "active", "completed", "failed"])


func test_each_genuine_save_loads_migrated_with_everything_it_holds() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		var data := _data(fixture)
		var game_state: Dictionary = data["game_state"]
		var quest: Dictionary = (data["quests"] as Dictionary)[String(QUEST)]
		var playtime := int(data["playtime_seconds"])
		_h.write_text(_h.slot_path(slot), _text(fixture))
		GameState.reset()
		_set_other_state(quest["status"])
		_h.loads.clear()

		var summary := SaveManager.get_summary(slot)
		assert_int(summary.status).append_failure_message(label).is_equal(Status.READY)
		assert_int(summary.save_version).append_failure_message(label).is_equal(2)
		assert_int(summary.playtime_seconds).append_failure_message(label).is_equal(playtime)
		assert_int(summary.saved_at_unix).append_failure_message(label) \
				.is_equal(SaveEnvelope.parse_time(data["saved_at"]))
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		assert_array(_h.loads).append_failure_message(label).is_equal([[slot, OK]])

		# Every flag, attitude, choice, item, counter and the night, exactly as the file holds them.
		assert_str(_json(GameState.to_save_data())).append_failure_message(label).is_equal(JSON.stringify(game_state))
		for flag: String in game_state["flags"]:
			assert_bool(GameState.has_flag(StringName(flag))).append_failure_message(label + " " + flag).is_true()
		for item: String in game_state["items"]:
			assert_bool(GameState.has_item(StringName(item))).append_failure_message(label + " " + item).is_true()
		for character: String in game_state["attitudes"]:
			assert_str(String(GameState.get_attitude(StringName(character)))).append_failure_message(label) \
					.is_equal(game_state["attitudes"][character])
		assert_int(GameState.get_choices().size()).append_failure_message(label) \
				.is_equal((game_state["choices"] as Array).size())
		assert_int(GameState.get_night()).append_failure_message(label).is_equal(int(game_state["night"]))
		assert_bool(GameState.has_flag(&"flag_test_before_load")).append_failure_message(label).is_false()
		# The quest record: status, objectives, approach and outcome.
		assert_str(_json(Quests.to_save_data())).append_failure_message(label).is_equal(JSON.stringify(data["quests"]))
		assert_str(String(Quests.status(QUEST))).append_failure_message(label).is_equal(quest["status"])
		assert_str(String(Quests.approach(QUEST))).append_failure_message(label).is_equal(quest["approach"])
		assert_str(String(Quests.outcome(QUEST))).append_failure_message(label).is_equal(quest["outcome"])
		for objective: String in quest["objectives"]:
			assert_bool(Quests.is_objective_done(QUEST, StringName(objective))).append_failure_message(label).is_true()
		# The checkpoint and the play time.
		var room := SceneRouter.current_location()
		assert_str(String(room.location_id)).append_failure_message(label).is_equal("loc_demo_study")
		assert_vector(_h.router_harness.player.global_position).append_failure_message(label) \
				.is_equal(room.get_spawn(&"rest").global_position)
		assert_dict(SaveManager.get_last_checkpoint()).append_failure_message(label) \
				.is_equal({"location_id": &"loc_demo_study", "spawn_id": &"rest"})
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label).is_between(playtime, playtime + 1)
		# Loading never writes: the slot still holds the genuine file, alone.
		assert_str(_h.read_text(_h.slot_path(slot))).append_failure_message(label).is_equal(_text(fixture))
		assert_bool(FileAccess.file_exists(_h.slot_path(slot) + SaveFile.BACKUP_SUFFIX)) \
				.append_failure_message(label).is_false()


## After a genuine save loads, the next save at the same checkpoint is the current version (3 in M8, 4 since
## M9; 7 since M14, without vitals) with the same game_state and quests; the genuine file becomes its backup, byte
## for byte.
func test_the_next_save_writes_the_current_version_and_keeps_the_version_2_file_as_the_backup() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		var data := _data(fixture)
		_h.write_text(_h.slot_path(slot), _text(fixture))
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)

		assert_int(SaveManager.save_checkpoint(slot, &"loc_demo_study", &"rest")).append_failure_message(label) \
				.is_equal(OK)

		var written := _h.read_json(_h.slot_path(slot))
		assert_float(float(written["save_version"])).append_failure_message(label).is_equal(7.0)
		assert_bool(written.has("vitals")).append_failure_message(label).is_false()
		assert_str(JSON.stringify(written["game_state"])).append_failure_message(label) \
				.is_equal(JSON.stringify(data["game_state"]))
		assert_str(JSON.stringify(written["quests"])).append_failure_message(label) \
				.is_equal(JSON.stringify(data["quests"]))
		assert_dict(written["checkpoint"]).append_failure_message(label).is_equal(STUDY)
		assert_array(Array(FileAccess.get_file_as_bytes(_h.slot_path(slot) + SaveFile.BACKUP_SUFFIX))) \
				.append_failure_message(label).is_equal(Array(FileAccess.get_file_as_bytes(fixture)))
		var summary := SaveManager.get_summary(slot)
		assert_int(summary.status).append_failure_message(label).is_equal(Status.READY)
		assert_int(summary.save_version).append_failure_message(label).is_equal(7)


## End to end: version 2 loaded, saved as the current version, everything reset, and loaded again gives the
## same story state, quests and checkpoint.
func test_a_genuine_save_loaded_saved_and_loaded_again_gives_the_same_state() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		_h.write_text(_h.slot_path(slot), _text(fixture))
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		var game_state := GameState.to_save_data()
		var quests := Quests.to_save_data()
		assert_int(SaveManager.save_checkpoint(slot, &"loc_demo_study", &"rest")).append_failure_message(label) \
				.is_equal(OK)
		GameState.reset()
		assert_bool(await _h.travel(&"loc_demo_yard", &"from_street")).append_failure_message(label).is_true()

		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)

		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(game_state)
		assert_dict(Quests.to_save_data()).append_failure_message(label).is_equal(quests)
		assert_str(String(SceneRouter.current_location().location_id)).append_failure_message(label) \
				.is_equal("loc_demo_study")


## The genuine M6 files go through the whole chain, 1 → 2 → 3 (→ 4 since M9, → 5 since M10, → 6 since M11, → 7
## since M14): the pure migration adds exactly an empty quests section (and M9's new HQ and opening night, M10's
## empty roster, M11's empty factions; M8's Blood is added and then dropped by M14's step), and the real load
## restores their game_state with no quest.
func test_the_genuine_version_1_saves_still_load_through_the_whole_chain() -> void:
	for entry: Array in GENUINE_M6:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		var data := _data(fixture)
		var expected := data.duplicate(true)
		expected["save_version"] = 7
		expected["quests"] = {}
		expected["headquarters"] = {"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []}
		expected["night_cycle"] = {"phase": "night", "clock": {"running": false, "seconds_left": 480},
				"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}}
		expected["roster"] = {}
		expected["factions"] = {}
		assert_dict(SaveManager.migrations.migrate(data, 1)).append_failure_message(label).is_equal(expected)
		assert_str(SaveManager.migrations.failure).append_failure_message(label).is_empty()

		_h.write_text(_h.slot_path(slot), _text(fixture))
		GameState.reset()
		_set_other_state("")
		assert_int(SaveManager.get_summary(slot).status).append_failure_message(label).is_equal(Status.READY)
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)

		assert_str(_json(GameState.to_save_data())).append_failure_message(label) \
				.is_equal(JSON.stringify(data["game_state"]))
		assert_dict(Quests.to_save_data()).append_failure_message(label).is_empty()
		assert_str(String(SceneRouter.current_location().location_id)).append_failure_message(label) \
				.is_equal("loc_demo_study")
