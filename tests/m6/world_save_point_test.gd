extends GdUnitTestSuite
## SavePoint (M6 plan D6): using it autosaves at its checkpoint (the enclosing Location's id and its
## `spawn_id`), then sends `EventBus.save_point_used` with the same ids and the autosave's result (OK, or
## the error, so the save menu can tell the player), even when the autosave fails. A
## missing Location, an empty spawn_id or a spawn the location doesn't have is a content error: it warns,
## saves nothing and opens nothing.
##
## Most tests use a double for the autosave (`SavePoint.autosave_call`). The last one goes through the real
## SaveManager autoload, with `save_dir` pointed at user://test_saves/world_save_point/, and checks it
## through `save_finished`.

const LOCATION_ID := &"loc_test_save_point"
const SPAWN := &"rest"
const TEST_SAVE_DIR := "user://test_saves/world_save_point"

var _location: Location
var _save_point: SavePoint
## [location_id, spawn_id] per autosave the double received.
var _saves: Array[Array] = []
## [location_id, spawn_id, autosave_error] per save_point_used.
var _used: Array[Array] = []
## "save" and "used", in the order they happened.
var _order: PackedStringArray = []
var _autosave_result: Error = OK


func before_test() -> void:
	GameState.reset()
	_saves = []
	_used = []
	_order = PackedStringArray()
	_autosave_result = OK
	EventBus.save_point_used.connect(_on_used)
	_location = Location.new()
	_location.location_id = LOCATION_ID
	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	_location.add_child(spawns)
	var spawn := SpawnPoint.new()
	spawn.name = String(SPAWN)
	spawns.add_child(spawn)
	var sorted := Node2D.new()
	sorted.name = "Sorted"
	_location.add_child(sorted)
	_save_point = SavePoint.new()
	_save_point.name = "SavePoint"
	_save_point.spawn_id = SPAWN
	_save_point.autosave_call = _double_autosave
	sorted.add_child(_save_point)
	get_tree().root.add_child(_location)


func after_test() -> void:
	EventBus.save_point_used.disconnect(_on_used)
	if is_instance_valid(_location):
		_location.free()
	GameState.reset()


func _double_autosave(location_id: StringName, spawn_id: StringName) -> Error:
	_saves.append([location_id, spawn_id])
	_order.append("save")
	return _autosave_result


func _on_used(location_id: StringName, spawn_id: StringName, autosave_error: Error) -> void:
	_used.append([location_id, spawn_id, autosave_error])
	_order.append("used")


func test_the_verb_is_rest() -> void:
	assert_str(_save_point.verb).is_equal("Rest")


func test_using_it_autosaves_at_its_checkpoint_then_opens_the_save_menu() -> void:
	_save_point.interact(auto_free(Node2D.new()))
	assert_array(_saves).is_equal([[LOCATION_ID, SPAWN]])
	assert_array(_used).is_equal([[LOCATION_ID, SPAWN, OK]])
	assert_array(Array(_order)).is_equal(["save", "used"])


func test_the_location_id_comes_from_the_nearest_location_ancestor() -> void:
	# Deeper inside the location (under a prop), the checkpoint is still this location's.
	var holder := Node2D.new()
	(_location.get_node(^"Sorted") as Node).add_child(holder)
	_save_point.reparent(holder)
	_save_point.interact(auto_free(Node2D.new()))
	assert_array(_used).is_equal([[LOCATION_ID, SPAWN, OK]])
	assert_object(_save_point.find_location()).is_same(_location)


func test_a_failed_autosave_still_opens_the_save_menu_with_its_error() -> void:
	_autosave_result = ERR_CANT_CREATE
	_save_point.interact(auto_free(Node2D.new()))
	assert_int(_saves.size()).is_equal(1)
	assert_array(_used).is_equal([[LOCATION_ID, SPAWN, ERR_CANT_CREATE]])


