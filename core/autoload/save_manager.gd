extends Node
## Saving and loading (TDD §6, M6 plan). JSON files in `save_dir`, written atomically with a backup of
## the previous save; versioned and migrated step by step on load. Saves only at checkpoints: a location
## and a spawn point. Holds a fixed, ordered list of managers (TDD §6.3): GameState, Quests, then
## (M9) Headquarters, (M10) Roster, NightCycle and (M11) Factions. (M8's Vitals was removed in M14, version 7.)
## No class_name: an autoload's script must not declare its autoload name.
##
## Files: `autosave.json` (slot 0) and `slot_1.json` … `slot_3.json`, each with a `.bak` (the previous
## save) and, after an interrupted save, a leftover `.tmp` that is ignored and replaced (SaveFile).
##
## Nothing in a file is trusted (D3). A file is read, size-checked, parsed, version-checked, migrated and
## checked (envelope types, every section, each manager's own check of its section (SaveSections), a
## checkpoint that exists) before anything is touched, and the summary and the load use the same reading,
## so a menu never offers a slot the load would refuse.
##
## Error codes, returned and sent with save_finished / load_finished:
##   OK                     done (for load_slot: the load has started; load_finished follows).
##   ERR_INVALID_PARAMETER  not a slot; or save_checkpoint() got an unknown location or spawn.
##   ERR_BUSY               a save, a load or a scene transition is running. Nothing is sent: the call
##                          never started, and a signal would read as the running operation's end.
##   ERR_FILE_NOT_FOUND     the slot is empty (no file and no backup).
##   ERR_FILE_CORRUPT       damaged: too big, empty, not UTF-8, not a JSON object, a bad save_version, or
##                          an envelope field or section of the wrong type or missing.
##   ERR_INVALID_DATA       a well-formed save that can't be used here: a migration is missing or failed,
##                          a manager's validate_save_data() refused its section (M7: an unknown quest,
##                          objective, approach or outcome, a bad status, or an entry of the wrong type;
##                          (M8's check of `vitals` ended in M14: version 7 drops the section unread);
##                          M9: in `headquarters`, money, the Blood reserve or notoriety that is not a whole
##                          number in range or missing, facilities that are not a list or hold an unknown or
##                          repeated facility, or an unknown key; NightCycle's own refusals of `night_cycle`;
##                          M10: RosterSection's refusals of `roster`, and a plan assignee not in the recruit
##                          registry; M11: FactionsSection's refusals of `factions`),
##                          or its checkpoint's location or spawn doesn't exist.
##   ERR_UNAVAILABLE        made by a newer version of the game (save_version above SAVE_VERSION).
##   ERR_FILE_CANT_WRITE    the save couldn't be written; the previous save in the slot is still there.
##   ERR_CANT_RESOLVE       the load was valid but SceneRouter refused or abandoned the trip to the
##                          checkpoint (not set up, or a new Main replaced it mid-transition). Abandoned
##                          after the fade-out, the state is already applied: only a new Main does that.
##   ERR_UNCONFIGURED       a manager in MANAGERS is not in the tree (nothing written or changed).
## A DAMAGED slot loads with the main file's error (or the backup's, when only a backup exists).

## A save finished (or failed: `error` != OK). Slot AUTOSAVE_SLOT is the autosave.
signal save_finished(slot: int, error: Error)
## A load finished: the state is applied and the player stands at the checkpoint (or `error` != OK and
## nothing changed).
signal load_finished(slot: int, error: Error)

