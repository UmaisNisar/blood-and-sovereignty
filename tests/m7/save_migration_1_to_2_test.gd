extends GdUnitTestSuite
## The first real migration, version 1 → 2 (M7 plan D5, TDD §6.4): it adds an empty `quests` section and
## changes nothing else. A `quests` key already in a version-1 file is replaced, never trusted: version 1
## (M6) never wrote one and ignored it as an unknown key, so replacing it loads the save exactly as M6 did,
## and a version-1 file can never start, complete or fail a quest. A version-1 file with a malformed body
## is migrated and then refused by the envelope check with nothing changed. Loading never writes the file.
## Real autoloads; the M6 fixture locations; the fixture quest registry (fixtures/save_quest_fixture.gd).

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const QuestFixture := preload("res://tests/m7/fixtures/save_quest_fixture.gd")
const GENUINE := "res://tests/m7/fixtures/m6_genuine_rich_slot_2.json"
const ROOM_A := Harness.ROOM_A
const ROOM_B := Harness.ROOM_B
const Status := SaveSlotSummary.Status

var _h: Harness


func before_test() -> void:
	_h = Harness.new("m7_migration")
	add_child(_h)
	Quests.registry = QuestFixture.registry()
	Quests.reset()


func after_test() -> void:
	_h.close()
	_h.free()


func _genuine() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(GENUINE))


## A version-1 file at room A, as M6 wrote it: GameState's section and no quests.
func _version_1(change: Dictionary = {}) -> Dictionary:
	var data := _h.envelope(ROOM_A, &"start")
	data[SaveEnvelope.KEY_SAVE_VERSION] = 1
	data.erase(SaveManager.SECTION_QUESTS)
	for key: String in change:
		if typeof(change[key]) == TYPE_NIL:
			data.erase(key)
		else:
			data[key] = change[key]
	return data


## Some state to prove a refused load leaves alone: a flag, the night, and an active quest.
func _set_current_state() -> void:
	GameState.set_flag(&"flag_test_current")
	GameState.set_night(6)
	Quests.book().start(QuestFixture.WATCH, GameState.world_view())
	assert_str(Quests.status(QuestFixture.WATCH)).is_equal(QuestStatus.ACTIVE)


## The 1 → 2 step on its own (since M8 the game's chain goes on to 3; that step is tests/m8/).
func test_the_step_adds_an_empty_quests_section_and_changes_nothing_else() -> void:
	var original := _genuine()
	var untouched := original.duplicate(true)
	var migrations := SaveMigrations.new(2, {1: SaveMigrations.game_chain()[1]})

	var migrated := migrations.migrate(original, 1)

	assert_str(migrations.failure).is_empty()
	assert_int(int(migrated["save_version"])).is_equal(2)
	assert_dict(migrated["quests"]).is_empty()
	var rest := migrated.duplicate(true)
	rest.erase("quests")
	rest.erase("save_version")
	var expected := untouched.duplicate(true)
	expected.erase("save_version")
	assert_dict(rest).is_equal(expected)
	assert_dict(original).is_equal(untouched)  # The caller's data is never changed.


func test_the_step_alone_returns_the_same_save_with_quests() -> void:
	var step: Callable = SaveMigrations.game_chain()[1]
	var data := {"save_version": 1, "game_state": {"night": 3}, "extra": [1]}

	assert_dict(step.call(data.duplicate(true))).is_equal(
			{"save_version": 1, "game_state": {"night": 3}, "extra": [1], "quests": {}})


## Each kind of junk under `quests` in a version-1 file, including a section that would be valid in version
## 2 (it would complete a quest if it were kept): replaced by {}, and the save loads with no quest started.
func test_a_quests_key_in_a_version_1_file_is_replaced_and_the_save_loads() -> void:
	var valid_looking := {String(QuestFixture.DONE): {"status": "completed", "objectives": ["obj_save_done_a",
			"obj_save_done_meet"], "approach": "sneak", "outcome": "outcome_save_quiet"}}
	var junk: Array = [valid_looking, {"quest_nope": {"status": "on fire"}}, [1, 2], "all done", 7, null]
	GameState.set_flag(&"flag_test_saved")
	var expected_game_state := GameState.to_save_data()
	for index: int in junk.size():
		var label := "junk %d (%s)" % [index, str(junk[index])]
		var data := _version_1()
		data["quests"] = junk[index]
		_h.write_text(_h.slot_path(1), JSON.stringify(data, "\t"))
		GameState.reset()
		_set_current_state()
		_h.loads.clear()

		var summary := SaveManager.get_summary(1)
		assert_int(summary.status).append_failure_message(label).is_equal(Status.READY)
		assert_int(summary.save_version).append_failure_message(label).is_equal(1)
		assert_int(await _h.load_and_wait(1)).append_failure_message(label).is_equal(OK)

		assert_array(_h.loads).append_failure_message(label).is_equal([[1, OK]])
		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(expected_game_state)
		assert_dict(Quests.to_save_data()).append_failure_message(label).is_empty()
		for quest_id: StringName in QuestFixture.ALL:
			assert_str(Quests.status(quest_id)).append_failure_message(label).is_equal(QuestStatus.INACTIVE)


