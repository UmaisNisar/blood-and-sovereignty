extends Node
## The night cycle (GDD §8.2, TDD §8.3; M9 plan D2–D8, D11, D12): the autoload `NightCycle`. Dusk at the HQ
## (plan the night), night in Gravenholm (the night clock runs toward dawn), dawn back at the HQ (resolve,
## report, autosave). It owns the phase, the night clock, tonight's plan (since M10 with its assignee) and each
## operation's last result, and runs dawn. Saved as the `night_cycle` section (version 4; the plan's
## `assignee` since version 5).
##
## The sunlight rule (Q-09, established 2026-11-02: lethal over minutes, not seconds; vampires sleep through
## the day) is why dawn ends every night: at first light a warning, and at dawn, if Adrian is still out, a
## forced retreat to the HQ with partial results. Never damage, death or a game over (GDD §8.2, Q-21).
## No calendar (Q-18): only the night number advances.
## No class_name: an autoload's script must not declare its autoload name.
##
## CONTRACT (lead, M9 plan §4). Owned by agent C2, who implements every body below. The rules live in pure
## classes: NightClock (the clock), DawnResolution and OperationResolver (dawn's results); since M11 dawn's work
## runs in DawnProcessor, with the managers passed in (M11 plan F4, F5).
##
## The clock is **held** (plan D3) while the tree is paused, a dialogue or a menu is open (followed from
## EventBus, by character and menu id), the router is transitioning, or Adrian is dead (player_died until
## player_respawned). When it runs out outside the HQ, the forced retreat waits for a free router and a
## living Adrian, travels to HQ_LOCATION/HQ_SPAWN, and runs dawn once that transition has finished (the
## autosave refuses during one). A trip that is refused or abandoned is tried again; after
## MAX_RETREAT_ATTEMPTS dawn runs where he stands, so the night always ends. At the HQ, dawn starts in place.

## The phase changed (NightPhase).
signal phase_changed(phase: StringName)
## The night clock's whole seconds left changed, or the clock started or stopped. `total` is NIGHT_SECONDS.
signal clock_changed(seconds_left: int, total: int, running: bool)
## The clock passed FIRST_LIGHT_SECONDS left. Sent once per night.
signal first_light
## Tonight's plan changed (an operation or an assignment planned or cleared).
signal plan_changed
## Dawn finished: the results are applied, the next dusk has begun and the autosave was attempted. The dawn
## report screen shows `report`.
signal dawn_reported(report: DawnReport)

enum Retreat { NONE, WAITING, TRAVELLING }

## The HQ: dawn and the forced retreat arrive here, and leaving it at dusk begins the night (plan D4).
const HQ_LOCATION := &"loc_demo_hq"
## Where the dawn autosave and the forced retreat put Adrian: the HQ save point's spawn.
const HQ_SPAWN := &"rest"
## A night's length in seconds of unpaused play (plan D3), and the warning before dawn. M13 (plan H2, D2):
## 960 and 120, up from M9's 480 and 90, a `[PROPOSED]` tuning reviewed at M14 (a first run needs 10–15 minutes
## of free play). Old saves keep their seconds left: the section accepts
## 0 … 99,999 and `load_save_data` clamps to NIGHT_SECONDS, so a later, shorter night never breaks a save (M13 review).
const NIGHT_SECONDS := 960
const FIRST_LIGHT_SECONDS := 120
## "Your contacts", M9's demo stand-in (plan D8), rated this and steady: the assignee when none is planned,
## and the fallback when the planned recruit can't go (M10 plan E8).
const DEMO_ASSIGNEE_RATING := 2
## Trips to the HQ tried before dawn runs where Adrian stands.
const MAX_RETREAT_ATTEMPTS := 3

const KEY_PHASE := "phase"
const KEY_CLOCK := "clock"
const KEY_RUNNING := "running"
const KEY_SECONDS_LEFT := "seconds_left"
const KEY_PLAN := "plan"
const KEY_OPERATION := "operation"
const KEY_ASSIGNMENT := "assignment"
const KEY_ASSIGNEE := "assignee"
const KEY_RECORDS := "records"
const KEY_RESULT := "result"
const KEY_NIGHT := "night"