## The format written today. Bump it, and add a migration, whenever the format changes (TDD §6.4).
## 1: M6 (game_state). 2: M7 adds `quests` (SaveMigrations._migrate_1_to_2). 3: M8 adds `vitals`, Adrian's
## Blood (SaveMigrations._migrate_2_to_3). 4: M9 adds `headquarters` (money, the Blood reserve, notoriety,
## facilities) and `night_cycle` (phase, clock, plan, records) (SaveMigrations._migrate_3_to_4). 5: M10 adds
## `roster` (each known recruit's state, loyalty, consent, turning) and `night_cycle.plan.assignee`
## (SaveMigrations._migrate_4_to_5). 6: M11 adds `factions` (the political world and the night's queue of
## political consequences) (SaveMigrations._migrate_5_to_6). 7: M14 removes `vitals` with Adrian's numerical Blood
## (plan §4C, G3; SaveMigrations._migrate_6_to_7). The HQ's Blood reserve in `headquarters` is unchanged.
const SAVE_VERSION := 7
const AUTOSAVE_SLOT := 0
const MANUAL_SLOTS: Array[int] = [1, 2, 3]
## A save file larger than this is refused unread (a save is a few KB).
const MAX_FILE_BYTES := 1 << 20

## The managers a save holds, in load order (TDD §6.3, §7): save section → autoload. Each one has
## `to_save_data() -> Dictionary` and `load_save_data(data: Dictionary)`, which resets it first, and may
## have `validate_save_data(data: Dictionary) -> String` (SaveSections), asked before anything is applied.
## To add a manager: add it here, bump SAVE_VERSION, and add a migration that gives older saves its section.
const SECTION_GAME_STATE := "game_state"
const SECTION_QUESTS := "quests"
const SECTION_HEADQUARTERS := "headquarters"
const SECTION_ROSTER := "roster"
const SECTION_NIGHT_CYCLE := "night_cycle"
const SECTION_FACTIONS := "factions"
const MANAGERS: Dictionary[String, NodePath] = {
	SECTION_GAME_STATE: ^"/root/GameState",
	SECTION_QUESTS: ^"/root/Quests",
	SECTION_HEADQUARTERS: ^"/root/Headquarters",
	SECTION_ROSTER: ^"/root/Roster",
	SECTION_NIGHT_CYCLE: ^"/root/NightCycle",
	SECTION_FACTIONS: ^"/root/Factions",
}

## Where saves live. Tests point it at their own folder under user://.
var save_dir: String = "user://saves"
## The migration chain and the version it reaches (SAVE_VERSION). Tests inject their own chain and target.
var migrations: SaveMigrations = SaveMigrations.new(SAVE_VERSION, SaveMigrations.game_chain())
## Writes the files. Tests set its `crash_before` to simulate a crash mid-save.
var save_file: SaveFile = SaveFile.new()

## The checkpoint of the last successful save (any slot) or load: {location_id, spawn_id}, or {} (M8 plan D10).
## Not saved: a load sets it again.
var _last_checkpoint: Dictionary = {}
## Seconds of play, counted while the tree isn't paused.
var _playtime: float = 0.0
var _last_ticks_usec: int = 0
var _saving: bool = false
## The slot being loaded, or -1.
var _load_slot: int = -1
var _load_data: Dictionary = {}
## Set when SceneRouter accepted the trip, and when it applied the state while the screen was black.
var _load_accepted: bool = false
var _load_applied: bool = false
## The location instance this load's trip arrived at (location_changed after the state was applied). The
## load succeeds only if the transition that finishes is still standing in it: a newer trip (after a new
## setup() abandoned this one) arrives in another instance.
var _load_location: Location = null
var _load_arrived: bool = false


func _ready() -> void:
	# Play time needs to see the pause as well as the game, and an abandoned load must end while paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_ticks_usec = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	# Real time, not the scaled delta (D10).
	var now := Time.get_ticks_usec()
	if not get_tree().paused:
		_playtime += float(now - _last_ticks_usec) / 1000000.0
	_last_ticks_usec = now
	# SceneRouter stops without transition_finished when a new setup() abandons the trip; don't stay busy.
	if _load_slot >= 0 and _load_accepted and not SceneRouter.is_transitioning():
		_finish_load(ERR_CANT_RESOLVE, "the transition was abandoned")


