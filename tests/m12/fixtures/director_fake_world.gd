extends Node
## One stand-in for the AudioDirector's sources (M12): used as the router, the night cycle, GameState or
## Headquarters (a separate instance for each). It has every signal and getter the director reads.

signal location_changed(location_id: StringName)
signal transition_started
signal phase_changed(phase: StringName)
signal first_light
signal clock_changed(seconds_left: int, total: int, running: bool)
signal dawn_reported(report: DawnReport)
signal changed

var phase: StringName = NightPhase.NIGHT
var location: StringName = &""
var items: Array[String] = []
var facilities: Array[StringName] = []


func get_phase() -> StringName:
	return phase


func get_location() -> StringName:
	return location


func to_save_data() -> Dictionary:
	return {"items": items.duplicate()}


func built_facilities() -> Array[StringName]:
	return facilities.duplicate()
