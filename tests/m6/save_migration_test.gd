extends GdUnitTestSuite
## Save migrations (M6 plan D4, TDD §6.4; "Done when" 3). M6 proved the mechanism with a test-only step
## loaded through the real load path from a hand-edited version-1 file (fixtures/save_v1_old_format.json):
## its flags are an object of booleans and the attitudes are called `npc_attitudes`, standing for a format
## before a change. Since M7 the game has a real 1 → 2 step (it adds the `quests` section), so the test-only
## reshaping became a 2 → 3 step chained after the real one, and the same file also loads through the real
## chain alone. Since M8 the real chain also has 2 → 3 (it adds `vitals`), so the test-only step became
## 3 → 4; since M9 it also has 3 → 4 (it adds `headquarters` and `night_cycle`), so the test-only step
## became 4 → 5; since M10 it also has 4 → 5 (it adds `roster` and the plan's assignee), so the test-only step
## became 5 → 6; since M11 it also has 5 → 6 (it adds `factions`), so the test-only step became 6 → 7; since M14
## it also has 6 → 7 (it drops `vitals`, Adrian's Blood), so the test-only step is 7 → 8, chained after all six.
## The real steps against genuine saves are tests/m7/save_genuine_m6_test.gd,
## tests/m8/save_genuine_m7_test.gd and tests/m9/save_genuine_m8_test.gd.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const OLD_FILE := "res://tests/m6/fixtures/save_v1_old_format.json"

var _h: Harness


func before_test() -> void:
	_h = Harness.new("migration")
	add_child(_h)


func after_test() -> void:
	_h.close()
	_h.free()


## The test-only 7 → 8 step: `flags` from {id: bool} to a sorted list of the true ones, and
## `npc_attitudes` renamed to `attitudes`.
static func _flags_and_attitudes_7_to_8(data: Dictionary) -> Dictionary:
	var section: Dictionary = data["game_state"]
	var flags: Array[String] = []
	var old_flags: Dictionary = section["flags"]
	for id: String in old_flags:
		if old_flags[id]:
			flags.append(id)
	flags.sort()
	section["flags"] = flags
	section["attitudes"] = section["npc_attitudes"]
	section.erase("npc_attitudes")
	return data


static func _mark_7_to_8(data: Dictionary) -> Dictionary:
	data["marker"] = "%s+8" % data.get("marker", "")
	return data


func _install(migrations: SaveMigrations) -> void:
	SaveManager.migrations = migrations


func _copy_old_file_to(slot: int) -> void:
	_h.write_text(_h.slot_path(slot), FileAccess.get_file_as_string(OLD_FILE))


## The real chain (1 → 2 → 3 → 4 → 5 → 6 → 7) plus the test-only step after it.
func _chain_to_8(step_7_to_8: Callable) -> SaveMigrations:
	var chain := SaveMigrations.game_chain()
	return SaveMigrations.new(8, {1: chain[1], 2: chain[2], 3: chain[3], 4: chain[4], 5: chain[5], 6: chain[6],
			7: step_7_to_8})


