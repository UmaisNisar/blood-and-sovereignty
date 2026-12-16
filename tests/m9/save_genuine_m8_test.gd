extends GdUnitTestSuite
## Genuine version-3 saves (M9 plan D13): the four files the unchanged M8 build wrote
## (tests/m9/fixtures/m8_genuine_*.json, read-only) load through the real SaveManager.load_slot, from a copy
## in a test slot, with the game's own locations and quest registry. Each migrates to version 4 and restores
## exactly the game_state, quests and vitals sections it holds (Blood 80 in the mid-quest pair), its
## checkpoint and its play time, with a new game's HQ and the opening night; the next save writes version 4
## and keeps the version-3 file as the backup, byte for byte, and loading that save gives the same state.
## The genuine M6 and M7 files still load through the whole chain, 1 → 2 → 3 → 4 and 2 → 3 → 4.
## The night_cycle section goes through the real NightCycle (agent C2's).
## M14 (version 7): Adrian's Blood is gone; the fixtures still hold `vitals` (checked as files), and the migrated
## saves end without it.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const Status := SaveSlotSummary.Status
const STUDY := {"location_id": "loc_demo_study", "spawn_id": "rest"}
const NEW_HQ := {"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []}
## As the whole chain writes it since M10 (4 → 5 adds the plan's assignee, "your contacts").
const OPENING_NIGHT := {"phase": "night", "clock": {"running": false, "seconds_left": 480},
		"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}}
## [fixture, the slot it is copied to]; slot 0 is the autosave (SaveManager.AUTOSAVE_SLOT).
const GENUINE: Array[Array] = [
	["res://tests/m9/fixtures/m8_genuine_midquest_slot_1.json", 1],
	["res://tests/m9/fixtures/m8_genuine_midquest_autosave.json", 0],
	["res://tests/m9/fixtures/m8_genuine_completed_slot_2.json", 2],
	["res://tests/m9/fixtures/m8_genuine_failed_slot_3.json", 3],
]
## [fixture, slot, its save_version].
const OLDER: Array[Array] = [
	["res://tests/m7/fixtures/m6_genuine_restart_slot_1.json", 1, 1],
	["res://tests/m7/fixtures/m6_genuine_restart_autosave.json", 0, 1],
	["res://tests/m7/fixtures/m6_genuine_rich_slot_2.json", 2, 1],
	["res://tests/m8/fixtures/m7_genuine_midquest_slot_1.json", 1, 2],
	["res://tests/m8/fixtures/m7_genuine_midquest_autosave.json", 0, 2],
	["res://tests/m8/fixtures/m7_genuine_completed_slot_2.json", 2, 2],
	["res://tests/m8/fixtures/m7_genuine_failed_slot_3.json", 3, 2],
]

var _h: Harness


func before_test() -> void:
	_h = Harness.new("m9_genuine")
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


## `value` after a JSON round trip (numbers as floats, ids as Strings, keys sorted), as text.
static func _json(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)))


## State the load must replace: a flag, the night, a different HQ.
func _set_other_state() -> void:
	GameState.set_flag(&"flag_test_before_load")
	GameState.set_night(9)
	Headquarters.set_money(3)
	Headquarters.set_notoriety(50)


## The fixtures are what M8 wrote: version 3, with vitals and neither M9 section, at the study's rest.
func test_the_fixtures_are_genuine_version_3_saves() -> void:
	var found: Array[Array] = []
	for entry: Array in GENUINE:
		var data := _data(entry[0])
		assert_float(float(data["save_version"])).append_failure_message(entry[0]).is_equal(3.0)
		assert_bool(data.has("headquarters") or data.has("night_cycle")).append_failure_message(entry[0]).is_false()
		assert_dict(data["checkpoint"]).append_failure_message(entry[0]).is_equal(STUDY)
		found.append([str(data["quests"]["quest_demo_broken_seal"]["status"]), int(data["vitals"]["blood"])])
	assert_array(found).is_equal([["active", 80], ["active", 80], ["completed", 100], ["failed", 100]])


