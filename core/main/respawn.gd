class_name Respawn
extends Node
## Keeps Adrian alive at checkpoints (M8 plan D9, D10): a helper Main makes in code as its child.
##
## - **Death:** on `EventBus.player_died` it waits `delay_seconds` of game time (not while paused), then
##   sends Adrian to SaveManager's last checkpoint, or to Main's start when there is none. The router's
##   `on_faded` revives him (full Health, control back) while the screen is black, and
##   `EventBus.player_respawned` follows once the fade-in has ended. Nothing is reloaded: story state,
##   quests and Blood are kept. It is never a game over.
## - **Never stuck:** while the router is busy it waits (at most MAX_BUSY_FRAMES); a refused checkpoint
##   falls back to the start; a trip abandoned before the screen went black is tried again. When no trip
##   works after MAX_ATTEMPTS, Adrian is revived where he lies and `player_respawned` is still sent.
## - **Resting, dawn and loading:** a used save point (`EventBus.save_point_used`), dawn
##   (`NightCycle.dawn_reported`, a checkpoint: M9 plan D12) and a finished load
##   (`SaveManager.load_finished` with OK) restore his Health to full. A load that finishes while he is dead
##   revives him instead, drops the pending trip (the load already put him at its checkpoint) and sends
##   `player_respawned`.
##
## The player is reached through M8 plan §4 only (`revive()`, `is_dead()`, `get_health()`), the router
## through `go_to(location_id, spawn_id, on_faded)` and `is_transitioning()`, and the night cycle through its
## `dawn_reported` signal only, so tests can use stand-ins.

enum Phase { IDLE, DELAY, WAIT_ROUTER, TRAVEL }

const DELAY_SECONDS := 1.0
## Trips tried (checkpoint, then start) before Adrian is revived in place.
const MAX_ATTEMPTS := 3
## Frames to wait for a busy router (about 10 s; a transition takes well under one) before giving up.
const MAX_BUSY_FRAMES := 600
const NIGHT_CYCLE_PATH := ^"/root/NightCycle"
const DAWN_REPORTED := &"dawn_reported"

## Seconds between dying and the trip back. Tests shorten it.
@export var delay_seconds: float = DELAY_SECONDS

## The player (Main's). Freed with its location only when Main goes too.
var player: Node = null
## Where Adrian returns when no save or load has set a checkpoint yet (Main's start).
var start_location: StringName = &""
var start_spawn: StringName = &""
## SceneRouter unless a test injects a stand-in before this node enters the tree.
var router: Node = null
## The NightCycle autoload unless a test injects a stand-in (any node with a `dawn_reported` signal) before
## this node enters the tree. With neither, dawn is simply not followed (unit tests without the autoload).
var night_cycle: Node = null
## `func() -> Dictionary` giving {location_id, spawn_id} or {}. SaveManager.get_last_checkpoint unless set.
var checkpoint_source: Callable = Callable()

var _phase: Phase = Phase.IDLE
## Bumped on every death and cancellation, so a stale delay timer does nothing.
var _death: int = 0
var _attempts: int = 0
var _busy_frames: int = 0
var _revived: bool = false


func _ready() -> void:
	if router == null:
		router = SceneRouter
	if not checkpoint_source.is_valid():
		checkpoint_source = SaveManager.get_last_checkpoint
	set_process(false)


func _enter_tree() -> void:
	EventBus.player_died.connect(_on_player_died)
	EventBus.save_point_used.connect(_on_save_point_used)
	SaveManager.load_finished.connect(_on_load_finished)
	if night_cycle == null:
		night_cycle = get_node_or_null(NIGHT_CYCLE_PATH)
	if is_instance_valid(night_cycle) and night_cycle.has_signal(DAWN_REPORTED):
		night_cycle.connect(DAWN_REPORTED, _on_dawn_reported)


func _exit_tree() -> void:
	EventBus.player_died.disconnect(_on_player_died)
	EventBus.save_point_used.disconnect(_on_save_point_used)
	SaveManager.load_finished.disconnect(_on_load_finished)
	if is_instance_valid(night_cycle) and night_cycle.is_connected(DAWN_REPORTED, _on_dawn_reported):
		night_cycle.disconnect(DAWN_REPORTED, _on_dawn_reported)


