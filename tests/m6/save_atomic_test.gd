extends GdUnitTestSuite
## Atomic saves and recovery (M6 plan D2, D3): a crash at any step of a save, a failed write, a leftover
## .tmp or a damaged file never costs the last good save, and a damaged latest save with a good backup is
## offered as BACKUP and loads the backup. Crashes are simulated with SaveFile.crash_before, which stops
## a save at that step exactly as a crash would (no clean-up). Real autoloads; fixture locations.

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const ROOM_A := Harness.ROOM_A
const Step := SaveFile.Step
const OLD := &"flag_test_old_save"
const PREVIOUS := &"flag_test_previous_save"
const NEW := &"flag_test_new_save"

var _h: Harness


func before_test() -> void:
	_h = Harness.new("atomic")
	add_child(_h)


func after_test() -> void:
	_h.close()
	_h.free()


## Saves slot 1 with only `flag` set.
func _save_with(flag: StringName) -> Error:
	GameState.reset()
	GameState.set_flag(flag)
	return SaveManager.save_checkpoint(1, ROOM_A, &"start")


## Loads slot 1 from a reset state and returns the flags it brought back.
func _load_flags() -> Array:
	GameState.reset()
	var error := await _h.load_and_wait(1)
	assert_int(error).is_equal(OK)
	return GameState.to_save_data()[GameState.KEY_FLAGS]


func _path() -> String:
	return _h.slot_path(1)


func test_a_save_keeps_the_previous_one_as_the_backup() -> void:
	assert_int(_save_with(OLD)).is_equal(OK)
	assert_int(_save_with(PREVIOUS)).is_equal(OK)
	assert_int(_save_with(NEW)).is_equal(OK)

	assert_array(_h.read_json(_path())["game_state"]["flags"]).is_equal([String(NEW)])
	assert_array(_h.read_json(_path() + ".bak")["game_state"]["flags"]).is_equal([String(PREVIOUS)])
	assert_bool(FileAccess.file_exists(_path() + ".tmp")).is_false()
	assert_array(await _load_flags()).is_equal([String(NEW)])


## Each step of a save, interrupted: the slot still loads the previous save (as the file or the backup).
func test_a_crash_at_any_step_leaves_the_previous_save_loadable() -> void:
	# [the step, what the slot holds before the save, the status after the crash]
	var cases: Array[Array] = [
		[Step.WRITE_TEMP, "good", SaveSlotSummary.Status.READY],
		[Step.REMOVE_OLD_BACKUP, "good", SaveSlotSummary.Status.READY],
		[Step.MOVE_TO_BACKUP, "good", SaveSlotSummary.Status.READY],
		[Step.MOVE_INTO_PLACE, "good", SaveSlotSummary.Status.BACKUP],
		[Step.REMOVE_DAMAGED, "damaged", SaveSlotSummary.Status.BACKUP],
		[Step.MOVE_INTO_PLACE, "damaged", SaveSlotSummary.Status.BACKUP],
	]
	for case: Array in cases:
		var label := "crash before %s, %s file" % [Step.keys()[case[0]], case[1]]
		_h.delete_folder()
		assert_int(_save_with(OLD)).is_equal(OK)
		assert_int(_save_with(PREVIOUS)).is_equal(OK)  # OLD is now the .bak
		if case[1] == "damaged":
			assert_int(_save_with(PREVIOUS)).is_equal(OK)  # PREVIOUS in both
			_h.write_text(_path(), "{\"save_version\": 1, \"trunc")
		SaveManager.save_file.crash_before = case[0]

		assert_int(_save_with(NEW)).append_failure_message(label).is_equal(ERR_FILE_CANT_WRITE)

		SaveManager.save_file.crash_before = Step.NONE
		assert_int(SaveManager.get_summary(1).status).append_failure_message(label).is_equal(case[2])
		assert_array(await _load_flags()).append_failure_message(label).is_equal([String(PREVIOUS)])
		# The next save goes through and cleans up.
		assert_int(_save_with(NEW)).append_failure_message(label).is_equal(OK)
		assert_bool(FileAccess.file_exists(_path() + ".tmp")).append_failure_message(label).is_false()
		assert_array(await _load_flags()).append_failure_message(label).is_equal([String(NEW)])


func test_save_over_a_damaged_file_keeps_the_good_backup() -> void:
	assert_int(_save_with(PREVIOUS)).is_equal(OK)
	assert_int(_save_with(PREVIOUS)).is_equal(OK)
	_h.write_text(_path(), "not json")
	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.BACKUP)

	assert_int(_save_with(NEW)).is_equal(OK)

	assert_array(_h.read_json(_path() + ".bak")["game_state"]["flags"]).is_equal([String(PREVIOUS)])
	assert_array(await _load_flags()).is_equal([String(NEW)])