## Saves the current game in `slot` with this checkpoint. Returns OK, or an error with the previous save
## in that slot left intact. ERR_BUSY during a transition or a load.
func save_checkpoint(slot: int, location_id: StringName, spawn_id: StringName) -> Error:
	if is_busy() or SceneRouter.is_transitioning():
		_log("save slot %d: busy" % slot)
		return ERR_BUSY
	if not _is_slot(slot):
		return _end_save(slot, ERR_INVALID_PARAMETER, "not a save slot")
	var problem := _checkpoint_problem(location_id, spawn_id)
	if not problem.is_empty():
		return _end_save(slot, ERR_INVALID_PARAMETER, problem)
	var sections := {}
	for key: String in MANAGERS:
		if _manager(key) == null:
			return _end_save(slot, ERR_UNCONFIGURED, "no manager for the %s section" % key)
		var data: Variant = _manager(key).call(&"to_save_data")
		if not data is Dictionary:
			return _end_save(slot, ERR_INVALID_DATA, "%s.to_save_data() is not a dictionary" % key)
		sections[key] = data
	var game_version := str(ProjectSettings.get_setting("application/config/version", ""))
	var envelope := SaveEnvelope.build(SAVE_VERSION, game_version, int(Time.get_unix_time_from_system()),
			get_playtime_seconds(), location_id, spawn_id, sections)

	_saving = true
	var path := _slot_path(slot)
	# The current file becomes the backup only if it is a save worth keeping; a damaged one would push the
	# last good backup out.
	var current := _read_save(path).error
	var error := save_file.write_atomic(path, JSON.stringify(envelope, "\t") + "\n",
			current == OK or current == ERR_UNAVAILABLE, MAX_FILE_BYTES)
	_saving = false
	if error == OK:
		_remember_checkpoint(location_id, spawn_id)
	return _end_save(slot, error, "at %s/%s" % [location_id, spawn_id])


func autosave(location_id: StringName, spawn_id: StringName) -> Error:
	return save_checkpoint(AUTOSAVE_SLOT, location_id, spawn_id)


## Reads the slot's header without loading it.
func get_summary(slot: int) -> SaveSlotSummary:
	var summary := SaveSlotSummary.new()
	summary.slot = slot
	if not _is_slot(slot):
		push_error("SaveManager.get_summary(%d): not a save slot." % slot)
		return summary
	var found := _find_save(slot)
	summary.status = found.status
	var data := found.read.data
	if found.status == SaveSlotSummary.Status.TOO_NEW:
		summary.save_version = found.read.version
	elif found.status == SaveSlotSummary.Status.READY or found.status == SaveSlotSummary.Status.BACKUP:
		summary.save_version = found.read.version
		summary.location_id = SaveEnvelope.location_id(data)
		summary.saved_at_unix = SaveEnvelope.parse_time(data[SaveEnvelope.KEY_SAVED_AT])
		summary.playtime_seconds = int(data[SaveEnvelope.KEY_PLAYTIME])
		var night: Variant = (data[SECTION_GAME_STATE] as Dictionary).get(GameState.KEY_NIGHT, 0)
		summary.night = int(night) if SaveEnvelope.is_whole_number(night, 0, GameState.MAX_NIGHT) else 0
	return summary


## Validates and migrates the slot, then (only if all of it is valid) travels to its checkpoint and applies
## its state while the screen is black. Returns OK when the load has started (`load_finished` follows), or
## an error with nothing changed.
func load_slot(slot: int) -> Error:
	if is_busy() or SceneRouter.is_transitioning():
		_log("load slot %d: busy" % slot)
		return ERR_BUSY
	if not _is_slot(slot):
		return _refuse_load(slot, ERR_INVALID_PARAMETER, "not a save slot")
	for key: String in MANAGERS:
		if _manager(key) == null:
			return _refuse_load(slot, ERR_UNCONFIGURED, "no manager for the %s section" % key)
	var found := _find_save(slot)
	if found.read.error != OK:
		return _refuse_load(slot, found.read.error, found.read.reason)

	_load_slot = slot
	_load_data = found.read.data
	_load_accepted = false
	_load_applied = false
	_load_location = null
	_load_arrived = false
	SceneRouter.transition_started.connect(_on_router_transition_started)
	SceneRouter.location_changed.connect(_on_router_location_changed)
	SceneRouter.transition_finished.connect(_on_router_transition_finished)
	SceneRouter.go_to(SaveEnvelope.location_id(_load_data), SaveEnvelope.spawn_id(_load_data), _apply_load)
	if SceneRouter.transition_started.is_connected(_on_router_transition_started):
		SceneRouter.transition_started.disconnect(_on_router_transition_started)
	# Still this load and never accepted: go_to() refused. (A trip that ended within the call is finished.)
	if _load_slot == slot and not _load_accepted:
		# go_to() returns quietly when it refuses (not set up, or the scene failed to load after all).
		_finish_load(ERR_CANT_RESOLVE, "SceneRouter refused the trip")
		return ERR_CANT_RESOLVE
	_log("load slot %d: started (%s)" % [slot, "backup" if found.status == SaveSlotSummary.Status.BACKUP else "save"])
	return OK