func test_the_game_chain_reaches_the_current_version() -> void:
	assert_array(SaveMigrations.game_chain().keys()).is_equal([1, 2, 3, 4, 5, 6])
	assert_int(SaveManager.SAVE_VERSION).is_equal(7)
	assert_int(SaveManager.migrations.target_version).is_equal(SaveManager.SAVE_VERSION)
	var data := {"save_version": 7, "game_state": {"flags": ["flag_a"]}, "quests": {},
			"headquarters": {"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []},
			"night_cycle": {"phase": "night", "clock": {"running": false, "seconds_left": 480},
					"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}}, "roster": {},
			"factions": {}}

	assert_dict(SaveManager.migrations.migrate(data, 7)).is_equal(data)
	assert_dict(SaveManager.migrations.migrate({"save_version": 6, "game_state": {"flags": ["flag_a"]},
			"quests": {}, "vitals": {"blood": 100},
			"headquarters": {"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []},
			"night_cycle": {"phase": "night", "clock": {"running": false, "seconds_left": 480},
					"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}}, "roster": {},
			"factions": {}}, 6)).is_equal(data)
	assert_dict(SaveManager.migrations.migrate({"save_version": 5, "game_state": {"flags": ["flag_a"]},
			"quests": {}, "vitals": {"blood": 100},
			"headquarters": {"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []},
			"night_cycle": {"phase": "night", "clock": {"running": false, "seconds_left": 480},
					"plan": {"operation": "", "assignment": "", "assignee": ""}, "records": {}}, "roster": {}}, 5)) \
			.is_equal(data)
	assert_dict(SaveManager.migrations.migrate({"save_version": 4, "game_state": {"flags": ["flag_a"]},
			"quests": {}, "vitals": {"blood": 100},
			"headquarters": {"money": 30, "blood_reserve": 20, "notoriety": 0, "facilities": []},
			"night_cycle": {"phase": "night", "clock": {"running": false, "seconds_left": 480},
					"plan": {"operation": "", "assignment": ""}, "records": {}}}, 4)).is_equal(data)
	assert_dict(SaveManager.migrations.migrate({"save_version": 3, "game_state": {"flags": ["flag_a"]},
			"quests": {}, "vitals": {"blood": 100}}, 3)).is_equal(data)
	assert_dict(SaveManager.migrations.migrate({"save_version": 2, "game_state": {"flags": ["flag_a"]},
			"quests": {}}, 2)).is_equal(data)
	assert_dict(SaveManager.migrations.migrate({"save_version": 1, "game_state": {"flags": ["flag_a"]}}, 1)) 			.is_equal(data)


## "Done when" 3: the hand-edited version-1 file is migrated (the real 1 → 2, 2 → 3, 3 → 4, 4 → 5, 5 → 6 and
## 6 → 7, then a test-only 7 → 8) and loads through the real load path.
func test_a_hand_edited_version_1_file_is_migrated_and_loaded() -> void:
	_install(_chain_to_8(_flags_and_attitudes_7_to_8))
	_copy_old_file_to(1)

	var summary := SaveManager.get_summary(1)
	assert_int(summary.status).is_equal(SaveSlotSummary.Status.READY)
	assert_int(summary.save_version).is_equal(1)
	assert_int(summary.playtime_seconds).is_equal(754)
	assert_int(summary.night).is_equal(2)
	assert_int(summary.saved_at_unix).is_equal(SaveEnvelope.parse_time("2026-10-30T19:05:00Z"))
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_dict(GameState.to_save_data()).is_equal({
		"flags": ["flag_test_door_open", "flag_test_letter_read"],
		"counters": {"counter_test_visits": 3},
		"items": ["item_test_key"],
		"attitudes": {"char_test_lamplighter": "fearful"},
		"choices": [{"tag": "tag_test_threatened", "source": "dlg_test_yard", "night": 2}],
		"night": 2,
	})
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(Harness.ROOM_A))
	assert_int(SaveManager.get_playtime_seconds()).is_between(754, 755)
	assert_array(_h.loads).is_equal([[1, OK]])


## M7: the same file through the game's own chain (only the real steps). It loads with the quests section
## added (M8's vitals section, full Blood, is added by 2 → 3 and dropped again by 6 → 7 since M14); its pretend-old flags (an object) and `npc_attitudes` are not a real old format, so
## GameState skips the flags with an error and ignores the unknown key, as it does for any such entry (M5).
func test_the_hand_edited_version_1_file_loads_through_the_real_1_to_2_step() -> void:
	_copy_old_file_to(1)

	var summary := SaveManager.get_summary(1)
	assert_int(summary.status).is_equal(SaveSlotSummary.Status.READY)
	assert_int(summary.save_version).is_equal(1)
	assert_int(summary.night).is_equal(2)
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_dict(GameState.to_save_data()).is_equal({
		"flags": [],
		"counters": {"counter_test_visits": 3},
		"items": ["item_test_key"],
		"attitudes": {},
		"choices": [{"tag": "tag_test_threatened", "source": "dlg_test_yard", "night": 2}],
		"night": 2,
	})
	assert_dict(Quests.to_save_data()).is_empty()
	assert_int(SaveManager.get_playtime_seconds()).is_between(754, 755)
	assert_array(_h.loads).is_equal([[1, OK]])
	# Loading never writes: the file is still the version-1 file.
	assert_str(_h.read_text(_h.slot_path(1))).is_equal(FileAccess.get_file_as_string(OLD_FILE))


## A chain with a step missing (here 1 → 2, while 2 → 3, 3 → 4, 4 → 5, 5 → 6, 6 → 7 and 7 → 8 exist) refuses the file
## instead of loading it half-migrated.
func test_a_gap_in_the_chain_refuses_the_load_and_changes_nothing() -> void:
	var chain := SaveMigrations.game_chain()
	_install(SaveMigrations.new(8, {2: chain[2], 3: chain[3], 4: chain[4], 5: chain[5], 6: chain[6], 7: _mark_7_to_8}))
	_copy_old_file_to(1)
	GameState.set_flag(&"flag_test_current")
	var before := GameState.to_save_data()

	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.DAMAGED)
	assert_int(SaveManager.load_slot(1)).is_equal(ERR_INVALID_DATA)

	assert_dict(GameState.to_save_data()).is_equal(before)
	assert_bool(SceneRouter.is_transitioning()).is_false()
	assert_array(_h.loads).is_equal([[1, ERR_INVALID_DATA]])


## The failing step is 7 → 8, after the real 1 → 2, 2 → 3, 3 → 4, 4 → 5, 5 → 6 and 6 → 7 steps succeeded: nothing of
## the half-migrated save is kept.
func test_a_failing_step_refuses_the_load_and_changes_nothing() -> void:
	var failing: Array[Callable] = [
		func(_data: Dictionary) -> Dictionary: return {},
		func(_data: Dictionary) -> Variant: return null,
		func(_data: Dictionary) -> Variant: return "not a save",
	]
	_copy_old_file_to(1)
	GameState.set_flag(&"flag_test_current")
	var before := GameState.to_save_data()
	for index: int in failing.size():
		var label := "failing step %d" % index
		_h.loads.clear()
		_install(_chain_to_8(failing[index]))

		assert_int(SaveManager.get_summary(1).status).append_failure_message(label) \
				.is_equal(SaveSlotSummary.Status.DAMAGED)
		assert_int(SaveManager.load_slot(1)).append_failure_message(label).is_equal(ERR_INVALID_DATA)

		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(before)
		assert_array(_h.loads).append_failure_message(label).is_equal([[1, ERR_INVALID_DATA]])


## A step that hits a script error returns null from call(): the load fails like any other failing step.
func test_a_step_with_a_script_error_refuses_the_load() -> void:
	var broken := func(data: Dictionary) -> Dictionary:
		var section: Dictionary = data["no_such_section"]
		return section
	var migrations := SaveMigrations.new(2, {1: broken})
	var result: Array[Dictionary] = []

	await assert_error(func() -> void: result.append(migrations.migrate({"save_version": 1}, 1))) \
			.is_runtime_error("Invalid access to property or key 'no_such_section' on a base object of type "
					+ "'Dictionary'.")

	assert_dict(result[0]).is_empty()
	assert_str(migrations.failure).is_equal("the migration from version 1 to 2 failed")


func test_steps_run_in_order_from_the_file_s_version() -> void:
	var calls: Array[int] = []
	var step := func(data: Dictionary, from: int) -> Dictionary:
		calls.append(from)
		data["path"] = "%s>%d" % [data.get("path", ""), from + 1]
		return data
	var migrations := SaveMigrations.new(4, {1: step.bind(1), 2: step.bind(2), 3: step.bind(3)})
	var original := {"save_version": 2.0}

	var migrated := migrations.migrate(original, 2)

	assert_array(calls).is_equal([2, 3])
	assert_dict(migrated).is_equal({"save_version": 4, "path": ">3>4"})
	assert_dict(original).is_equal({"save_version": 2.0})  # The caller's data is never changed.
	assert_str(migrations.failure).is_empty()


func test_a_gap_is_found_before_any_step_runs() -> void:
	var calls: Array[int] = []
	var step := func(data: Dictionary) -> Dictionary:
		calls.append(1)
		return data
	var migrations := SaveMigrations.new(3, {1: step})

	assert_dict(migrations.migrate({"save_version": 1}, 1)).is_empty()

	assert_array(calls).is_empty()
	assert_str(migrations.failure).is_equal("no migration from version 2 to 3")


func test_a_file_already_at_the_target_runs_no_step() -> void:
	var calls: Array[int] = []
	var step := func(data: Dictionary) -> Dictionary:
		calls.append(1)
		return data
	var current := SaveManager.SAVE_VERSION
	var steps: Dictionary[int, Callable] = {}
	for version: int in range(1, current):
		steps[version] = step
	_install(SaveMigrations.new(current, steps))
	var data := _h.envelope()
	assert_float(float(data["save_version"])).is_equal(float(current))
	_h.write_text(_h.slot_path(1), JSON.stringify(data))

	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.READY)
	assert_array(calls).is_empty()
	# And a file one version newer is too new for that target.
	data["save_version"] = current + 1
	_h.write_text(_h.slot_path(1), JSON.stringify(data))
	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.TOO_NEW)
