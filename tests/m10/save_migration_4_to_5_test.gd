extends GdUnitTestSuite
## Version 5 (M10 plan E10, TDD §6.4): the 4 → 5 step and the genuine version-4 saves the unchanged M9 build
## wrote (tests/m10/fixtures/m9_genuine_*.json, read-only). The step alone adds `roster` {} and the plan's
## `assignee` "" as literals, replaces keys of those names, leaves a broken night_cycle for the section check,
## and changes nothing else. Each genuine file loads through the real SaveManager.load_slot from a copy in a
## test slot (the game's own locations, operations and facilities): every section it holds exactly, the plan
## with "your contacts" as the assignee, no recruit known, at the HQ's rest. The next save writes version 5
## and keeps the version-4 file as the backup, byte for byte, and loads back the same. A genuine backup alone
## loads as the slot's backup. The older genuine files (versions 1–3) still migrate through the whole chain.
## Since M11 the chain goes on to version 6 (`factions` {}, tests/m11/save_migration_5_to_6_test.gd), so the
## migrated and next-saved files are version 6; what the 4 → 5 step adds is checked exactly as before.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const Status := SaveSlotSummary.Status
const HQ_REST := {"location_id": "loc_demo_hq", "spawn_id": "rest"}
## [fixture, the slot it is copied to]; slot 0 is the autosave (SaveManager.AUTOSAVE_SLOT).
const GENUINE: Array[Array] = [
	["res://tests/m10/fixtures/m9_genuine_dusk_slot_1.json", 1],
	["res://tests/m10/fixtures/m9_genuine_dusk_autosave.json", 0],
	["res://tests/m10/fixtures/m9_genuine_autosave_bak.json", 2],
]
## [fixture, its save_version].
const OLDER: Array[Array] = [
	["res://tests/m7/fixtures/m6_genuine_restart_slot_1.json", 1],
	["res://tests/m7/fixtures/m6_genuine_rich_slot_2.json", 1],
	["res://tests/m8/fixtures/m7_genuine_midquest_slot_1.json", 2],
	["res://tests/m8/fixtures/m7_genuine_failed_slot_3.json", 2],
	["res://tests/m9/fixtures/m8_genuine_midquest_slot_1.json", 3],
	["res://tests/m9/fixtures/m8_genuine_completed_slot_2.json", 3],
]

var _h: Harness


func before_test() -> void:
	_h = Harness.new("m10_genuine")
	add_child(_h)
	# The genuine saves stand in the game's own HQ with the game's quests; close() puts both back.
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


## `value` after a JSON round trip (numbers as floats, keys sorted), as text.
static func _json(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)))


## The night_cycle section a version-4 file migrates to: its own, with "your contacts" as the assignee.
static func _with_assignee(cycle: Dictionary) -> Dictionary:
	var migrated := cycle.duplicate(true)
	migrated["plan"]["assignee"] = ""
	return migrated


func test_the_fixtures_are_genuine_version_4_saves() -> void:
	var plans: Array[String] = []
	for entry: Array in GENUINE:
		var data := _data(entry[0])
		assert_float(float(data["save_version"])).append_failure_message(entry[0]).is_equal(4.0)
		assert_bool(data.has("roster")).append_failure_message(entry[0]).is_false()
		assert_array((data["night_cycle"]["plan"] as Dictionary).keys()).append_failure_message(entry[0]) \
				.contains_exactly_in_any_order(["operation", "assignment"])
		assert_dict(data["checkpoint"]).append_failure_message(entry[0]).is_equal(HQ_REST)
		plans.append("%s/%s" % [data["night_cycle"]["plan"]["operation"], data["night_cycle"]["plan"]["assignment"]])
	assert_array(plans).is_equal(["op_demo_broken_seal/op_demo_copy_ledger", "op_demo_broken_seal/op_demo_copy_ledger",
			"/"])


func test_the_step_alone_adds_the_literals_and_changes_nothing_else() -> void:
	var step: Callable = SaveMigrations.game_chain()[4]
	var data := _data(GENUINE[0][0])
	var expected := data.duplicate(true)
	expected["roster"] = {}
	expected["night_cycle"] = _with_assignee(data["night_cycle"])
	assert_dict(step.call(data.duplicate(true))).is_equal(expected)
	# Keys of these names in a version-4 file were never written by the game: replaced, never trusted.
	var junk := data.duplicate(true)
	junk["roster"] = {"recruit_demo_recruit": {"state": "active", "consent": true}}
	junk["night_cycle"]["plan"]["assignee"] = "recruit_demo_recruit"
	assert_dict(step.call(junk)).is_equal(expected)
	# A night_cycle (or plan) that isn't a dictionary is left for the section check to refuse.
	for broken: Variant in ["dusk", 4, null]:
		var odd := data.duplicate(true)
		odd["night_cycle"] = broken
		var migrated: Dictionary = step.call(odd.duplicate(true))
		assert_bool(migrated["night_cycle"] == broken).append_failure_message(str(broken)).is_true()
		assert_dict(migrated["roster"]).is_empty()
	var no_plan := data.duplicate(true)
	no_plan["night_cycle"]["plan"] = []
	assert_array((step.call(no_plan) as Dictionary)["night_cycle"]["plan"]).is_empty()