const HeadquartersScript := preload("res://systems/headquarters/headquarters.gd")
const RosterScript := preload("res://systems/roster/roster_manager.gd")
const FactionsScript := preload("res://systems/factions/faction_manager.gd")

## Injected by tests; loaded from OperationRegistry.PATH on first use otherwise. Content: reset() keeps it.
var operation_registry: OperationRegistry = null
## SceneRouter unless a test injects a stand-in (go_to, is_transitioning, location_changed) before this node
## enters the tree.
var router: Node = null
## The `Headquarters` autoload unless a test injects a stand-in.
var headquarters: HeadquartersScript = null
## The `Roster` autoload unless a test injects a stand-in (M10).
var roster: RosterScript = null
## The `Factions` autoload unless a test injects another (M11); dawn skips politics without one.
var factions: FactionsScript = null
## The dawn autosave: `func(location_id: StringName, spawn_id: StringName) -> Error`. Unset means
## SaveManager.autosave. Tests supply a double.
var autosave_call: Callable = Callable()

var _phase: StringName = NightPhase.NIGHT
var _clock := NightClock.new(NIGHT_SECONDS, FIRST_LIGHT_SECONDS)
var _plan_operation: StringName = &""
var _plan_assignment: StringName = &""
## Who takes the assignment: a recruit id, or &"" for "your contacts" (M10 plan E8).
var _plan_assignee: StringName = &""
## Operation id → {"result": StringName, "night": int}.
var _records: Dictionary[StringName, Dictionary] = {}
## The location the router last reported (not saved: a load reports its own).
var _location: StringName = &""
var _dialogues: Dictionary[StringName, bool] = {}
var _menus: Dictionary[StringName, bool] = {}
var _adrian_dead: bool = false
var _retreat: Retreat = Retreat.NONE
var _retreat_attempts: int = 0
var _retreat_arrived: bool = false
## Where the clock ran out: outside the HQ, so the report says dawn forced him back.
var _dawn_caught_outside: bool = false
## An inspect notice is open (EventBus.inspect_requested until inspect_closed).
var _inspecting: bool = false


func _ready() -> void:
	if router == null:
		router = SceneRouter
	router.connect(&"location_changed", _on_location_changed)
	EventBus.dialogue_started.connect(func(id: StringName) -> void: _dialogues[id] = true)
	EventBus.dialogue_ended.connect(func(id: StringName) -> void: _dialogues.erase(id))
	EventBus.menu_opened.connect(func(id: StringName) -> void: _menus[id] = true)
	EventBus.menu_closed.connect(func(id: StringName) -> void: _menus.erase(id))
	# Reading an inspect notice holds the clock like a dialogue (lead, M9 plan D3).
	EventBus.inspect_requested.connect(func(_lines: PackedStringArray) -> void: _inspecting = true)
	EventBus.inspect_closed.connect(func() -> void: _inspecting = false)
	# A planned assignee who can't go any more (turned, lost) is cleared at once, so the board and the
	# expectation agree (lead, M10); dawn still falls back to the contacts for one loaded from a save.
	var people := _roster()
	if people != null:
		people.changed.connect(_on_roster_changed)
	EventBus.player_died.connect(func() -> void: _adrian_dead = true)
	EventBus.player_respawned.connect(func() -> void: _adrian_dead = false)
	# Alive again without a respawn (the debug menu restoring Health; review I2) also ends the hold.
	EventBus.player_health_changed.connect(func(current: int, _maximum: int) -> void:
		if current > 0:
			_adrian_dead = false)


func _process(delta: float) -> void:
	if _retreat != Retreat.NONE:
		_service_retreat()
	elif _phase == NightPhase.NIGHT and _clock.is_running() and not _is_held():
		_handle_clock(_clock.tick(delta))


