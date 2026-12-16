class_name AudioWorldCues
extends RefCounted
## The AudioDirector's one-shot cues for the night and the world (M12 plan G1). The director connects the
## signals to these methods; this class only decides and plays.
##
## - **Leaving the HQ at dusk:** the phase going dusk → night outside a load → `sfx_night_begin` (a load that
##   restores a night save also changes dusk to night, and is quiet).
## - **First light** → `sfx_first_light` (the HUD shows its notice too).
## - **The forced retreat begins:** the night clock reaching 0 at night away from the HQ (NightCycle then sends
##   Adrian home) → `sfx_forced_retreat`, once a night. At the HQ dawn simply arrives.
## - **A pick-up:** GameState `changed` with an item that wasn't held before, outside a load → `sfx_pickup`.
## - **A facility built:** Headquarters `changed` with a facility that wasn't built before, outside a load →
##   `sfx_build`.
## - A save point used → `sfx_save`, only when its autosave succeeded (a failed one is told by the save menu).
## - Enhanced Senses on; off only when `senses_off_check` says the turn-off was the player's (his toggle, or
##   Blood running out), not one EnhancedSenses made itself for a menu, a conversation, death or a transition.

const NightCycleScript := preload("res://systems/operations/night_cycle.gd")

## Plays a sound: `func(id: StringName, position: Variant) -> void`.
var play: Callable = Callable()
## `func() -> bool`, true while a save is loading.
var loading_check: Callable = Callable()
## Sources (see AudioDirector): `get_phase()`, `get_location()`; `to_save_data()`; `built_facilities()`.
var night_cycle: Object = null
var game_state: Object = null
var headquarters: Object = null
## `func() -> bool`: whether a Senses turn-off happening now is the player's. Unset: every one is.
var senses_off_check: Callable = Callable()

var _phase: StringName = &""
var _retreat_played: bool = false
var _items: Dictionary[StringName, bool] = {}
var _facilities: Dictionary[StringName, bool] = {}


## Takes the current phase, items and facilities as the starting point (nothing plays).
func start() -> void:
	_phase = StringName(night_cycle.call(&"get_phase")) if _has(night_cycle, &"get_phase") else &""
	_items = _snapshot_items()
	_facilities = _snapshot_facilities()


func on_phase_changed(phase: StringName) -> void:
	if phase == NightPhase.NIGHT and _phase == NightPhase.DUSK and not _is_loading():
		_play(AudioIds.NIGHT_BEGIN)
	if phase != NightPhase.NIGHT:
		_retreat_played = false
	_phase = phase


func on_first_light() -> void:
	_play(AudioIds.FIRST_LIGHT)


func on_clock_changed(seconds_left: int, _total: int, _running: bool) -> void:
	if seconds_left > 0 or _retreat_played or _phase != NightPhase.NIGHT or _is_loading():
		return
	var where: StringName = StringName(night_cycle.call(&"get_location")) if _has(night_cycle, &"get_location") \
			else &""
	if where != NightCycleScript.HQ_LOCATION:
		_retreat_played = true
		_play(AudioIds.FORCED_RETREAT)


func on_items_changed() -> void:
	var now := _snapshot_items()
	if _has_new(now, _items) and not _is_loading():
		_play(AudioIds.PICKUP)
	_items = now


func on_facilities_changed() -> void:
	var now := _snapshot_facilities()
	if _has_new(now, _facilities) and not _is_loading():
		_play(AudioIds.BUILD)
	_facilities = now


func on_save_point_used(_location_id: StringName, _spawn_id: StringName, autosave_error: Error) -> void:
	if autosave_error == OK:
		_play(AudioIds.SAVE)


func on_senses_changed(active: bool) -> void:
	if active:
		_play(AudioIds.SENSES_ON)
	elif not senses_off_check.is_valid() or bool(senses_off_check.call()):
		_play(AudioIds.SENSES_OFF)


func _snapshot_items() -> Dictionary[StringName, bool]:
	var held: Dictionary[StringName, bool] = {}
	if _has(game_state, &"to_save_data"):
		var data: Variant = game_state.call(&"to_save_data")
		if data is Dictionary and (data as Dictionary).get("items") is Array:
			for id: Variant in (data as Dictionary)["items"]:
				held[StringName(str(id))] = true
	return held


func _snapshot_facilities() -> Dictionary[StringName, bool]:
	var built: Dictionary[StringName, bool] = {}
	if _has(headquarters, &"built_facilities"):
		var ids: Variant = headquarters.call(&"built_facilities")
		if ids is Array:
			for id: Variant in ids:
				built[StringName(str(id))] = true
	return built


static func _has_new(now: Dictionary[StringName, bool], before: Dictionary[StringName, bool]) -> bool:
	for id: StringName in now:
		if not before.has(id):
			return true
	return false


func _is_loading() -> bool:
	return bool(loading_check.call()) if loading_check.is_valid() else false


func _play(id: StringName) -> void:
	if play.is_valid():
		play.call(id, null)


static func _has(source: Object, method: StringName) -> bool:
	return is_instance_valid(source) and source.has_method(method)