func test_migrating_leaves_the_caller_s_data_and_sets_the_current_version() -> void:
	var original := _data(GENUINE[0][0])
	var untouched := original.duplicate(true)
	var migrated := SaveManager.migrations.migrate(original, 4)
	assert_str(SaveManager.migrations.failure).is_empty()
	assert_int(int(migrated["save_version"])).is_equal(7)  # 5 in M10; on to 6 since M11, 7 since M14.
	assert_dict(original).is_equal(untouched)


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
		Headquarters.set_money(3)
		_h.loads.clear()

		var summary := SaveManager.get_summary(slot)
		assert_int(summary.status).append_failure_message(label).is_equal(Status.READY)
		assert_int(summary.save_version).append_failure_message(label).is_equal(4)
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		assert_array(_h.loads).append_failure_message(label).is_equal([[slot, OK]])

		for key: String in ["game_state", "quests", "headquarters"]:  # `vitals` was dropped in M14 (version 7).
			var manager := get_tree().root.get_node(SaveManager.MANAGERS[key])
			assert_str(_json(manager.call(&"to_save_data"))).append_failure_message(label + " " + key) \
					.is_equal(_json(data[key]))
		assert_str(_json(NightCycle.to_save_data())).append_failure_message(label) \
				.is_equal(_json(_with_assignee(data["night_cycle"])))
		assert_str(String(NightCycle.planned_assignee())).append_failure_message(label).is_empty()
		assert_str(String(NightCycle.get_phase())).append_failure_message(label).is_equal("dusk")
		assert_dict(Roster.to_save_data()).append_failure_message(label).is_empty()
		assert_bool(GameState.has_flag(&"flag_test_before_load")).append_failure_message(label).is_false()
		assert_str(String(SceneRouter.current_location().location_id)).append_failure_message(label) \
				.is_equal("loc_demo_hq")
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label).is_between(playtime, playtime + 1)
		# Loading never writes.
		assert_str(_h.read_text(_h.slot_path(slot))).append_failure_message(label).is_equal(_text(fixture))


func test_the_next_save_writes_the_current_version_keeps_the_version_4_backup_and_loads_back() -> void:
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
		for key: String in ["game_state", "quests", "headquarters", "checkpoint"]:
			assert_str(_json(written[key])).append_failure_message(label + " " + key).is_equal(_json(data[key]))
		assert_str(_json(written["night_cycle"])).append_failure_message(label) \
				.is_equal(_json(_with_assignee(data["night_cycle"])))
		assert_dict(written["roster"]).append_failure_message(label).is_empty()
		assert_array(Array(FileAccess.get_file_as_bytes(_h.slot_path(slot) + SaveFile.BACKUP_SUFFIX))) \
				.append_failure_message(label).is_equal(Array(FileAccess.get_file_as_bytes(fixture)))
		assert_int(SaveManager.get_summary(slot).save_version).append_failure_message(label).is_equal(7)

		var night_cycle := NightCycle.to_save_data()
		GameState.reset()
		assert_int(await _h.load_and_wait(slot)).append_failure_message(label).is_equal(OK)
		assert_dict(NightCycle.to_save_data()).append_failure_message(label).is_equal(night_cycle)
		assert_int(Headquarters.get_money()).append_failure_message(label).is_equal(int(data["headquarters"]["money"]))


func test_a_genuine_backup_alone_loads_as_the_slot_s_backup() -> void:
	var fixture: String = GENUINE[2][0]
	_h.write_text(_h.slot_path(0) + SaveFile.BACKUP_SUFFIX, _text(fixture))
	assert_int(SaveManager.get_summary(0).status).is_equal(Status.BACKUP)
	assert_int(await _h.load_and_wait(0)).is_equal(OK)
	assert_str(_json(Headquarters.to_save_data())).is_equal(_json(_data(fixture)["headquarters"]))
	assert_dict(Roster.to_save_data()).is_empty()


func test_the_older_genuine_saves_still_migrate_through_the_whole_chain() -> void:
	for entry: Array in OLDER:
		var data := _data(entry[0])
		var migrated := SaveManager.migrations.migrate(data, entry[1])
		assert_str(SaveManager.migrations.failure).append_failure_message(entry[0]).is_empty()
		assert_int(int(migrated["save_version"])).append_failure_message(entry[0]).is_equal(7)
		assert_bool(migrated.has("vitals")).append_failure_message(entry[0]).is_false()
		assert_dict(migrated["roster"]).append_failure_message(entry[0]).is_empty()
		assert_dict(migrated["factions"]).append_failure_message(entry[0]).is_empty()
		assert_dict(migrated["night_cycle"]["plan"]).append_failure_message(entry[0]) \
				.is_equal({"operation": "", "assignment": "", "assignee": ""})
		assert_str(_json(migrated["game_state"])).append_failure_message(entry[0]).is_equal(_json(data["game_state"]))
		# Every manager accepts every section of it.
		assert_str(SaveSections.problem(SaveManager._managers(), migrated)).append_failure_message(entry[0]).is_empty()
