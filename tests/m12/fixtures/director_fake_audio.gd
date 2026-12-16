extends "res://systems/audio/audio_manager.gd"
## A stand-in `Audio` for the AudioDirector's tests (M12): records every request in order, plays nothing and
## never touches settings. Never added to the tree, so the real manager's _ready and _process don't run.

## Each request: ["music", id, fast], ["stop", fast], ["ambience", ids], ["sfx", id, position], ["duck", on].
var calls: Array[Array] = []


func play_music(id: StringName, fast: bool = false) -> void:
	calls.append(["music", id, fast])


func stop_music(fast: bool = false) -> void:
	calls.append(["stop", fast])


func set_ambience(ids: Array[StringName]) -> void:
	calls.append(["ambience", ids])


func play_sfx(id: StringName, position: Variant = null) -> void:
	calls.append(["sfx", id, position])


func set_ducked(ducked: bool) -> void:
	calls.append(["duck", ducked])


func load_settings() -> Error:
	calls.append(["load_settings"])
	return OK


func save_settings() -> Error:
	calls.append(["save_settings"])
	return OK


## The sound ids requested, in order.
func sfx_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for call: Array in calls:
		if call[0] == "sfx":
			ids.append(call[1])
	return ids


## The requests of one kind ("music", "sfx", ...), in order.
func of_kind(kind: String) -> Array[Array]:
	var found: Array[Array] = []
	for call: Array in calls:
		if call[0] == kind:
			found.append(call)
	return found


func clear() -> void:
	calls.clear()