## True from a death until Adrian stands up again.
func is_pending() -> bool:
	return _phase != Phase.IDLE


func _process(_delta: float) -> void:
	if _phase == Phase.WAIT_ROUTER:
		if not _router_busy():
			_try_trip()
		else:
			_busy_frames += 1
			if _busy_frames > MAX_BUSY_FRAMES:
				_revive_in_place("the router stayed busy")
	elif _phase == Phase.TRAVEL and not _router_busy():
		if _revived:
			_finish()
		else:
			_try_trip()  # Abandoned before the screen went black: try again.


func _on_player_died() -> void:
	if _phase != Phase.IDLE or not _is_player_dead():
		return
	_death += 1
	_phase = Phase.DELAY
	_attempts = 0
	get_tree().create_timer(delay_seconds, false).timeout.connect(_on_delay_done.bind(_death))


func _on_delay_done(death: int) -> void:
	if death == _death and _phase == Phase.DELAY:
		_try_trip()


func _try_trip() -> void:
	set_process(false)
	if not _is_player_dead():
		_phase = Phase.IDLE  # Gone, or already alive again.
		return
	if _router_busy():
		_phase = Phase.WAIT_ROUTER
		_busy_frames = 0
		set_process(true)
		return
	_attempts += 1
	if _attempts > MAX_ATTEMPTS:
		_revive_in_place("no trip back worked")
		return
	_revived = false
	for target: Array in _targets():
		router.call(&"go_to", target[0], target[1], _on_faded)
		if _router_busy():
			_phase = Phase.TRAVEL
			set_process(true)
			return
	_revive_in_place("the router refused every checkpoint")


## The last checkpoint, then the start, each as [location_id, spawn_id]; no empty or repeated one.
func _targets() -> Array[Array]:
	var targets: Array[Array] = []
	var checkpoint: Variant = checkpoint_source.call()
	if checkpoint is Dictionary and not (checkpoint as Dictionary).is_empty():
		var location := StringName((checkpoint as Dictionary).get(SaveEnvelope.KEY_LOCATION, &""))
		var spawn := StringName((checkpoint as Dictionary).get(SaveEnvelope.KEY_SPAWN, &""))
		if not location.is_empty() and not spawn.is_empty():
			targets.append([location, spawn])
	var start: Array = [start_location, start_spawn]
	if not start_location.is_empty() and not start_spawn.is_empty() and not targets.has(start):
		targets.append(start)
	return targets


## Runs inside the router's trip while the screen is black.
func _on_faded() -> void:
	if _phase == Phase.TRAVEL:
		_revive()
		_revived = true


func _revive_in_place(why: String) -> void:
	push_warning("Respawn: %s; Adrian is revived where he is." % why)
	_revive()
	_finish()


func _finish() -> void:
	_phase = Phase.IDLE
	_death += 1
	set_process(false)
	EventBus.player_respawned.emit()


func _on_save_point_used(_location_id: StringName, _spawn_id: StringName, _autosave_error: Error) -> void:
	_restore_health()


## Dawn is a checkpoint (M9 plan D12): full Health, exactly as at a save point. The report isn't read.
func _on_dawn_reported(_report: RefCounted) -> void:
	_restore_health()


func _on_load_finished(_slot: int, error: Error) -> void:
	if error != OK:
		return
	if _is_player_dead():
		_revive()
		_finish()
	else:
		_restore_health()


## Full Health, idle and control back (Player.revive()); without that method, at least full Health.
func _revive() -> void:
	if not is_instance_valid(player):
		return
	if player.has_method(&"revive"):
		player.call(&"revive")
	else:
		var health := _health()
		if health != null:
			health.restore_full()


## A living player back to full Health. A dead one is left to revive().
func _restore_health() -> void:
	var health := _health()
	if health != null and not _is_player_dead():
		health.restore_full()


func _health() -> Health:
	if not is_instance_valid(player) or not player.has_method(&"get_health"):
		return null
	return player.call(&"get_health") as Health


func _is_player_dead() -> bool:
	if not is_instance_valid(player):
		return false
	if player.has_method(&"is_dead"):
		return bool(player.call(&"is_dead"))
	var health := _health()
	return health != null and health.is_dead()


func _router_busy() -> bool:
	return is_instance_valid(router) and bool(router.call(&"is_transitioning"))
