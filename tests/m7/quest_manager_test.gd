extends GdUnitTestSuite
## The Quests autoload (M7 plan D1, D5; TDD §7, §8.2): reads delegate to its one QuestBook, can_start and
## available_approaches read GameState's world, `changed` is sent once per real change, the save section
## is validated before anything loads, and a missing or wrong registry file is reported once and behaves
## as an empty registry.
##
## Quests and GameState are the real autoloads, shared by the whole run: every test starts and ends with
## both reset, the fixture registry injected, and the default registry path. The lazy-load test writes a
## registry under user://test_saves/quest_manager/ and deletes it.

const F := preload("res://tests/m7/fixtures/quest_fixtures.gd")
const TEST_DIR := "user://test_saves/quest_manager"
const MISSING_PATH := "res://tests/m7/fixtures/quest_no_such_registry.tres"

var _changed_count: int = 0


func before_test() -> void:
	_reset_autoloads()
	Quests.registry = F.registry()
	Quests.changed.connect(_on_changed)
	_changed_count = 0


func after_test() -> void:
	if Quests.changed.is_connected(_on_changed):
		Quests.changed.disconnect(_on_changed)
	_reset_autoloads()
	Quests.registry = null
	_delete_test_dir()


func _reset_autoloads() -> void:
	Quests.reset()
	Quests.registry_path = QuestRegistry.PATH
	GameState.reset()


func _delete_test_dir() -> void:
	var dir := DirAccess.open(TEST_DIR)
	if dir == null:
		return
	for file: String in dir.get_files():
		dir.remove(file)
	DirAccess.remove_absolute(TEST_DIR)


func _on_changed() -> void:
	_changed_count += 1


func _start_main() -> void:
	Quests.book().start(F.MAIN, GameState.world_view())


func test_reads_delegate_to_the_live_book() -> void:
	assert_object(Quests.book()).is_same(Quests.book())
	_start_main()
	Quests.book().record_approach(F.MAIN, F.TALK)
	Quests.book().complete_objective(F.MAIN, F.COMMON)
	Quests.book().record_outcome(F.MAIN, F.EXPOSED)
	assert_str(String(Quests.status(F.MAIN))).is_equal("active")
	assert_str(String(Quests.approach(F.MAIN))).is_equal("talk")
	assert_str(String(Quests.outcome(F.MAIN))).is_equal("exposed")
	assert_bool(Quests.is_objective_done(F.MAIN, F.COMMON)).is_true()
	assert_bool(Quests.is_objective_done(F.MAIN, F.CONVERGE)).is_false()
	assert_str(String(Quests.status(F.GATED))).is_equal("inactive")
	assert_object(Quests.book().registry).is_same(Quests.registry)


func test_can_start_reads_game_state() -> void:
	assert_bool(Quests.can_start(F.MAIN)).is_true()
	assert_bool(Quests.can_start(F.GATED)).is_false()
	GameState.set_flag(F.FLAG_GATE)
	assert_bool(Quests.can_start(F.GATED)).is_true()
	_start_main()
	assert_bool(Quests.can_start(F.MAIN)).is_false()
	Quests.book().fail(F.MAIN)
	assert_bool(Quests.can_start(F.MAIN)).is_false()
	var result: Array[bool] = []
	await assert_error(func() -> void: result.append(Quests.can_start(&"quest_test_nope"))) \
			.is_push_error("Quests.can_start(): unknown quest 'quest_test_nope'.")
	assert_bool(result[0]).is_false()


func test_available_approaches_follow_game_state_in_authored_order() -> void:
	assert_array(Quests.available_approaches(F.MAIN)).is_empty()
	_start_main()
	assert_array(_ids(Quests.available_approaches(F.MAIN))).is_equal([F.TALK])
	GameState.set_flag(F.FLAG_SNEAK_OK)
	assert_array(_ids(Quests.available_approaches(F.MAIN))).is_equal([F.TALK, F.SNEAK])
	Quests.book().record_approach(F.MAIN, F.SNEAK)
	Quests.book().complete_objective(F.MAIN, F.OBJ_SNEAK)
	Quests.book().complete_objective(F.MAIN, F.COMMON)
	Quests.book().complete_objective(F.MAIN, F.CONVERGE)
	assert_str(String(Quests.status(F.MAIN))).is_equal("completed")
	assert_array(Quests.available_approaches(F.MAIN)).is_empty()
	await assert_error(func() -> void: Quests.available_approaches(&"quest_test_nope")) \
			.is_push_error("Quests.available_approaches(): unknown quest 'quest_test_nope'.")


func test_notify_changed_sends_changed_once() -> void:
	Quests.notify_changed()
	assert_int(_changed_count).is_equal(1)