func get_phase() -> StringName:
	return _phase


func is_clock_running() -> bool:
	return _clock.is_running()


func get_seconds_left() -> int:
	return _clock.seconds_left()


## True from first light until dawn.
func is_first_light() -> bool:
	return _phase == NightPhase.NIGHT and _clock.is_first_light()


## The operations the board offers now (board order): requirements met, no failure condition met, and
## repeatable or never succeeded. A partial result or a failure with no failure condition met keeps a
## one-off operation on the board, so it can be tried again (fail forward, Q-21; M9 review W2).
func available_operations() -> Array[OperationData]:
	var available: Array[OperationData] = []
	var registry := _registry()
	if registry == null:
		return available
	var view := GameState.world_view()
	for operation: OperationData in registry.operations:
		if operation != null and (operation.repeatable or not _succeeded(operation.id)) \
				and not ConditionEvaluator.any_met(operation.failure_conditions, view) \
				and ConditionEvaluator.all_met(operation.requirements, view):
			available.append(operation)
	return available


## Plans `id` as tonight's playable operation (T1–T4) or assignment (T5), replacing that kind's earlier
## choice. Only at dusk. OK, or ERR_UNAVAILABLE (not dusk, or not on the board), ERR_DOES_NOT_EXIST.
func plan(id: StringName) -> Error:
	var registry := _registry()
	var operation: OperationData = registry.find(id) if registry != null else null
	if operation == null:
		return ERR_DOES_NOT_EXIST
	if _phase != NightPhase.DUSK or not available_operations().has(operation):
		return ERR_UNAVAILABLE
	if operation.is_playable():
		_set_plan(id, _plan_assignment, _plan_assignee)
	else:
		_set_plan(_plan_operation, id, _plan_assignee)
	return OK


## Clears tonight's playable operation (`playable` true) or assignment. Only at dusk.
func clear_plan(playable: bool) -> void:
	if _phase == NightPhase.DUSK:
		_set_plan(&"" if playable else _plan_operation, _plan_assignment if playable else &"",
				_plan_assignee)


func planned_operation() -> StringName:
	return _plan_operation


func planned_assignment() -> StringName:
	return _plan_assignment


## Plans who takes tonight's assignment: &"" for "your contacts", or a recruit the Roster lists as
## assignable (recruited or active; never transitioning). Only at dusk. OK, or ERR_UNAVAILABLE (not dusk, or
## not assignable now), ERR_DOES_NOT_EXIST (not in the recruit registry).
func plan_assignee(id: StringName) -> Error:
	var recruit: RecruitData = _roster().find_recruit(id) if not id.is_empty() else null
	if not id.is_empty() and recruit == null:
		return ERR_DOES_NOT_EXIST
	if _phase != NightPhase.DUSK or (recruit != null and not _roster().assignable().has(recruit)):
		return ERR_UNAVAILABLE
	_set_plan(_plan_operation, _plan_assignment, id)
	return OK


## The planned assignee: a recruit id, or &"" for "your contacts".
func planned_assignee() -> StringName:
	return _plan_assignee


## Where Adrian is, as the router last reported (the Roster: turning only at the HQ).
func get_location() -> StringName:
	return _location


## The result an assignment would have if resolved now with the planned assignee (OperationResolver with the
## current intel): the board shows it in words, so no assignment fails without warning (Q-21).
func expectation(id: StringName) -> StringName:
	return expectation_with(id, _plan_assignee)


## The same, with `assignee` (&"" for the contacts; a recruit who can't go counts as the contacts, as at dawn).
func expectation_with(id: StringName, assignee: StringName) -> StringName:
	var registry := _registry()
	var operation: OperationData = registry.find(id) if registry != null else null
	if operation == null or operation.is_playable():
		push_error("NightCycle.expectation(%s): not an assignment in the registry." % id)
		return OperationResult.FAILURE
	var chosen := DawnProcessor.assignee_for(_roster(), assignee, DEMO_ASSIGNEE_RATING)
	return OperationResolver.resolve_assignment(operation.difficulty, chosen.rating, chosen.band,
			_headquarters().intel_bonus())