## A malformed version-1 body still migrates (the step only adds `quests`), and the envelope check then
## refuses it as damage; a well-formed one whose checkpoint is gone is unusable. Nothing changes.
func test_a_version_1_file_with_a_malformed_body_is_refused_and_changes_nothing() -> void:
	# [name, the file's text, expected status, expected error]
	var corrupt := [Status.DAMAGED, ERR_FILE_CORRUPT]
	var cases: Array[Array] = [
		["game_state a list", JSON.stringify(_version_1({"game_state": []}))] + corrupt,
		["game_state missing", JSON.stringify(_version_1({"game_state": null}))] + corrupt,
		["game_state a string", JSON.stringify(_version_1({"game_state": "flags"}))] + corrupt,
		["checkpoint missing", JSON.stringify(_version_1({"checkpoint": null}))] + corrupt,
		["playtime a string", JSON.stringify(_version_1({"playtime_seconds": "61"}))] + corrupt,
		["saved_at missing", JSON.stringify(_version_1({"saved_at": null}))] + corrupt,
		["only a version", "{\"save_version\": 1}"] + corrupt,
		["version 1 and junk quests only", "{\"save_version\": 1, \"quests\": [1]}"] + corrupt,
		["truncated", JSON.stringify(_version_1()).left(40)] + corrupt,
		["unknown checkpoint", JSON.stringify(_version_1(
				{"checkpoint": {"location_id": "loc_save_gone", "spawn_id": "start"}}))] + [Status.DAMAGED,
				ERR_INVALID_DATA],
	]
	assert_bool(await _h.travel(ROOM_B, &"start")).is_true()
	_set_current_state()
	var game_state_before := GameState.to_save_data()
	var quests_before := Quests.to_save_data()
	var room := SceneRouter.current_location()
	for case: Array in cases:
		var label := "case '%s'" % case[0]
		_h.loads.clear()
		_h.write_text(_h.slot_path(1), case[1])
		SaveManager._playtime = 42.0

		assert_int(SaveManager.get_summary(1).status).append_failure_message(label).is_equal(case[2])
		assert_int(SaveManager.load_slot(1)).append_failure_message(label).is_equal(case[3])

		assert_array(_h.loads).append_failure_message(label).is_equal([[1, case[3]]])
		assert_bool(SceneRouter.is_transitioning()).append_failure_message(label).is_false()
		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(game_state_before)
		assert_dict(Quests.to_save_data()).append_failure_message(label).is_equal(quests_before)
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label).is_equal(42)
		assert_object(SceneRouter.current_location()).append_failure_message(label).is_same(room)
		assert_str(_h.read_text(_h.slot_path(1))).append_failure_message(label).is_equal(case[1])


## Reading, summarising and loading a version-1 save write nothing: the file stays version 1, with no
## backup and no .tmp, until the player saves.
func test_loading_a_version_1_save_never_writes() -> void:
	var text := JSON.stringify(_version_1(), "\t")
	_h.write_text(_h.slot_path(1), text)

	assert_int(SaveManager.get_summary(1).status).is_equal(Status.READY)
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_str(_h.read_text(_h.slot_path(1))).is_equal(text)
	assert_bool(FileAccess.file_exists(_h.slot_path(1) + SaveFile.BACKUP_SUFFIX)).is_false()
	assert_bool(FileAccess.file_exists(_h.slot_path(1) + SaveFile.TEMP_SUFFIX)).is_false()
	assert_array(DirAccess.get_files_at(_h.dir)).is_equal(PackedStringArray(["slot_1.json"]))