func test_a_failed_write_returns_an_error_and_leaves_the_previous_save() -> void:
	assert_int(_save_with(PREVIOUS)).is_equal(OK)
	# A folder where the .tmp goes: it can be neither removed nor written.
	DirAccess.make_dir_recursive_absolute(_path() + ".tmp/blocker")

	assert_int(_save_with(NEW)).is_equal(ERR_FILE_CANT_WRITE)

	assert_array(_h.saves.back()).is_equal([1, ERR_FILE_CANT_WRITE])
	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.READY)
	assert_array(await _load_flags()).is_equal([String(PREVIOUS)])


func test_a_save_folder_that_cant_be_created_is_a_write_error() -> void:
	_h.write_text(_h.dir.path_join("a_file"), "x")
	SaveManager.save_dir = _h.dir.path_join("a_file/saves")

	assert_int(_save_with(NEW)).is_equal(ERR_FILE_CANT_WRITE)
	assert_array(_h.saves).is_equal([[1, ERR_FILE_CANT_WRITE]])
	SaveManager.save_dir = _h.dir


## The read-back check: a save the reader would refuse (here, over MAX_FILE_BYTES) is never put in place.
func test_a_save_that_doesnt_read_back_is_not_put_in_place() -> void:
	assert_int(_save_with(PREVIOUS)).is_equal(OK)
	var flags: Array[String] = []
	for index: int in 40000:
		flags.append("flag_test_padding_%06d" % index)
	GameState.load_save_data({GameState.KEY_FLAGS: flags})

	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(ERR_FILE_CANT_WRITE)

	assert_bool(FileAccess.file_exists(_path() + ".tmp")).is_false()
	assert_array(await _load_flags()).is_equal([String(PREVIOUS)])


func test_a_leftover_tmp_is_ignored_and_replaced_by_the_next_save() -> void:
	assert_int(_save_with(PREVIOUS)).is_equal(OK)
	GameState.reset()
	GameState.set_flag(&"flag_test_interrupted")
	# Valid, and longer than the next save: writing over it must not leave its tail behind.
	_h.write_text(_path() + ".tmp", JSON.stringify(_h.envelope(), "	") + " ".repeat(20000))

	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.READY)
	assert_array(await _load_flags()).is_equal([String(PREVIOUS)])

	assert_int(_save_with(NEW)).is_equal(OK)
	assert_bool(FileAccess.file_exists(_path() + ".tmp")).is_false()
	assert_array(await _load_flags()).is_equal([String(NEW)])


func test_a_damaged_save_with_a_good_backup_is_offered_and_loaded_as_the_backup() -> void:
	assert_int(_save_with(PREVIOUS)).is_equal(OK)
	assert_int(_save_with(NEW)).is_equal(OK)
	_h.write_text(_path(), "{\"save_version\": 1, \"game_state\": ")

	var summary := SaveManager.get_summary(1)

	assert_int(summary.status).is_equal(SaveSlotSummary.Status.BACKUP)
	assert_str(String(summary.location_id)).is_equal(String(ROOM_A))
	assert_array(await _load_flags()).is_equal([String(PREVIOUS)])
	assert_array(_h.loads).is_equal([[1, OK]])


func test_a_missing_save_with_a_backup_is_offered_as_the_backup() -> void:
	assert_int(_save_with(PREVIOUS)).is_equal(OK)
	assert_int(_save_with(NEW)).is_equal(OK)
	DirAccess.remove_absolute(_path())

	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.BACKUP)
	assert_array(await _load_flags()).is_equal([String(PREVIOUS)])


func test_both_damaged_is_damaged_and_changes_nothing() -> void:
	assert_int(_save_with(PREVIOUS)).is_equal(OK)
	assert_int(_save_with(NEW)).is_equal(OK)
	_h.write_text(_path(), "")
	_h.write_text(_path() + ".bak", "[1, 2]")
	GameState.reset()
	GameState.set_flag(&"flag_test_current")
	var before := GameState.to_save_data()

	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.DAMAGED)
	assert_int(SaveManager.load_slot(1)).is_equal(ERR_FILE_CORRUPT)

	assert_dict(GameState.to_save_data()).is_equal(before)
	assert_bool(SceneRouter.is_transitioning()).is_false()
	assert_array(_h.loads).is_equal([[1, ERR_FILE_CORRUPT]])


func test_a_damaged_backup_alone_is_damaged() -> void:
	_h.write_text(_path() + ".bak", "{}")

	assert_int(SaveManager.get_summary(1).status).is_equal(SaveSlotSummary.Status.DAMAGED)
	assert_int(SaveManager.load_slot(1)).is_equal(ERR_FILE_CORRUPT)


## Why SaveFile never renames onto an existing file (pinned engine fact, Godot 4.7.2 on Windows): a
## rename that fails still deletes the existing target. If this starts failing, the engine changed;
## re-check SaveFile's reasoning (the save code stays safe either way).
func test_engine_a_failed_rename_onto_an_existing_file_deletes_it_on_windows() -> void:
	if OS.get_name() != "Windows":
		return
	var target := _h.dir.path_join("target.json")
	_h.write_text(target, "keep me")

	var error := DirAccess.rename_absolute(_h.dir.path_join("missing.json"), target)

	assert_int(error).is_not_equal(OK)
	assert_bool(FileAccess.file_exists(target)).is_false()
