extends "res://tests/m11/qa_session_m11.gd"
## QA M12 (test harness, not game code): M11's session (registries, GameState.reset() and Factions, the suite's
## own folder under user://test_saves/, never user://saves, 0 s fades, the real core/main/main.tscn), with the M12
## driver. Before Main exists it points `Audio.settings_path` at the suite's own file under
## user://test_settings/ (deleted before and after) and keeps the volumes and Mute it found, so nothing a test
## changes leaks out and the player's real settings file is never named, read or written. stop() puts the
## volumes, Mute, ducking and the path back exactly as they were.

const Driver12 := preload("res://tests/m12/qa_driver_m12.gd")
const SETTINGS_ROOT := "user://test_settings/"

var _settings_file: String = ""
var _audio_saved: Dictionary = {}


## `settings_file` must be a file under user://test_settings/.
func start_m12(parent: Node, save_dir: String, settings_file: String) -> Driver:
	assert(settings_file.begins_with(SETTINGS_ROOT) and settings_file.get_extension() == "cfg")
	_settings_file = settings_file
	var volumes: Dictionary = {}
	for bus: StringName in AudioIds.BUSES:
		volumes[bus] = Audio.get_volume(bus)
	_audio_saved = {"path": Audio.settings_path, "volumes": volumes, "muted": Audio.is_muted(),
			"text_sounds": Audio.text_sounds_enabled()}
	delete_settings_file()
	Audio.settings_path = settings_file
	var first: Driver = await super.start(parent, save_dir)
	first.dispose()
	d = Driver12.new(main)
	return d


func stop() -> void:
	await super()
	Audio.set_ducked(false)
	for bus: StringName in AudioIds.BUSES:
		Audio.set_volume(bus, float((_audio_saved.get("volumes", {}) as Dictionary).get(bus, 1.0)))
	Audio.set_muted(bool(_audio_saved.get("muted", false)))
	Audio.set_text_sounds(bool(_audio_saved.get("text_sounds", true)))
	Audio.settings_path = String(_audio_saved.get("path", ""))
	delete_settings_file()


## Deletes this suite's settings file (only ever one under user://test_settings/).
func delete_settings_file() -> void:
	if _settings_file.begins_with(SETTINGS_ROOT) and FileAccess.file_exists(_settings_file):
		DirAccess.remove_absolute(_settings_file)
