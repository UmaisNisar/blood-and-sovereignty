class_name MachineSettings
extends RefCounted
## Per-machine settings other than the audio volumes (M14 E9; offered to the guidance work for its "Hints"
## switch, E4): one value in its own section of the same ConfigFile as the audio settings, never in a save.
##
## Always pass `Audio.settings_path` as `path`: the real game's Main sets it to the real file, and every test sets
## it under `user://test_settings/`, so a test can never reach the player's file through this class (the guard in
## tests/m12/director_settings_guard_test.gd covers that path). An empty path reads the default and writes nothing.
##
## Each write keeps every other section and key of the file (the audio settings included), and writes only when
## the stored value really changes (M12 rule: settings are written only on a net change). A file that exists but
## can't be read or parsed (locked, damaged) is never written over: the write is refused with its error and a
## warning, so the player's other settings survive (M14 review). A write goes to `<path>.tmp` first and replaces the
## file only once complete, so a crash mid-write leaves the old file.

## Appended to the path for the write in progress.
const TEMP_SUFFIX := ".tmp"


## The value at [section] key in `path`; `default` when the path is empty, the file is missing or damaged, the
## key is absent, or the stored value's type differs from `default`'s.
static func read(path: String, section: String, key: String, default: Variant) -> Variant:
	if path.is_empty() or not FileAccess.file_exists(path):
		return default
	var file := ConfigFile.new()
	if file.load(path) != OK or not file.has_section_key(section, key):
		return default
	var value: Variant = file.get_value(section, key)
	return value if typeof(value) == typeof(default) else default


## Stores `value` at [section] key in `path`, keeping the rest of the file. OK without writing when the file
## already holds that value; ERR_UNCONFIGURED, touching nothing, when `path` is empty; the read error, touching
## nothing, when the file exists but can't be read.
static func write(path: String, section: String, key: String, value: Variant) -> Error:
	if path.is_empty():
		return ERR_UNCONFIGURED
	var file := open_for_update(path)
	if file == null:
		return ERR_FILE_CANT_READ
	if file.has_section_key(section, key):
		var old: Variant = file.get_value(section, key)
		if typeof(old) == typeof(value) and old == value:
			return OK
	file.set_value(section, key, value)
	return save(file, path)


## The file at `path` as it is, to change and `save`: an empty ConfigFile when there is none yet (a first run);
## null, with a warning, when it exists but can't be read or parsed (nothing may then be written over it).
static func open_for_update(path: String) -> ConfigFile:
	var file := ConfigFile.new()
	if FileAccess.file_exists(path):
		var error := file.load(path)
		if error != OK:
			push_warning("MachineSettings: %s exists but could not be read (%s); it is left as it is and the change is not saved."
					% [path, error_string(error)])
			return null
	return file


## Writes `file` to `path` (through `<path>.tmp`, then a rename), creating its folder if needed. On a failure the
## file at `path` is unchanged and the temporary file removed.
static func save(file: ConfigFile, path: String) -> Error:
	var folder := path.get_base_dir()
	if not folder.is_empty() and not DirAccess.dir_exists_absolute(folder):
		var made := DirAccess.make_dir_recursive_absolute(folder)
		if made != OK:
			return made
	var temp := path + TEMP_SUFFIX
	var error := file.save(temp)
	if error == OK:
		error = DirAccess.rename_absolute(temp, path)
	if error != OK and FileAccess.file_exists(temp):
		DirAccess.remove_absolute(temp)
	return error