## Whole seconds of play in this game, carried across saves and loads.
func get_playtime_seconds() -> int:
	return floori(_playtime)


## Where Adrian returns after dying (M8 plan D10): {"location_id": StringName, "spawn_id": StringName} from
## the last successful save (any slot, the autosave too) or load, or {} before either. A copy.
func get_last_checkpoint() -> Dictionary:
	return _last_checkpoint.duplicate()


## Forgets the last checkpoint, so get_last_checkpoint() is {} again (tests, and New Game, M13).
func clear_last_checkpoint() -> void:
	_last_checkpoint = {}


## Play time back to zero (New Game, M13 plan H1): a new game counts its own time, not the session's before it.
func reset_playtime() -> void:
	_playtime = 0.0
	_last_ticks_usec = Time.get_ticks_usec()


## True while a save or load is in progress.
func is_busy() -> bool:
	return _saving or _load_slot >= 0


## What a slot holds: the status, and the reading of the file that would be loaded (READY: the file;
## BACKUP: the .bak; TOO_NEW: whichever is too new; DAMAGED: the file, or the .bak when only it exists).
## `read.error` is OK only for READY and BACKUP.
class Found extends RefCounted:
	var status: SaveSlotSummary.Status = SaveSlotSummary.Status.EMPTY
	var read: SaveFile.ReadResult = null


func _find_save(slot: int) -> Found:
	var found := Found.new()
	var path := _slot_path(slot)
	var main := _read_save(path)
	found.read = main
	if main.error == OK:
		found.status = SaveSlotSummary.Status.READY
		return found
	if main.error == ERR_UNAVAILABLE:
		found.status = SaveSlotSummary.Status.TOO_NEW
		return found
	var backup := _read_save(path + SaveFile.BACKUP_SUFFIX)
	if backup.error == OK:
		found.status = SaveSlotSummary.Status.BACKUP
		found.read = backup
	elif backup.error == ERR_UNAVAILABLE:
		found.status = SaveSlotSummary.Status.TOO_NEW
		found.read = backup
	elif main.error == ERR_FILE_NOT_FOUND and backup.error == ERR_FILE_NOT_FOUND:
		found.status = SaveSlotSummary.Status.EMPTY
	else:
		found.status = SaveSlotSummary.Status.DAMAGED
		if main.error == ERR_FILE_NOT_FOUND:
			found.read = backup
	return found


## One file, all the way: read, version, migrate, envelope, the managers' checks, checkpoint. On success
## `data` is the migrated save, ready to apply. `version` is the file's save_version before migration (also for ERR_UNAVAILABLE).
func _read_save(path: String) -> SaveFile.ReadResult:
	var read := SaveFile.read_dictionary(path, MAX_FILE_BYTES)
	if read.error != OK:
		return read
	var version := SaveEnvelope.read_version(read.data)
	read.version = version
	if version < 1:
		return read.fail(ERR_FILE_CORRUPT, "save_version is not a whole number from 1 up")
	if version > migrations.target_version:
		return read.fail(ERR_UNAVAILABLE, "save_version %d is newer than %d" % [version, migrations.target_version])
	var data := migrations.migrate(read.data, version)
	if data.is_empty():
		return read.fail(ERR_INVALID_DATA, migrations.failure)
	var sections: Array[String] = []
	sections.assign(MANAGERS.keys())
	var problem := SaveEnvelope.check(data, migrations.target_version, sections)
	if not problem.is_empty():
		return read.fail(ERR_FILE_CORRUPT, problem)
	problem = SaveSections.problem(_managers(), data)
	if not problem.is_empty():
		return read.fail(ERR_INVALID_DATA, problem)
	problem = _checkpoint_problem(SaveEnvelope.location_id(data), SaveEnvelope.spawn_id(data))
	if not problem.is_empty():
		return read.fail(ERR_INVALID_DATA, problem)
	read.data = data
	return read


