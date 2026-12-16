extends Node
## A stand-in for the SaveManager autoload in the menu tests and the capture scene (no files). It has the
## methods the menus call: `get_summary`, `load_slot`, `save_checkpoint`, `is_busy`. Every call is
## recorded; results are set by the test.

## slot → what get_summary returns. Missing slots are EMPTY.
var summaries: Dictionary[int, SaveSlotSummary] = {}
## "load 2", "save 1 loc_x spawn_y" in call order.
var calls: PackedStringArray = []
var load_result: Error = OK
var save_result: Error = OK
var busy: bool = false
## Whether the tree was paused when load_slot was called, per call.
var paused_at_load: Array[bool] = []
## A successful save makes its slot READY at this time and play time.
var save_time_unix: int = 1_793_000_000
var save_playtime: int = 754


func get_summary(slot: int) -> SaveSlotSummary:
	if summaries.has(slot):
		return summaries[slot]
	return make(slot, SaveSlotSummary.Status.EMPTY)


func load_slot(slot: int) -> Error:
	calls.append("load %d" % slot)
	paused_at_load.append((Engine.get_main_loop() as SceneTree).paused)
	return load_result


func save_checkpoint(slot: int, location_id: StringName, spawn_id: StringName) -> Error:
	calls.append("save %d %s %s" % [slot, location_id, spawn_id])
	if save_result == OK:
		summaries[slot] = make(slot, SaveSlotSummary.Status.READY, location_id, save_time_unix, save_playtime)
	return save_result


func is_busy() -> bool:
	return busy


static func make(slot: int, status: SaveSlotSummary.Status, location_id: StringName = &"",
		saved_at_unix: int = 0, playtime_seconds: int = 0) -> SaveSlotSummary:
	var summary := SaveSlotSummary.new()
	summary.slot = slot
	summary.status = status
	summary.location_id = location_id
	summary.saved_at_unix = saved_at_unix
	summary.playtime_seconds = playtime_seconds
	summary.save_version = 1
	return summary
