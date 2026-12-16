extends "res://tests/m13/qa_session_m13.gd"
## QA M14 (test harness, not game code): the M13 title session (tests/m13/qa_session_m13.gd) with M14's own folders,
## the M14 driver (tests/m14/qa_driver_m14.gd) and the Hints setting. Everything else is M13's: the real registries,
## GameState.reset() with Factions, no last checkpoint, 0 s fades, the title instanced under the suite (never the
## started scene, so it never names or reads the player's settings file), the scene switcher and the end card's
## "Return to title". Saves only under user://test_saves/m14_qa/, settings only in a file under
## user://test_settings/m14_qa/, both set before the title or Main is ready; never user://saves or
## user://settings.cfg. stop() undoes it all and removes the M14 roots when they are empty.

const Driver14 := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_ROOT_M14 := "user://test_saves/m14_qa/"
const SETTINGS_DIR_M14 := "user://test_settings/m14_qa/"


## As M13's start_title, with M14's roots. The save folder is emptied first unless `keep_saves`.
func start_m14(parent: Node, save_dir: String, settings_file: String, keep_saves: bool = false) -> Driver14:
	assert(save_dir.begins_with(SAVE_ROOT_M14) and save_dir.length() > SAVE_ROOT_M14.length())
	assert(settings_file.begins_with(SETTINGS_DIR_M14) and settings_file.get_extension() == "cfg")
	_parent = parent
	_settings_file = settings_file
	var volumes: Dictionary = {}
	for bus: StringName in AudioIds.BUSES:
		volumes[bus] = Audio.get_volume(bus)
	_audio_saved = {"path": Audio.settings_path, "volumes": volumes, "muted": Audio.is_muted(),
			"text_sounds": Audio.text_sounds_enabled()}
	delete_settings_file()
	Audio.settings_path = settings_file
	Factions.reset()
	_dir = save_dir
	_saved = {"consequences": GameState.consequence_registry, "quests": Quests.registry,
			"quests_path": Quests.registry_path, "dir": SaveManager.save_dir, "registry": SceneRouter.registry,
			"fades": [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]}
	GameState.consequence_registry = null
	Quests.registry = null
	Quests.registry_path = QuestRegistry.PATH
	GameState.reset()
	Quests.reset()
	SaveManager.clear_last_checkpoint()
	if not keep_saves:
		Driver.delete_dir(_dir)
	SaveManager.save_dir = _dir
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry
	_set_fades(0.0, 0.0, 0.0)
	SliceEndCard.reset_session()
	d = Driver14.new(null)
	open_title()
	await (d as Driver14).frames(2)
	return d as Driver14


## Writes the suite's settings file (only ever under SETTINGS_DIR_M14): `[section] key = value`.
func write_setting(section: String, key: String, value: Variant) -> void:
	assert(_settings_file.begins_with(SETTINGS_DIR_M14))
	DirAccess.make_dir_recursive_absolute(SETTINGS_DIR_M14)
	var config := ConfigFile.new()
	config.load(_settings_file)
	config.set_value(section, key, value)
	config.save(_settings_file)


func stop() -> void:
	await super()
	for folder: String in [SETTINGS_DIR_M14, SAVE_ROOT_M14]:
		if DirAccess.dir_exists_absolute(folder) and DirAccess.get_files_at(folder).is_empty() \
				and DirAccess.get_directories_at(folder).is_empty():
			DirAccess.remove_absolute(folder)