func test_each_genuine_save_loads_migrated_with_everything_it_holds() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		var data := _data(fixture)
		var playtime := int(data["playtime_seconds"])
		_h.write_text(_h.slot_path(slot), _text(fixture))
		GameState.reset()
		_set_other_state()
		_h.loads.clear()

		var summary := SaveManager.get_summary(slot)
		assert_int(summary.status).append_failure_message(label).is_equal(Status.READY)
		assert_int(summary.save_version).append_failure_message(label).is_equal(3)
		assert_int(summary.playtime_seconds).append_failure_message(label).is_equal(playtime)
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		assert_array(_h.loads).append_failure_message(label).is_equal([[slot, OK]])

		# Every section the file holds, exactly; the HQ and the night are a new game's opening night.
		assert_str(_json(GameState.to_save_data())).append_failure_message(label).is_equal(_json(data["game_state"]))
		assert_bool(GameState.has_flag(&"flag_test_before_load")).append_failure_message(label).is_false()
		assert_str(_json(Quests.to_save_data())).append_failure_message(label).is_equal(_json(data["quests"]))
		assert_dict(Headquarters.to_save_data()).append_failure_message(label).is_equal(NEW_HQ)
		assert_str(_json(NightCycle.to_save_data())).append_failure_message(label).is_equal(_json(OPENING_NIGHT))
		# The checkpoint and the play time; loading never writes.
		var room := SceneRouter.current_location()
		assert_str(String(room.location_id)).append_failure_message(label).is_equal("loc_demo_study")
		assert_vector(_h.router_harness.player.global_position).append_failure_message(label) \
				.is_equal(room.get_spawn(&"rest").global_position)
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label).is_between(playtime, playtime + 1)
		assert_str(_h.read_text(_h.slot_path(slot))).append_failure_message(label).is_equal(_text(fixture))
		assert_bool(FileAccess.file_exists(_h.slot_path(slot) + SaveFile.BACKUP_SUFFIX)) \
				.append_failure_message(label).is_false()


## The next save is version 4 with both new sections and the file's other sections unchanged; the genuine
## file becomes its backup, byte for byte; and that save, after a reset, loads to the same state.
func test_the_next_save_writes_version_4_keeps_the_version_3_backup_and_loads_back() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		var data := _data(fixture)
		_h.write_text(_h.slot_path(slot), _text(fixture))
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		Headquarters.change_money(-5)

		assert_int(SaveManager.save_checkpoint(slot, &"loc_demo_study", &"rest")).append_failure_message(label) \
				.is_equal(OK)

		var written := _h.read_json(_h.slot_path(slot))
		assert_float(float(written["save_version"])).append_failure_message(label).is_equal(7.0)
		assert_bool(written.has("vitals")).append_failure_message(label).is_false()
		for key: String in ["game_state", "quests", "checkpoint"]:
			assert_str(_json(written[key])).append_failure_message(label + " " + key).is_equal(_json(data[key]))
		assert_str(_json(written["headquarters"])).append_failure_message(label) \
				.is_equal(_json({"money": 25, "blood_reserve": 20, "notoriety": 0, "facilities": []}))
		assert_str(_json(written["night_cycle"])).append_failure_message(label).is_equal(_json(OPENING_NIGHT))
		assert_array(Array(FileAccess.get_file_as_bytes(_h.slot_path(slot) + SaveFile.BACKUP_SUFFIX))) \
				.append_failure_message(label).is_equal(Array(FileAccess.get_file_as_bytes(fixture)))
		assert_int(SaveManager.get_summary(slot).save_version).append_failure_message(label).is_equal(7)

		var game_state := GameState.to_save_data()
		GameState.reset()
		assert_bool(await _h.travel(&"loc_demo_yard", &"from_street")).append_failure_message(label).is_true()
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(game_state)
		assert_int(Headquarters.get_money()).append_failure_message(label).is_equal(25)


## The genuine M6 (version 1) and M7 (version 2) files go through the whole chain to version 4: the pure
## migration adds exactly each later section (M8's `vitals` added and, since M14, dropped again), and the real
## load restores their story state with a new game's HQ and opening night.
func test_the_genuine_version_1_and_2_saves_still_load_through_the_whole_chain() -> void:
	for entry: Array in OLDER:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		var data := _data(fixture)
		var expected := data.duplicate(true)
		expected["save_version"] = 7
		if entry[2] == 1:
			expected["quests"] = {}
		expected["headquarters"] = NEW_HQ
		expected["night_cycle"] = OPENING_NIGHT
		expected["roster"] = {}
		expected["factions"] = {}
		assert_dict(SaveManager.migrations.migrate(data, entry[2])).append_failure_message(label).is_equal(expected)
		assert_str(SaveManager.migrations.failure).append_failure_message(label).is_empty()

		_h.write_text(_h.slot_path(slot), _text(fixture))
		GameState.reset()
		_set_other_state()
		assert_int(SaveManager.get_summary(slot).save_version).append_failure_message(label).is_equal(entry[2])
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)

		assert_str(_json(GameState.to_save_data())).append_failure_message(label).is_equal(_json(data["game_state"]))
		assert_str(_json(Quests.to_save_data())).append_failure_message(label).is_equal(_json(expected["quests"]))
		assert_dict(Headquarters.to_save_data()).append_failure_message(label).is_equal(NEW_HQ)
		assert_str(_json(NightCycle.to_save_data())).append_failure_message(label).is_equal(_json(OPENING_NIGHT))
		assert_str(String(SceneRouter.current_location().location_id)).append_failure_message(label) \
				.is_equal("loc_demo_study")
