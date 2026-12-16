class_name AudioSettings
extends RefCounted
## The player's audio settings (M12 plan G5): one volume per bus (AudioIds.BUSES, 0.0–1.0), a mute switch and
## (M14 E9) the "Text sounds" switch (dialogue typing ticks; on by default), kept per machine in a ConfigFile, separate from game saves. Pure data plus load and save; the
## `Audio` autoload applies it to the AudioServer. A missing or damaged file, or a damaged value, falls back to
## the defaults and says why in `problem` (empty when the file was read cleanly). `apply_bus` puts a volume on
## the AudioServer's bus (0.0 mutes it; `muted` mutes Master).

## The real game's file (Main sets `Audio.settings_path` to it). Tests never use it: they use
## `user://test_settings/<suite>.cfg`.
const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "audio"
const MUTED_KEY := "muted"
const TEXT_SOUNDS_KEY := "text_sounds"
const VERSION_KEY := "version"
const VERSION := 1
## A bus at volume 0.0 is set this low, and muted.
const SILENT_DB := -80.0
## Music starts a little below the effects so gameplay cues (an enemy's wind-up, a guard's alarm) stay
## readable over the score by default (owner, M12: wind-up cues distinct and readable). The player can raise
## it. Every other bus starts at full volume; the mix itself lives in each sound's `volume_db`.
const DEFAULT_VOLUMES: Dictionary[StringName, float] = {
	AudioIds.MASTER: 1.0,
	AudioIds.MUSIC: 0.8,
	AudioIds.AMBIENCE: 1.0,
	AudioIds.SFX: 1.0,
}

var volumes: Dictionary[StringName, float] = DEFAULT_VOLUMES.duplicate()
var muted: bool = false
## Whether dialogue text ticks while it types (M14 E9).
var text_sounds: bool = true
## Why the last load fell back to defaults, in whole or in part; empty when it read cleanly.
var problem: String = ""


## A volume as stored: 0.0–1.0; anything that is not a finite number becomes `fallback`.
static func clamp_volume(value: float, fallback: float = 1.0) -> float:
	if is_nan(value) or is_inf(value):
		return fallback
	return clampf(value, 0.0, 1.0)


## The ConfigFile key for a bus ("master", "music", "ambience", "sfx").
static func key_for(bus: StringName) -> String:
	return String(bus).to_lower()


func reset() -> void:
	volumes = DEFAULT_VOLUMES.duplicate()
	muted = false
	text_sounds = true


func get_volume(bus: StringName) -> float:
	return volumes.get(bus, 1.0)


## Returns false for a bus that is not one of AudioIds.BUSES (nothing changes).
func set_volume(bus: StringName, value: float) -> bool:
	if not volumes.has(bus):
		return false
	volumes[bus] = clamp_volume(value, volumes[bus])
	return true


## Sets the AudioServer bus `bus` to this volume (0.0 mutes the bus; `muted` mutes Master). Returns false
## when the bus layout has no such bus.
func apply_bus(bus: StringName) -> bool:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return false
	var value := get_volume(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(value) if value > 0.0 else SILENT_DB)
	AudioServer.set_bus_mute(index, value <= 0.0 or (bus == AudioIds.MASTER and muted))
	return true


## Reads `path`. A missing file (the first run) gives ERR_FILE_NOT_FOUND and the defaults; a damaged file
## gives its parse error and the defaults; a damaged value keeps the default for that value only (OK is
## still returned, and `problem` names the value). Out-of-range volumes are clamped silently.
func load_from(path: String) -> Error:
	reset()
	problem = ""
	if not FileAccess.file_exists(path):
		problem = "no settings file at %s; using defaults" % path
		return ERR_FILE_NOT_FOUND
	var file := ConfigFile.new()
	var error := file.load(path)
	if error != OK:
		problem = "settings file %s could not be read (%s); using defaults" % [path, error_string(error)]
		return error
	var damaged: PackedStringArray = []
	for bus: StringName in AudioIds.BUSES:
		var key := key_for(bus)
		if not file.has_section_key(SECTION, key):
			continue
		var value: Variant = file.get_value(SECTION, key)
		if value is float or value is int:
			volumes[bus] = clamp_volume(float(value), DEFAULT_VOLUMES[bus])
		else:
			damaged.append(key)
	for key: String in [MUTED_KEY, TEXT_SOUNDS_KEY]:
		if not file.has_section_key(SECTION, key):
			continue
		var value: Variant = file.get_value(SECTION, key)
		if value is bool:
			set(key, value)
		else:
			damaged.append(key)
	if not damaged.is_empty():
		problem = "settings file %s has damaged values (%s); those use defaults" % [path, ", ".join(damaged)]
	return OK


## Writes every volume and both switches to `path`, creating its folder if needed. Other sections of the file
## (MachineSettings: the "Hints" switch, M14) are kept; a file that exists but can't be read is left untouched and
## ERR_FILE_CANT_READ returned (Audio.save_settings warns that the change lasts until the game closes).
func save_to(path: String) -> Error:
	var file := MachineSettings.open_for_update(path)
	if file == null:
		return ERR_FILE_CANT_READ  # an unreadable file is never written over (MachineSettings)
	file.set_value(SECTION, VERSION_KEY, VERSION)
	for bus: StringName in AudioIds.BUSES:
		file.set_value(SECTION, key_for(bus), get_volume(bus))
	file.set_value(SECTION, MUTED_KEY, muted)
	file.set_value(SECTION, TEXT_SOUNDS_KEY, text_sounds)
	return MachineSettings.save(file, path)
