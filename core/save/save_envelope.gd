class_name SaveEnvelope
extends RefCounted
## The save file's outer layer (TDD §6.2, M6 plan D1, D3): building it, and checking its shape without
## trusting it. Pure: no files, no autoloads. The sections inside belong to their managers, which check
## their own entries (GameState.load_save_data skips bad ones).
##
##   {
##     "save_version": 1, "game_version": "0.1.0", "saved_at": "2026-11-02T21:14:00Z",
##     "playtime_seconds": 5321, "checkpoint": {"location_id": "loc_…", "spawn_id": "…"},
##     "game_state": { … }   (one section per manager)
##   }

const KEY_SAVE_VERSION := "save_version"
const KEY_GAME_VERSION := "game_version"
const KEY_SAVED_AT := "saved_at"
const KEY_PLAYTIME := "playtime_seconds"
const KEY_CHECKPOINT := "checkpoint"
const KEY_LOCATION := "location_id"
const KEY_SPAWN := "spawn_id"

## Far beyond any real play time (about 31,000 years), low enough to stay exact as a JSON float.
const MAX_PLAYTIME_SECONDS := 1 << 50
## The highest save_version read as a number at all; anything above is damage, not a newer game.
const MAX_SAVE_VERSION := 1 << 30
## Location and spawn ids are snake_case (CLAUDE.md "Content ids"): a-z, 0-9 and _, at most this long.
## Nothing else gets near a NodePath or a registry lookup: "../SpawnPoints/start" would otherwise reach a
## real spawn point from outside SpawnPoints.
const MAX_ID_LENGTH := 64


## The envelope for one save. `sections` maps each manager's section key to its data, in manager order.
static func build(save_version: int, game_version: String, saved_at_unix: int, playtime_seconds: int,
		location_id: StringName, spawn_id: StringName, sections: Dictionary) -> Dictionary:
	var envelope := {
		KEY_SAVE_VERSION: save_version,
		KEY_GAME_VERSION: game_version,
		KEY_SAVED_AT: format_time(saved_at_unix),
		KEY_PLAYTIME: playtime_seconds,
		KEY_CHECKPOINT: {KEY_LOCATION: String(location_id), KEY_SPAWN: String(spawn_id)},
	}
	for key: String in sections:
		envelope[key] = sections[key]
	return envelope


## UTC, ISO 8601, to the second: "2026-11-02T21:14:00Z".
static func format_time(unix: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix) + "Z"


## The Unix time of a format_time() string, or -1 for anything else (another format, an impossible date).
static func parse_time(text: String) -> int:
	if not text.ends_with("Z"):
		return -1
	var unix := Time.get_unix_time_from_datetime_string(text.trim_suffix("Z"))
	# Formatting it back must give the same text, which rejects other layouts and dates like month 13.
	if format_time(unix) != text:
		return -1
	return unix


## The file's save_version, or 0 when it is missing or not a whole number from 1 up (a string, a fraction,
## zero, a negative, true). The caller treats 0 as damage and a number above its own version as too new.
static func read_version(data: Dictionary) -> int:
	var value: Variant = data.get(KEY_SAVE_VERSION)
	if not is_whole_number(value, 1, MAX_SAVE_VERSION):
		return 0
	return int(value)


## Checks a (migrated) envelope's shape: "" when it is fine, or the first problem in words. Every field
## must have its type, the checkpoint must name a location and a spawn, and each section in `sections`
## must be an object. Unknown extra keys are ignored.
static func check(data: Dictionary, save_version: int, sections: Array[String]) -> String:
	if read_version(data) != save_version:
		return "save_version is not %d" % save_version
	if not data.get(KEY_GAME_VERSION) is String:
		return "game_version is not a string"
	var saved_at: Variant = data.get(KEY_SAVED_AT)
	if not saved_at is String or parse_time(saved_at) < 0:
		return "saved_at is not a UTC time like 2026-11-02T21:14:00Z"
	if not is_whole_number(data.get(KEY_PLAYTIME), 0, MAX_PLAYTIME_SECONDS):
		return "playtime_seconds is not a whole number of seconds"
	var checkpoint: Variant = data.get(KEY_CHECKPOINT)
	if not checkpoint is Dictionary:
		return "checkpoint is not an object"
	for key: String in [KEY_LOCATION, KEY_SPAWN]:
		var id: Variant = (checkpoint as Dictionary).get(key)
		if not id is String or not is_id(id):
			return "checkpoint.%s is not an id (a-z, 0-9 and _)" % key
	for key: String in sections:
		if not data.has(key):
			return "the %s section is missing" % key
		if not data[key] is Dictionary:
			return "the %s section is not an object" % key
	return ""


## The checkpoint of an envelope that passed check().
static func location_id(data: Dictionary) -> StringName:
	return StringName((data[KEY_CHECKPOINT] as Dictionary)[KEY_LOCATION])


static func spawn_id(data: Dictionary) -> StringName:
	return StringName((data[KEY_CHECKPOINT] as Dictionary)[KEY_SPAWN])


## True for 1 to MAX_ID_LENGTH characters, each a-z, 0-9 or _.
static func is_id(text: String) -> bool:
	if text.is_empty() or text.length() > MAX_ID_LENGTH:
		return false
	for index: int in text.length():
		var code := text.unicode_at(index)
		if not ((code >= 0x61 and code <= 0x7A) or (code >= 0x30 and code <= 0x39) or code == 0x5F):
			return false
	return true


## An int from `low` to `high`, or a float that is exactly one (JSON reads every number as a float, TDD
## §6.1). Booleans, strings, fractions, infinity and NaN are not. `low` and `high` stay well inside the
## range a float holds exactly, so the caller's int() is exact.
static func is_whole_number(value: Variant, low: int, high: int) -> bool:
	if value is float:
		var number: float = value
		if not is_finite(number) or number != floorf(number) or number < float(low) or number > float(high):
			return false
		return true
	if value is int:
		return int(value) >= low and int(value) <= high
	return false