## Each operation's last result: id → {"result": StringName, "night": int}. A copy.
func records() -> Dictionary:
	return _records.duplicate(true)


## Leaving the HQ at dusk calls this (through SceneRouter.location_changed): phase night, the clock starts
## full, and the planned playable operation's start_consequence is applied.
func begin_night() -> void:
	if _phase != NightPhase.DUSK:
		push_warning("NightCycle.begin_night(): it is %s, not dusk; nothing changed." % _phase)
		return
	_set_phase(NightPhase.NIGHT)
	_clock.start()
	_emit_clock()
	var registry := _registry()
	var operation: OperationData = registry.find(_plan_operation) if registry != null else null
	if operation != null and not operation.start_consequence.is_empty():
		GameState.apply_consequence(operation.start_consequence, operation.id)


## Adrian ends the night at the HQ (its bed, during the night). Runs dawn. False, and nothing happens, when
## it isn't night or he isn't at the HQ.
func end_night() -> bool:
	if _phase != NightPhase.NIGHT or _location != HQ_LOCATION or _retreat != Retreat.NONE or _router_busy():
		return false
	run_dawn(false)
	return true


## Resolves the night (plan D12), advances to the next dusk, autosaves at the HQ and sends dawn_reported.
## `forced` is true when dawn itself ended the night. Tests call it directly. The resolving is DawnProcessor's
## (M11 plan F4: the operations, their outcomes, the political dawn, the roster's dawn); NightCycle then
## advances the night, begins dusk, clears the plan and autosaves.
func run_dawn(forced: bool) -> DawnReport:
	var report := DawnReport.new()
	report.night = GameState.get_night()
	# Only when dawn caught him outside the HQ (even if a death took him back first): at the HQ already,
	# dawn just arrives (QA, M9).
	report.forced_retreat = forced and _dawn_caught_outside
	_dawn_caught_outside = false
	if _phase != NightPhase.NIGHT:
		push_error("NightCycle.run_dawn(): it is %s, not night; nothing resolved." % _phase)
		return report
	_retreat = Retreat.NONE
	_set_phase(NightPhase.DAWN)
	var dawn := DawnProcessor.new(_headquarters(), _roster(), _factions(), GameState, _registry(),
			autosave_call if autosave_call.is_valid() else SaveManager.autosave)
	dawn.resolve(report, _plan_operation, _plan_assignment, _plan_assignee, DEMO_ASSIGNEE_RATING, _records)
	GameState.set_night(mini(report.night + 1, GameState.MAX_NIGHT))
	# M14 QA (S2): the plan is cleared before dusk begins, so nothing that hears the new dusk (the guidance tracker)
	# reads last night's operation as tonight's.
	_set_plan(&"", &"", &"")
	_set_phase(NightPhase.DUSK)
	_clock.stop_full()
	_emit_clock()
	report.autosave_error = dawn.autosave(HQ_LOCATION, HQ_SPAWN)
	_log("dawn of night %d done (%s), autosave %s" % [report.night, "forced" if forced else "slept",
			error_string(report.autosave_error)])
	dawn_reported.emit(report)
	return report


## For the debug menu and tests: set the seconds left (the clock keeps its running state), or jump to dawn
## now (forced, as if the clock ran out).
func debug_set_seconds_left(seconds: int) -> void:
	_handle_clock(_clock.set_seconds_left(seconds))


func debug_force_dawn() -> void:
	if _phase != NightPhase.NIGHT or _retreat != Retreat.NONE:
		push_warning("NightCycle.debug_force_dawn(): it is %s; nothing changed." % _phase)
		return
	_clock.restore(0, false)
	_emit_clock()
	_start_retreat()


