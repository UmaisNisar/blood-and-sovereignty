class_name NpcRoutine
extends Node
## A light routine for its parent Npc (M14 addendum 4, H4: "people have routines rather than standing still"; a
## light, coherent system, not a simulation). A loop of authored stops: it walks to each in turn, turns the stop's
## way, gestures where told (Npc.play_action: the frames' `gesture_<facing>`, or the hop), waits, and goes on.
## Deterministic: no randomness anywhere (the project's rule), so every visit plays the same.
##
## It holds still (stops where it is) while anything holds it:
## - **talk:** its hook's conversation is open (the Npc turns to Adrian), and `resume_seconds` after;
## - **near:** Adrian stands within `notice_radius`: it stops and turns to him, as a person does when approached;
## - **reaction** (or any other reason): NpcWitness holds it while it reacts (`hold()` / `release()`).
## While its parent is hidden (absent, or walking off through a PresenceCondition) it does nothing.
##
## Stops are in the parent's parent's space (Sorted, at the location's origin: location coordinates). The first is
## normally where the builder placed the Npc. `waits`, `facings` and `gestures` are read by stop index; a missing
## wait is `default_wait`, a missing or zero facing keeps the walking direction.

const TALK := &"talk"
const NEAR := &"near"
const REACTION := &"reaction"
const PLAYER_GROUP := &"player"

@export var stops: PackedVector2Array = PackedVector2Array()
## Seconds at each stop.
@export var waits: PackedFloat32Array = PackedFloat32Array()
## The way it faces at each stop (zero: as it arrived).
@export var facings: PackedVector2Array = PackedVector2Array()
## The stops (indexes) where it plays its gesture on arriving.
@export var gestures: PackedInt32Array = PackedInt32Array()
@export var default_wait: float = 4.0
## Adrian within this many pixels: it stops and turns to him.
@export var notice_radius: float = 40.0
## Seconds after a conversation or a hold ends before it moves on.
@export var resume_seconds: float = 1.5

var _index: int = 0
var _wait_left: float = 0.0
var _walking: bool = false
var _holds: Dictionary[StringName, bool] = {}
var _resume_left: float = 0.0


func _ready() -> void:
	var npc := _npc()
	if npc == null:
		push_warning("NpcRoutine '%s' is not on an Npc." % get_path())
		set_process(false)
		return
	_wait_left = _wait_at(0)
	if not npc.is_node_ready():
		await npc.ready
	var hook := npc.get_hook()
	if hook != null:
		hook.talk_started.connect(hold.bind(TALK))
		hook.talk_ended.connect(release.bind(TALK))


## Holds the routine for `reason` until release(reason).
func hold(reason: StringName) -> void:
	_holds[reason] = true
	var npc := _npc()
	if npc != null and _walking:
		npc.stop_route()


func release(reason: StringName) -> void:
	if _holds.erase(reason) and _holds.is_empty():
		_resume_left = resume_seconds


func is_held() -> bool:
	return not _holds.is_empty()


## The stop it is at or walking to.
func current_stop() -> int:
	return _index


func _process(delta: float) -> void:
	var npc := _npc()
	if npc == null or not npc.is_staying() or stops.is_empty():
		return
	_notice(npc)
	if is_held():
		return
	if _resume_left > 0.0:
		_resume_left -= delta
		if _resume_left > 0.0:
			return
		if _walking:
			npc.walk_route(PackedVector2Array([stops[_index]]))
	if _walking:
		if not npc.is_on_route():
			_arrive(npc)
		return
	_wait_left -= delta
	if _wait_left <= 0.0 and not npc.is_acting():
		_index = (_index + 1) % stops.size()
		_walking = true
		npc.walk_route(PackedVector2Array([stops[_index]]))


func _arrive(npc: Npc) -> void:
	_walking = false
	if _index < facings.size():
		npc.face(facings[_index])
	if _index in gestures:
		npc.play_action(Npc.GESTURE)
	_wait_left = _wait_at(_index)


## Adrian close by: hold and turn to him; gone again: release.
func _notice(npc: Npc) -> void:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node2D
	var near: bool = player != null and player.global_position.distance_to(npc.global_position) <= notice_radius
	if near:
		if not _holds.has(NEAR):
			hold(NEAR)
			npc.face_towards(player.global_position)
	elif _holds.has(NEAR):
		release(NEAR)


func _wait_at(index: int) -> float:
	return waits[index] if index < waits.size() else default_wait


func _npc() -> Npc:
	return get_parent() as Npc