func test_the_autosave_error_is_passed_through_as_it_is() -> void:
	_autosave_result = ERR_BUSY
	_save_point.interact(auto_free(Node2D.new()))
	_autosave_result = OK
	_save_point.interact(auto_free(Node2D.new()))
	assert_array(_used).is_equal([[LOCATION_ID, SPAWN, ERR_BUSY], [LOCATION_ID, SPAWN, OK]])


func test_an_autosave_that_returns_no_error_code_counts_as_failed() -> void:
	_save_point.autosave_call = func(_location_id: StringName, _spawn_id: StringName) -> Variant: return null
	_save_point.interact(auto_free(Node2D.new()))
	assert_array(_used).is_equal([[LOCATION_ID, SPAWN, FAILED]])


func test_a_disabled_save_point_does_nothing() -> void:
	_save_point.enabled = false
	_save_point.interact(auto_free(Node2D.new()))
	assert_array(_saves).is_empty()
	assert_array(_used).is_empty()


func test_an_empty_spawn_id_warns_and_does_nothing() -> void:
	_save_point.spawn_id = &""
	await assert_error(func() -> void: _save_point.interact(auto_free(Node2D.new()))) \
			.is_push_warning("SavePoint 'SavePoint' (loc_test_save_point) has no spawn_id; nothing saved.")
	assert_array(_saves).is_empty()
	assert_array(_used).is_empty()


func test_a_spawn_the_location_lacks_warns_and_does_nothing() -> void:
	_save_point.spawn_id = &"no_such_spawn"
	await assert_error(func() -> void: _save_point.interact(auto_free(Node2D.new()))) \
			.is_push_warning("SavePoint 'SavePoint': location loc_test_save_point has no spawn point 'no_such_spawn'; nothing saved.")
	assert_array(_saves).is_empty()
	assert_array(_used).is_empty()


func test_outside_a_location_it_warns_and_does_nothing() -> void:
	var loose := SavePoint.new()
	loose.name = "Loose"
	loose.spawn_id = SPAWN
	loose.autosave_call = _double_autosave
	var parent := Node2D.new()
	parent.add_child(loose)
	get_tree().root.add_child(parent)
	await assert_error(func() -> void: loose.interact(auto_free(Node2D.new()))) \
			.is_push_warning("SavePoint 'Loose' is not inside a Location; nothing saved.")
	assert_array(_saves).is_empty()
	assert_array(_used).is_empty()
	parent.free()


## Through the real SaveManager (A1's, M6 plan §3): with no double, the save point calls
## `SaveManager.autosave`, which reports on `save_finished` with the autosave slot.
func test_without_a_double_it_autosaves_through_save_manager() -> void:
	var saved_dir: String = SaveManager.save_dir
	SaveManager.save_dir = TEST_SAVE_DIR
	var finished: Array[Array] = []
	var on_finished := func(slot: int, error: Error) -> void: finished.append([slot, error])
	SaveManager.save_finished.connect(on_finished)
	# A real checkpoint: the save manager checks the location and spawn exist (M6 plan D3).
	var study := (load("res://world/locations/demo/study.tscn") as PackedScene).instantiate() as Location
	get_tree().root.add_child(study)
	var real_point := study.find_children("*", "SavePoint", true, false)[0] as SavePoint
	real_point.interact(auto_free(Node2D.new()))
	for i: int in 120:
		if not finished.is_empty():
			break
		await get_tree().process_frame
	SaveManager.save_finished.disconnect(on_finished)
	study.free()
	var file_written: bool = FileAccess.file_exists(TEST_SAVE_DIR.path_join("autosave.json"))
	_delete_test_saves()
	SaveManager.save_dir = saved_dir
	assert_array(_used).is_equal([[&"loc_demo_study", &"rest", OK]])
	assert_array(finished).is_equal([[SaveManager.AUTOSAVE_SLOT, OK]])
	assert_bool(file_written).is_true()


func _delete_test_saves() -> void:
	var dir := DirAccess.open(TEST_SAVE_DIR)
	if dir == null:
		return
	for file: String in dir.get_files():
		dir.remove(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_DIR))