## "" when SceneRouter could take the player to this checkpoint (SaveCheckpoint), using the router's
## registry (tests inject their own) or the game's.
func _checkpoint_problem(location_id: StringName, spawn_id: StringName) -> String:
	var registry := SceneRouter.registry
	if registry == null and ResourceLoader.exists(SceneRouter.REGISTRY_PATH):
		registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	return SaveCheckpoint.problem(registry, location_id, spawn_id)


## Runs inside SceneRouter.go_to while the screen is black, before the location enters the tree. Every
## manager reloads from its section (load_save_data resets first), then the play time.
func _apply_load() -> void:
	SaveSections.apply(_managers(), _load_data)
	_playtime = float(_load_data[SaveEnvelope.KEY_PLAYTIME])
	_load_applied = true


func _finish_load(error: Error, why: String) -> void:
	var slot := _load_slot
	if error == OK:
		_remember_checkpoint(SaveEnvelope.location_id(_load_data), SaveEnvelope.spawn_id(_load_data))
	if SceneRouter.transition_finished.is_connected(_on_router_transition_finished):
		SceneRouter.transition_finished.disconnect(_on_router_transition_finished)
	if SceneRouter.location_changed.is_connected(_on_router_location_changed):
		SceneRouter.location_changed.disconnect(_on_router_location_changed)
	_load_slot = -1
	_load_data = {}
	_load_accepted = false
	_load_applied = false
	_load_location = null
	_load_arrived = false
	_log("load slot %d: %s (%s)" % [slot, error_string(error), why])
	load_finished.emit(slot, error)


## A load that never started: sends load_finished and returns the error.
func _refuse_load(slot: int, error: Error, why: String) -> Error:
	_log("load slot %d: %s (%s)" % [slot, error_string(error), why])
	load_finished.emit(slot, error)
	return error


func _end_save(slot: int, error: Error, why: String) -> Error:
	_log("save slot %d: %s (%s)" % [slot, error_string(error), why])
	save_finished.emit(slot, error)
	return error


func _remember_checkpoint(location_id: StringName, spawn_id: StringName) -> void:
	_last_checkpoint = {SaveEnvelope.KEY_LOCATION: location_id, SaveEnvelope.KEY_SPAWN: spawn_id}


func _manager(key: String) -> Node:
	return get_node_or_null(MANAGERS[key])


## Every section key → its manager (null when it isn't in the tree), in MANAGERS order.
func _managers() -> Dictionary[String, Node]:
	var managers: Dictionary[String, Node] = {}
	for key: String in MANAGERS:
		managers[key] = _manager(key)
	return managers


func _is_slot(slot: int) -> bool:
	return slot == AUTOSAVE_SLOT or MANUAL_SLOTS.has(slot)


func _slot_path(slot: int) -> String:
	return save_dir.path_join("autosave.json" if slot == AUTOSAVE_SLOT else "slot_%d.json" % slot)


func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[save] %s" % message)


func _on_router_transition_started() -> void:
	_load_accepted = true


## The first arrival after the state was applied is this load's (go_to emits it right after the swap).
func _on_router_location_changed(location_id: StringName) -> void:
	if _load_applied and not _load_arrived and location_id == SaveEnvelope.location_id(_load_data):
		_load_arrived = true
		_load_location = SceneRouter.current_location()


func _on_router_transition_finished() -> void:
	if is_instance_valid(_load_location) and SceneRouter.current_location() == _load_location:
		_finish_load(OK, "at the checkpoint")
	else:
		_finish_load(ERR_CANT_RESOLVE, "the transition that ended was not this load's")
