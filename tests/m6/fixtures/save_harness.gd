extends Node
## The world SaveManager's tests run in: the real SaveManager, GameState and SceneRouter autoloads, with
## SceneRouter set up on M4's router harness (real player, instant fades) and this folder's fixture
## registry (loc_save_a, loc_save_b). Saves go to `user://test_saves/<suite>/`, never user://saves/.
##
## Add it as a child in before_test() and call `close()` in after_test(): that deletes the folder and puts
## back everything it changed on the autoloads (save_dir, migrations, save_file, the router's registry and
## fade times, GameState, and Quests with its registry: M7 tests inject a fixture quest registry; M8 (Vitals until M14):
## reset with GameState, and SaveManager's last checkpoint, forgotten on both sides; M9: Headquarters and
## NightCycle, reset with GameState; M10: Roster, reset with GameState; M11: Factions, reset with GameState).
## envelope() writes every MANAGERS section (version 6 since M11).

const RouterHarness := preload("res://tests/m4/fixtures/router_harness.gd")
const REGISTRY_PATH := "res://tests/m6/fixtures/save_registry.tres"
const ROOM_A := &"loc_save_a"
const ROOM_B := &"loc_save_b"
## Every wait gives up after this many frames instead of hanging.
const WAIT_FRAMES := 300

var router_harness: RouterHarness = null
var dir: String = ""
## Every save_finished and load_finished, as [slot, error].
var saves: Array[Array] = []
var loads: Array[Array] = []

var _saved_registry: LocationRegistry = null
var _saved_fades: Array[float] = []
var _saved_dir: String = ""
var _saved_migrations: SaveMigrations = null
var _saved_file: SaveFile = null
var _saved_quest_registry: QuestRegistry = null


## `suite` names the folder: user://test_saves/<suite>/.
func _init(suite: String) -> void:
	dir = "user://test_saves".path_join(suite)
	_saved_registry = SceneRouter.registry
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	_saved_dir = SaveManager.save_dir
	_saved_migrations = SaveManager.migrations
	_saved_file = SaveManager.save_file
	_saved_quest_registry = Quests.registry
	delete_folder()
	SaveManager.save_dir = dir
	SaveManager.save_file = SaveFile.new()
	GameState.reset()
	Quests.reset()
	SaveManager.clear_last_checkpoint()
	router_harness = RouterHarness.new()
	add_child(router_harness)
	attach_router()
	SaveManager.save_finished.connect(_on_save_finished)
	SaveManager.load_finished.connect(_on_load_finished)


## (Re)sets SceneRouter up with the router harness and the fixture registry.
func attach_router() -> void:
	router_harness.attach(SceneRouter)
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry


func close() -> void:
	SaveManager.save_finished.disconnect(_on_save_finished)
	SaveManager.load_finished.disconnect(_on_load_finished)
	SaveManager.save_dir = _saved_dir
	SaveManager.migrations = _saved_migrations
	SaveManager.save_file = _saved_file
	SceneRouter.registry = _saved_registry
	SceneRouter.fade_out_seconds = _saved_fades[0]
	SceneRouter.fade_in_seconds = _saved_fades[1]
	SceneRouter.first_fade_in_seconds = _saved_fades[2]
	GameState.reset()
	Quests.registry = _saved_quest_registry
	Quests.reset()
	SaveManager.clear_last_checkpoint()
	delete_folder()
	# The shared parent goes too once no suite's folder is left in it (removing a non-empty one fails).
	DirAccess.remove_absolute(dir.get_base_dir())


## Waits (frame by frame, capped) until `done` returns true. Returns whether it did.
func wait_until(done: Callable) -> bool:
	for frame: int in WAIT_FRAMES:
		if done.call():
			return true
		await get_tree().process_frame
	return bool(done.call())


## Travels to `location_id`/`spawn_id` and waits for the fade-in to end.
func travel(location_id: StringName, spawn_id: StringName) -> bool:
	SceneRouter.go_to(location_id, spawn_id)
	return await wait_until(func() -> bool: return not SceneRouter.is_transitioning())


## Loads `slot` and waits until SaveManager is no longer busy. Returns load_slot()'s result.
func load_and_wait(slot: int) -> Error:
	var error := SaveManager.load_slot(slot)
	await wait_until(func() -> bool: return not SaveManager.is_busy() and not SceneRouter.is_transitioning())
	return error


## The path of `slot`'s file, as SaveManager names it.
func slot_path(slot: int) -> String:
	return dir.path_join("autosave.json" if slot == SaveManager.AUTOSAVE_SLOT else "slot_%d.json" % slot)


func write_text(path: String, text: String) -> void:
	write_bytes(path, text.to_utf8_buffer())


func write_bytes(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func read_json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(read_text(path))
	return data if data is Dictionary else {}


## A valid save as written today (SAVE_VERSION), with every manager's current section.
func envelope(location_id: StringName = ROOM_A, spawn_id: StringName = &"start") -> Dictionary:
	return SaveEnvelope.build(SaveManager.SAVE_VERSION, "0.1.0", 1793600000, 61, location_id, spawn_id, {
		SaveManager.SECTION_GAME_STATE: GameState.to_save_data(),
		SaveManager.SECTION_QUESTS: Quests.to_save_data(),
		SaveManager.SECTION_HEADQUARTERS: Headquarters.to_save_data(),
		SaveManager.SECTION_ROSTER: Roster.to_save_data(),
		SaveManager.SECTION_NIGHT_CYCLE: NightCycle.to_save_data(),
		SaveManager.SECTION_FACTIONS: Factions.to_save_data(),
	})


## Deletes the test folder and everything in it (it only ever holds this suite's files and folders).
func delete_folder() -> void:
	_delete_tree(dir)


static func _delete_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub: String in DirAccess.get_directories_at(path):
		_delete_tree(path.path_join(sub))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)


func _on_save_finished(slot: int, error: Error) -> void:
	saves.append([slot, error])


func _on_load_finished(slot: int, error: Error) -> void:
	loads.append([slot, error])
