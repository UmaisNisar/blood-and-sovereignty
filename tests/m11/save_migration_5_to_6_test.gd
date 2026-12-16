extends GdUnitTestSuite
## Version 6 (M11 plan F2, TDD §6.4): the 5 → 6 step and the genuine version-5 saves the unchanged M10 build wrote
## (tests/m11/fixtures/m10_genuine_*.json, read-only: slot 1, the recruited, consenting assignee at dusk; slot 2,
## transitioning with the reserve at 0; the autosave and its .bak). The step alone adds the literal `factions` {},
## replaces a key of that name, and changes nothing else. Each genuine file loads through the real
## SaveManager.load_slot from a copy in a test slot (the game's own locations, operations, recruits and politics
## content): every section it holds exactly, and a new game's political world with nothing queued. The next save
## writes version 6 and keeps the version-5 file as the backup, byte for byte, and loads back the same. A genuine
## backup alone loads as the slot's backup. The older genuine files (versions 1–4) still migrate through the
## whole chain and every manager accepts them. Since M14 the chain goes on to version 7, which drops `vitals`
## (tests/m14/blood_removal_test.gd), so "the current version" below is 7 and no migrated save keeps `vitals`.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const Status := SaveSlotSummary.Status
const HQ_REST := {"location_id": "loc_demo_hq", "spawn_id": "rest"}
const SECTIONS: Array[String] = ["game_state", "quests", "headquarters", "roster", "night_cycle"]
## [fixture, the slot it is copied to]; slot 0 is the autosave (SaveManager.AUTOSAVE_SLOT).
const GENUINE: Array[Array] = [
	["res://tests/m11/fixtures/m10_genuine_slot_1.json", 1],
	["res://tests/m11/fixtures/m10_genuine_slot_2.json", 2],
	["res://tests/m11/fixtures/m10_genuine_autosave.json", 0],
	["res://tests/m11/fixtures/m10_genuine_autosave_bak.json", 3],
]
## [fixture, its save_version].
const OLDER: Array[Array] = [
	["res://tests/m7/fixtures/m6_genuine_restart_slot_1.json", 1],
	["res://tests/m7/fixtures/m6_genuine_rich_slot_2.json", 1],
	["res://tests/m8/fixtures/m7_genuine_midquest_slot_1.json", 2],
	["res://tests/m8/fixtures/m7_genuine_failed_slot_3.json", 2],
	["res://tests/m9/fixtures/m8_genuine_midquest_slot_1.json", 3],
	["res://tests/m9/fixtures/m8_genuine_completed_slot_2.json", 3],
	["res://tests/m10/fixtures/m9_genuine_dusk_slot_1.json", 4],
	["res://tests/m10/fixtures/m9_genuine_dusk_autosave.json", 4],
]

var _h: Harness
## A new game's `factions` section with the real content, nothing queued.
var _new_game: Dictionary = {}


func before_test() -> void:
	_h = Harness.new("m11_genuine")
	add_child(_h)
	# The genuine saves stand in the game's own HQ with the game's quests; close() puts both back.
	SceneRouter.registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	Quests.registry = load(QuestRegistry.PATH) as QuestRegistry
	Quests.reset()
	Factions.reset()
	_new_game = Factions.to_save_data()


func after_test() -> void:
	_h.close()
	_h.free()


func _text(fixture: String) -> String:
	return FileAccess.get_file_as_string(fixture)


func _data(fixture: String) -> Dictionary:
	var data: Variant = JSON.parse_string(_text(fixture))
	assert_bool(data is Dictionary).append_failure_message(fixture).is_true()
	return data if data is Dictionary else {}


## `value` after a JSON round trip (numbers as floats, keys sorted), as text.
static func _json(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)))


func test_the_fixtures_are_genuine_version_5_saves() -> void:
	var states: Array[String] = []
	for entry: Array in GENUINE:
		var data := _data(entry[0])
		assert_float(float(data["save_version"])).append_failure_message(entry[0]).is_equal(5.0)
		assert_bool(data.has("factions")).append_failure_message(entry[0]).is_false()
		assert_dict(data["checkpoint"]).append_failure_message(entry[0]).is_equal(HQ_REST)
		states.append(String(data["roster"]["recruit_demo_recruit"]["state"]))
	assert_array(states).is_equal(["recruited", "transitioning", "transitioning", "recruited"])
	assert_bool(_data(GENUINE[0][0])["night_cycle"]["plan"]["assignee"] == "recruit_demo_recruit").is_true()
	assert_float(float(_data(GENUINE[1][0])["headquarters"]["blood_reserve"])).is_equal(0.0)


func test_the_step_alone_adds_the_literal_and_changes_nothing_else() -> void:
	var step: Callable = SaveMigrations.game_chain()[5]
	var data := _data(GENUINE[0][0])
	var expected := data.duplicate(true)
	expected["factions"] = {}
	assert_dict(step.call(data.duplicate(true))).is_equal(expected)
	# A `factions` key in a version-5 file was never written by the game: replaced, never trusted.
	for junk: Variant in [{"families": {"family_veyr": {"standing": "allied"}}}, "hostile", 6, null, []]:
		var odd := data.duplicate(true)
		odd["factions"] = junk
		assert_dict(step.call(odd)).append_failure_message(str(junk)).is_equal(expected)


