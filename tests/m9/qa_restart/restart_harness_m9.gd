extends Node
## QA M9 (test harness, not game code): one phase of the two-process restart test of the night cycle and the
## HQ (save version 4; 5 since M10; 6 since M11). It sets SaveManager.save_dir, boots the real core/main/main.tscn and plays it with
## injected keys (tests/m9/qa_driver_m9.gd). run_restart_test.py runs the phases as separate processes.
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m9/qa_restart/restart_harness_m9.tscn -- `
##       --phase=save|load|clean --save-dir=user://test_saves/qa_m9_restart
##
## - save:  needs an empty folder. New game -> HQ -> sleep (night 0) -> dusk of night 1; Money +50 and
##          Notoriety +10 on the debug Night page; builds the Map room at the slot; plans the broken seal and
##          the ledger at the board; saves to slot 1 at the HQ save point; quits through the pause menu.
## - load:  a fresh process. Checks a new game, loads slot 1 through Pause > Load, checks phase, night, money,
##          reserve, notoriety, the Map room (and its table), the plan and the checkpoint against the file;
##          measures frame times at the HQ and in the street with the clock running; then plays on to a dawn
##          (back to the HQ, sleep) and checks the report.
## - clean: deletes the folder (only under user://test_saves/).
## Prints `QA_M9_RESTART …` lines. Exit 0 pass, 1 a check or step failed, 2 bad arguments, 3 timed out.

const Driver := preload("res://tests/m9/qa_driver_m9.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const TIMEOUT_SECONDS := 150.0
const TAG := "QA_M9_RESTART"
const SAMPLE_FRAMES := 300

var _phase: String = ""
var _dir: String = ""
var _main: Node = null
var _d: Driver = null
var _failures: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		if parts.size() == 2 and parts[0] == "phase":
			_phase = parts[1]
		elif parts.size() == 2 and parts[0] == "save-dir":
			_dir = parts[1]
	if not ["save", "load", "clean"].has(_phase) or not _dir.begins_with(Driver.TEST_ROOT) \
			or _dir.length() <= Driver.TEST_ROOT.length():
		printerr("%s usage: -- --phase=save|load|clean --save-dir=%s<name>" % [TAG, Driver.TEST_ROOT])
		get_tree().quit(2)
		return
	get_tree().create_timer(TIMEOUT_SECONDS, true, false, true).timeout.connect(_on_timeout)
	if _phase == "clean":
		Driver.delete_dir(_dir)
		print("%s phase=clean deleted %s" % [TAG, ProjectSettings.globalize_path(_dir)])
		get_tree().quit(0)
		return
	SaveManager.save_dir = _dir
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_d = Driver.new(_main)
	if _phase == "save":
		await _save_phase()
	else:
		await _load_phase()


func _save_phase() -> void:
	if DirAccess.dir_exists_absolute(_dir) and not DirAccess.get_files_at(_dir).is_empty():
		_finish("the save folder is not empty; run --phase=clean first")
		return
	var ok: bool = await _d.wait_settled() and await _d.opening_night_to_dusk()
	ok = ok and await _d.debug_night(&"money_add") and await _d.debug_night(&"notoriety_add")
	ok = ok and await _d.build_map_room() and await _d.open_board() and await _d.plan_note(Driver.OP_SEAL)
	ok = ok and await _d.plan_note(Driver.AS_LEDGER) and await _d.close_screen(_d.board())
	ok = ok and await _d.use_hq_save_point() and await _d.save_to_slot(1)
	if not ok:
		_finish(_d.error)
		return
	print("%s phase=save headquarters %s" % [TAG, JSON.stringify(Headquarters.to_save_data())])
	print("%s phase=save night_cycle %s night %d" % [TAG, JSON.stringify(NightCycle.to_save_data()), GameState.get_night()])
	print("%s phase=save file %s" % [TAG, ProjectSettings.globalize_path(_dir.path_join("slot_1.json"))])
	# Close the save menu, then quit the way a player would: Esc, Quit, confirm.
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_ESCAPE)
	if not _d.pause_menu().is_open():
		_finish("Esc did not open the pause menu")
		return
	await _d.press(KEY_S)
	await _d.press(KEY_S)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	await _d.press(KEY_W)  # from Cancel to Quit
	print("%s phase=save quitting through the pause menu" % TAG)
	_d.key(KEY_E, true)
	# get_tree().quit() ends the process with exit 0 at the end of this frame; the watchdog catches a hang.


func _load_phase() -> void:
	if not await _d.wait_settled():
		_finish(_d.error)
		return
	_check(_d.here() == Driver.STREET and NightCycle.get_phase() == NightPhase.NIGHT and GameState.get_night() == 0
			and Headquarters.get_money() == 30 and Headquarters.built_facilities().is_empty(),
			"a fresh process starts a new game: the opening night in the street, money 30, nothing built")
	var file: Dictionary = _read_json(_dir.path_join("slot_1.json"))
	_check(int(file.get("save_version", 0)) == 7, "the file is version 7 (%s)" % file.get("save_version"))
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	if not _d.load_menu().is_open():
		_finish("the load menu did not open")
		return
	print("%s phase=load rows: %s" % [TAG, " / ".join(_d.row_texts(_d.load_menu()))])
	if not await _d.select_row(_d.load_menu(), 1):
		_finish(_d.error)
		return
	await _d.press(KEY_E)
	if not await _d.wait_until(func() -> bool: return not _d.loads.is_empty(), "load_finished") \
			or not await _d.wait_settled():
		_finish(_d.error)
		return
	_check(_d.loads == [[1, OK]], "slot 1 loaded with OK (%s)" % [_d.loads])
	var hq: Dictionary = file.get("headquarters", {}) as Dictionary
	var cycle: Dictionary = file.get("night_cycle", {}) as Dictionary
	_check(JSON.parse_string(JSON.stringify(Headquarters.to_save_data())) == hq, "headquarters equals the file's (%s)" % hq)
	_check(JSON.parse_string(JSON.stringify(NightCycle.to_save_data())) == cycle, "night_cycle equals the file's (%s)" % cycle)
	_check(int(hq.get("money", -1)) == 40 and int(hq.get("notoriety", -1)) == 10 and int(hq.get("blood_reserve", -1)) == 20
			and hq.get("facilities") == ["facility_map_room"], "the file holds money 40, reserve 20, notoriety 10, the Map room")
	_check(NightCycle.get_phase() == NightPhase.DUSK and not NightCycle.is_clock_running() and GameState.get_night() == 1,
			"dusk of night 1, the clock stopped (%s, night %d)" % [NightCycle.get_phase(), GameState.get_night()])
	_check(NightCycle.planned_operation() == Driver.OP_SEAL and NightCycle.planned_assignment() == Driver.AS_LEDGER,
			"the plan is the seal and the ledger")
	_check(_d.here() == Driver.HQ and _d.player().global_position == Driver.HQ_REST_FEET,
			"the player stands at the HQ's rest spawn (%s %s)" % [_d.here(), _d.player().global_position])
	_check(_d.map_table() != null and _d.map_table().visible, "the map table shows in the HQ")
	_check(_d.hud().get_night_word() == "Dusk", "the HUD reads Dusk (%s)" % _d.hud().get_night_word())
	if await _d.open_board():
		_check(_d.note_line(Driver.AS_LEDGER) == "Expected: Uncertain", "the ledger is Uncertain with the Map room (%s)"
				% _d.note_line(Driver.AS_LEDGER))
		await _d.close_screen(_d.board())
	await _measure("the HQ at dusk")
	# Plays on: out to the street with the clock running, back, sleep.
	if not (await _d.hq_to_street()):
		_finish(_d.error)
		return
	var at_street: int = NightCycle.get_seconds_left()
	await _measure("the street with the clock running")
	_check(NightCycle.is_clock_running() and NightCycle.get_seconds_left() < at_street, "the clock ran in the street (%d -> %d)"
			% [at_street, NightCycle.get_seconds_left()])
	if not (await _d.street_to_hq() and await _d.sleep()):
		_finish(_d.error)
		return
	# M14 (QA): the report puts a result word on its own line under the title since addendum 3 (G12); dawn_lines() adds
	# the "Title: Result" pairs, so the check reads as it did.
	var lines: PackedStringArray = _d.dawn_lines()
	print("%s phase=load dawn report: %s" % [TAG, " / ".join(lines)])
	_check(lines.has("Dawn ends night 1.") and lines.has("Copy a ledger: Partial success")
			and lines.has("The broken seal: Failure") and lines.has("Money +10") and lines.has("Your notoriety has risen."),
			"the dawn report shows the loaded plan's results")
	_check(Headquarters.get_money() == 50 and Headquarters.get_notoriety() == 15 and GameState.get_night() == 2
			and NightCycle.get_phase() == NightPhase.DUSK, "money 50, notoriety 15, dusk of night 2")
	_finish("")


## Frame times over SAMPLE_FRAMES frames where the player stands.
func _measure(where: String) -> void:
	var worst: Array[float] = [0.0, 0.0]
	var totals: Array[float] = [0.0, 0.0]
	for i: int in SAMPLE_FRAMES:
		await get_tree().process_frame
		var process: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var physics: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		worst[0] = maxf(worst[0], process)
		worst[1] = maxf(worst[1], physics)
		totals[0] += process
		totals[1] += physics
	print("%s phase=load frames in %s (%d): process avg %.3f ms max %.3f ms; physics avg %.3f ms max %.3f ms" % [TAG,
			where, SAMPLE_FRAMES, totals[0] / SAMPLE_FRAMES, worst[0], totals[1] / SAMPLE_FRAMES, worst[1]])


func _check(passed: bool, what: String) -> void:
	print("%s check %s: %s" % [TAG, "PASS" if passed else "FAIL", what])
	if not passed:
		_failures.append(what)


## Ends the phase: `problem` is a step failure ("" if none); any failed check fails it too.
func _finish(problem: String) -> void:
	if not problem.is_empty():
		_failures.append(problem)
	var passed: bool = _failures.is_empty()
	print("%s phase=%s result=%s%s" % [TAG, _phase, "PASS" if passed else "FAIL",
			"" if passed else " (%s)" % "; ".join(_failures)])
	if _d != null:
		_d.dispose()
	get_tree().paused = false
	get_tree().quit(0 if passed else 1)


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _on_timeout() -> void:
	print("%s phase=%s result=FAIL (timed out after %d s)" % [TAG, _phase, int(TIMEOUT_SECONDS)])
	if _d != null:
		_d.dispose()
	get_tree().paused = false
	get_tree().quit(3)