## Back to a new game: the opening night (phase night, clock stopped, plan and records empty).
## GameState.reset() calls it.
func reset() -> void:
	_set_state(NightPhase.NIGHT, NIGHT_SECONDS, false, [&"", &"", &""], {})
	# A new game has no open dialogue, menu or notice, and Adrian is alive: a hold left by a scene freed
	# mid-notice must not stop the next game's clock (QA, M9).
	_dialogues.clear()
	_menus.clear()
	_inspecting = false
	_adrian_dead = false


## TDD §6.3. The `night_cycle` section (plan D13).
func to_save_data() -> Dictionary:
	var ids: Array[StringName] = []
	ids.assign(_records.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var saved_records: Dictionary = {}
	for id: StringName in ids:
		saved_records[String(id)] = {KEY_RESULT: String(_records[id][KEY_RESULT]), KEY_NIGHT: _records[id][KEY_NIGHT]}
	return {
		KEY_PHASE: String(_phase),
		KEY_CLOCK: {KEY_RUNNING: _clock.is_running(), KEY_SECONDS_LEFT: _clock.seconds_left()},
		KEY_PLAN: {KEY_OPERATION: String(_plan_operation), KEY_ASSIGNMENT: String(_plan_assignment),
				KEY_ASSIGNEE: String(_plan_assignee)},
		KEY_RECORDS: saved_records,
	}


## "" when `data` is a valid section, or why not. Changes nothing. Strict.
func validate_save_data(data: Dictionary) -> String:
	return NightCycleSection.problem(data, _registry(), GameState.MAX_NIGHT,
			func(id: StringName) -> bool: return _roster().find_recruit(id) != null)


## Resets, then loads `data`. A section validate_save_data() refuses is reported and changes nothing.
func load_save_data(data: Dictionary) -> void:
	var problem := validate_save_data(data)
	if not problem.is_empty():
		push_error("NightCycle.load_save_data(): %s; nothing changed." % problem)
		return
	var clock: Dictionary = data[KEY_CLOCK]
	var saved_plan: Dictionary = data[KEY_PLAN]
	var loaded: Dictionary[StringName, Dictionary] = {}
	for id: Variant in data[KEY_RECORDS]:
		var entry: Dictionary = data[KEY_RECORDS][id]
		loaded[StringName(id)] = {KEY_RESULT: StringName(entry[KEY_RESULT]), KEY_NIGHT: int(entry[KEY_NIGHT])}
	var plan_ids: Array[StringName] = [StringName(saved_plan[KEY_OPERATION]),
			StringName(saved_plan[KEY_ASSIGNMENT]), StringName(saved_plan[KEY_ASSIGNEE])]
	# More seconds left than tonight's length (a save from a longer night, M13): clamped to a full night.
	_set_state(StringName(data[KEY_PHASE]), mini(int(clock[KEY_SECONDS_LEFT]), NIGHT_SECONDS),
			bool(clock[KEY_RUNNING]), plan_ids, loaded)


func _succeeded(id: StringName) -> bool:
	var record: Dictionary = _records.get(id, {})
	return record.get(KEY_RESULT, &"") == OperationResult.SUCCESS


func _is_held() -> bool:
	return (is_inside_tree() and get_tree().paused) or not _dialogues.is_empty() or not _menus.is_empty() \
			or _inspecting or _router_busy() or _adrian_dead


func _handle_clock(events: Array[StringName]) -> void:
	if events.has(NightClock.EVENT_SECOND) or events.has(NightClock.EVENT_DAWN):
		_emit_clock()
	if events.has(NightClock.EVENT_FIRST_LIGHT):
		_log("first light, %d s left" % _clock.seconds_left())
		first_light.emit()
	if events.has(NightClock.EVENT_DAWN):
		_start_retreat()


## The clock ran out: dawn in place at the HQ, otherwise the forced retreat (see the header).
func _start_retreat() -> void:
	_retreat = Retreat.WAITING
	_retreat_attempts = 0
	_dawn_caught_outside = _location != HQ_LOCATION
	_log("dawn: the clock ran out at %s" % ("the HQ" if _location == HQ_LOCATION else String(_location)))
	_service_retreat()


func _service_retreat() -> void:
	if _retreat == Retreat.TRAVELLING:
		if _router_busy():
			return
		if _retreat_arrived and _adrian_dead:
			_retreat = Retreat.WAITING  # Died on the way (review I1): wait for the respawn, then go again.
			return
		if _retreat_arrived:
			run_dawn(true)
			return
		_retreat = Retreat.WAITING  # Abandoned before the screen went black: try again.
	if _router_busy() or _adrian_dead:
		return
	if _location == HQ_LOCATION:
		run_dawn(true)
		return
	_retreat_attempts += 1
	if _retreat_attempts > MAX_RETREAT_ATTEMPTS:
		push_warning("NightCycle: no trip to the HQ worked; dawn runs where Adrian stands.")
		run_dawn(true)
		return
	_retreat_arrived = false
	router.call(&"go_to", HQ_LOCATION, HQ_SPAWN, func() -> void: _retreat_arrived = true)
	if _router_busy():
		_retreat = Retreat.TRAVELLING


func _on_roster_changed() -> void:
	if _plan_assignee.is_empty():
		return
	var recruit := _roster().find_recruit(_plan_assignee)
	if recruit == null or not _roster().assignable().has(recruit):
		_log("the planned assignee %s can't go any more; your contacts will" % _plan_assignee)
		_set_plan(_plan_operation, _plan_assignment, &"")


func _on_location_changed(location_id: StringName) -> void:
	_location = location_id
	if _phase == NightPhase.DUSK and location_id != HQ_LOCATION:
		begin_night()


## `plan_ids` is [operation, assignment, assignee].
func _set_state(phase: StringName, seconds: int, running: bool, plan_ids: Array[StringName],
		loaded_records: Dictionary[StringName, Dictionary]) -> void:
	_retreat = Retreat.NONE
	_records = loaded_records
	var clock_before := [_clock.seconds_left(), _clock.is_running()]
	_clock.restore(seconds, running)
	_set_phase(phase)
	if [_clock.seconds_left(), _clock.is_running()] != clock_before:
		_emit_clock()
	_set_plan(plan_ids[0], plan_ids[1], plan_ids[2])


func _set_phase(phase: StringName) -> void:
	if phase != _phase:
		_phase = phase
		_log("phase %s" % phase)
		phase_changed.emit(phase)


func _set_plan(operation: StringName, assignment: StringName, assignee: StringName) -> void:
	if operation != _plan_operation or assignment != _plan_assignment or assignee != _plan_assignee:
		_plan_operation = operation
		_plan_assignment = assignment
		_plan_assignee = assignee
		plan_changed.emit()


func _emit_clock() -> void:
	clock_changed.emit(_clock.seconds_left(), NIGHT_SECONDS, _clock.is_running())


func _router_busy() -> bool:
	return is_instance_valid(router) and bool(router.call(&"is_transitioning"))


func _roster() -> RosterScript:
	if roster == null:
		roster = get_node_or_null(^"/root/Roster") as RosterScript
	return roster


func _factions() -> FactionsScript:
	if factions == null:
		factions = get_node_or_null(^"/root/Factions") as FactionsScript
	return factions


func _headquarters() -> HeadquartersScript:
	if headquarters == null:
		headquarters = get_node_or_null(^"/root/Headquarters") as HeadquartersScript
	return headquarters


func _registry() -> OperationRegistry:
	if operation_registry == null:
		if not ResourceLoader.exists(OperationRegistry.PATH):
			push_error("NightCycle: no operation registry at '%s'." % OperationRegistry.PATH)
			return null
		operation_registry = load(OperationRegistry.PATH) as OperationRegistry
		if operation_registry == null:
			push_error("NightCycle: '%s' is not an OperationRegistry." % OperationRegistry.PATH)
	return operation_registry


func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[night] %s" % message)