func test_migrating_leaves_the_caller_s_data_and_sets_the_current_version() -> void:
	var original := _data(GENUINE[1][0])
	var untouched := original.duplicate(true)
	var migrated := SaveManager.migrations.migrate(original, 5)
	assert_str(SaveManager.migrations.failure).is_empty()
	assert_int(int(migrated["save_version"])).is_equal(7)
	assert_bool(migrated.has("vitals")).is_false()
	assert_dict(migrated["factions"]).is_empty()
	assert_dict(original).is_equal(untouched)
	# `{}` is a valid section: a new game's political world.
	assert_str(Factions.validate_save_data({})).is_empty()


func test_each_genuine_save_loads_migrated_with_everything_it_holds() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		var data := _data(fixture)
		var playtime := int(data["playtime_seconds"])
		_h.write_text(_h.slot_path(slot), _text(fixture))
		GameState.reset()
		GameState.set_flag(&"flag_test_before_load")
		# Political state from before the load, which must not survive it.
		Factions.debug_set_standing(Politics.DRAVEN, Politics.STANDING_HOSTILE)
		_h.loads.clear()

		var summary := SaveManager.get_summary(slot)
		assert_int(summary.status).append_failure_message(label).is_equal(Status.READY)
		assert_int(summary.save_version).append_failure_message(label).is_equal(5)
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		assert_array(_h.loads).append_failure_message(label).is_equal([[slot, OK]])

		for key: String in SECTIONS:
			var manager := get_tree().root.get_node(SaveManager.MANAGERS[key])
			assert_str(_json(manager.call(&"to_save_data"))).append_failure_message(label + " " + key) \
					.is_equal(_json(data[key]))
		assert_str(_json(Factions.to_save_data())).append_failure_message(label).is_equal(_json(_new_game))
		assert_int(Factions.queued_count()).append_failure_message(label).is_equal(0)
		assert_str(String(Factions.standing(Politics.DRAVEN))).append_failure_message(label).is_equal("unaware")
		assert_bool(GameState.has_flag(&"flag_test_before_load")).append_failure_message(label).is_false()
		assert_str(String(SceneRouter.current_location().location_id)).append_failure_message(label) \
				.is_equal("loc_demo_hq")
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label).is_between(playtime, playtime + 1)
		# Loading never writes.
		assert_str(_h.read_text(_h.slot_path(slot))).append_failure_message(label).is_equal(_text(fixture))


func test_the_next_save_writes_the_current_version_keeps_the_version_5_backup_and_loads_back() -> void:
	for entry: Array in GENUINE:
		var fixture: String = entry[0]
		var slot: int = entry[1]
		var label := fixture.get_file()
		var data := _data(fixture)
		_h.write_text(_h.slot_path(slot), _text(fixture))
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)

		assert_int(SaveManager.save_checkpoint(slot, &"loc_demo_hq", &"rest")).append_failure_message(label).is_equal(OK)

		var written := _h.read_json(_h.slot_path(slot))
		assert_float(float(written["save_version"])).append_failure_message(label).is_equal(7.0)
		assert_bool(written.has("vitals")).append_failure_message(label).is_false()
		for key: String in SECTIONS + ["checkpoint"]:
			assert_str(_json(written[key])).append_failure_message(label + " " + key).is_equal(_json(data[key]))
		assert_str(_json(written["factions"])).append_failure_message(label).is_equal(_json(_new_game))
		assert_array(Array(FileAccess.get_file_as_bytes(_h.slot_path(slot) + SaveFile.BACKUP_SUFFIX))) \
				.append_failure_message(label).is_equal(Array(FileAccess.get_file_as_bytes(fixture)))
		assert_int(SaveManager.get_summary(slot).save_version).append_failure_message(label).is_equal(7)

		var roster := Roster.to_save_data()
		var night_cycle := NightCycle.to_save_data()
		GameState.reset()
		Factions.debug_set_standing(Politics.SABLE, Politics.COURTED)
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		assert_dict(Roster.to_save_data()).append_failure_message(label).is_equal(roster)
		assert_dict(NightCycle.to_save_data()).append_failure_message(label).is_equal(night_cycle)
		assert_str(_json(Factions.to_save_data())).append_failure_message(label).is_equal(_json(_new_game))


func test_a_genuine_backup_alone_loads_as_the_slot_s_backup() -> void:
	var fixture: String = GENUINE[3][0]
	_h.write_text(_h.slot_path(0) + SaveFile.BACKUP_SUFFIX, _text(fixture))
	assert_int(SaveManager.get_summary(0).status).is_equal(Status.BACKUP)
	assert_int(await _h.load_and_wait(0)).is_equal(OK)
	assert_str(_json(Roster.to_save_data())).is_equal(_json(_data(fixture)["roster"]))
	assert_str(_json(Factions.to_save_data())).is_equal(_json(_new_game))


func test_the_older_genuine_saves_still_migrate_through_the_whole_chain() -> void:
	for entry: Array in OLDER:
		var data := _data(entry[0])
		var migrated := SaveManager.migrations.migrate(data, entry[1])
		assert_str(SaveManager.migrations.failure).append_failure_message(entry[0]).is_empty()
		assert_int(int(migrated["save_version"])).append_failure_message(entry[0]).is_equal(7)
		assert_bool(migrated.has("vitals")).append_failure_message(entry[0]).is_false()
		assert_dict(migrated["factions"]).append_failure_message(entry[0]).is_empty()
		assert_str(_json(migrated["game_state"])).append_failure_message(entry[0]).is_equal(_json(data["game_state"]))
		# Every manager accepts every section of it.
		assert_str(SaveSections.problem(SaveManager._managers(), migrated)).append_failure_message(entry[0]).is_empty()