func test_reset_sends_changed_only_when_something_changed_and_keeps_the_registry() -> void:
	var registry := Quests.registry
	Quests.reset()
	assert_int(_changed_count).is_equal(0)
	_start_main()
	Quests.book().fail(F.MAIN)
	Quests.reset()
	assert_int(_changed_count).is_equal(1)
	assert_str(String(Quests.status(F.MAIN))).is_equal("inactive")
	assert_array(Quests.book().take_pending_consequences()).is_empty()
	assert_object(Quests.registry).is_same(registry)


func test_save_data_delegates_to_the_book() -> void:
	_start_main()
	Quests.book().record_approach(F.MAIN, F.TALK)
	var data := Quests.to_save_data()
	assert_dict(data).is_equal(Quests.book().to_dict())
	assert_str(Quests.validate_save_data(data)).is_empty()
	assert_str(Quests.validate_save_data({"quest_test_nope": {}})).is_equal("unknown quest 'quest_test_nope'")


func test_load_save_data_loads_a_valid_section_and_sends_changed_once() -> void:
	_start_main()
	var parsed: Dictionary = JSON.parse_string(JSON.stringify({
		"quest_test_followup": {"status": "completed", "objectives": ["obj_test_followup"], "approach": "",
				"outcome": ""},
	}))
	Quests.load_save_data(parsed)
	assert_int(_changed_count).is_equal(1)
	assert_str(String(Quests.status(F.MAIN))).is_equal("inactive")
	assert_str(String(Quests.status(F.FOLLOWUP))).is_equal("completed")
	assert_dict(Quests.to_save_data()).is_equal(parsed)

	Quests.load_save_data(parsed)
	assert_int(_changed_count).is_equal(1)
	Quests.load_save_data({})
	assert_int(_changed_count).is_equal(2)
	assert_dict(Quests.to_save_data()).is_empty()


func test_load_save_data_refuses_an_invalid_section_with_nothing_changed() -> void:
	_start_main()
	Quests.book().complete_objective(F.MAIN, F.COMMON)
	var before := Quests.to_save_data()
	var bad := {"quest_test_main": {"status": "completed", "objectives": ["obj_test_nope"], "approach": "",
			"outcome": ""}}
	await assert_error(func() -> void: Quests.load_save_data(bad)) \
			.is_push_error("Quests.load_save_data(): quest 'quest_test_main': unknown objective 'obj_test_nope'; nothing changed.")
	assert_dict(Quests.to_save_data()).is_equal(before)
	assert_int(_changed_count).is_equal(0)


func test_a_missing_registry_file_is_reported_once_and_knows_no_quests() -> void:
	Quests.registry = null
	Quests.registry_path = MISSING_PATH
	await assert_error(func() -> void: Quests.status(F.MAIN)) \
			.is_push_error("Quests: no quest registry at '%s'; no quests are known." % MISSING_PATH)
	await assert_error(func() -> void: Quests.status(F.MAIN)).is_success()
	await assert_error(func() -> void: Quests.to_save_data()).is_success()
	assert_dict(Quests.to_save_data()).is_empty()
	assert_str(Quests.validate_save_data({})).is_empty()
	assert_str(Quests.validate_save_data({"quest_test_main": {}})).is_equal("unknown quest 'quest_test_main'")
	await assert_error(func() -> void: Quests.book().start(F.MAIN, GameState.world_view())) \
			.is_push_error("QuestBook.start(): unknown quest 'quest_test_main'; nothing changed.")
	await assert_error(func() -> void: Quests.can_start(F.MAIN)) \
			.is_push_error("Quests.can_start(): unknown quest 'quest_test_main'.")
	assert_object(Quests.registry).is_null()
	assert_int(_changed_count).is_equal(0)


func test_a_file_that_isnt_a_quest_registry_is_reported() -> void:
	Quests.registry = null
	Quests.registry_path = ConsequenceRegistry.PATH
	await assert_error(func() -> void: Quests.status(F.MAIN)) \
			.is_push_error("Quests: '%s' is not a QuestRegistry; no quests are known." % ConsequenceRegistry.PATH)
	assert_object(Quests.registry).is_null()


func test_the_registry_is_loaded_lazily_from_its_path() -> void:
	DirAccess.make_dir_recursive_absolute(TEST_DIR)
	var path := TEST_DIR.path_join("quest_registry.tres")
	assert_int(ResourceSaver.save(F.registry(), path)).is_equal(OK)
	Quests.registry = null
	Quests.registry_path = path
	assert_bool(Quests.can_start(F.MAIN)).is_true()
	assert_object(Quests.registry).is_not_null()
	assert_bool(Quests.registry.has(F.FOLLOWUP)).is_true()


static func _ids(approaches: Array[ApproachData]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for approach: ApproachData in approaches:
		ids.append(approach.id)
	return ids
