extends Node
## QA M6, Done-when 2 (test harness, not game code): one phase of the two-process restart test. It sets
## SaveManager.save_dir, then boots the real core/main/main.tscn and plays it with injected keys
## (tests/m6/qa_driver.gd). The runner, run_restart_test.py, runs the phases as separate processes.
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m6/qa_restart/restart_harness.tscn -- `
##       --phase=save|load|clean --save-dir=user://test_saves/qa_restart
##
## - save:  needs an empty folder. Street → study (real door), reads the letter (real Inspectable), study →
##          street → yard, threatens the Lamplighter in the real conversation (attitude fearful, choice
##          threatened_innocent, the Ferryman's flag), back to the study, uses the save point, saves to
##          slot 1 through the save menu, then quits through the pause menu's Quit and its confirmation.
## - load:  a fresh process. Checks the state is a new game's, opens the pause menu, Load, slot 1, and
##          checks the flags, attitude, choice, place (the study's `rest` spawn) and play time.
## - clean: deletes the folder (only under user://test_saves/).
## Prints `QA_RESTART …` lines. Exit 0 pass, 1 a check or step failed, 2 bad arguments, 3 timed out.

const Driver := preload("res://tests/m6/qa_driver.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const TIMEOUT_SECONDS := 120.0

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
		printerr("QA_RESTART usage: -- --phase=save|load|clean --save-dir=%s<name>" % Driver.TEST_ROOT)
		get_tree().quit(2)
		return
	get_tree().create_timer(TIMEOUT_SECONDS, true, false, true).timeout.connect(_on_timeout)
	if _phase == "clean":
		Driver.delete_dir(_dir)
		print("QA_RESTART phase=clean deleted %s" % ProjectSettings.globalize_path(_dir))
		get_tree().quit(0)
		return
	SaveManager.save_dir = _dir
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
	var ok: bool = await _d.wait_settled()
	ok = ok and await _d.street_to_study()
	ok = ok and await _d.read_letter()
	ok = ok and await _d.study_to_street()
	ok = ok and await _d.street_to_yard()
	ok = ok and await _d.threaten_lamplighter()
	ok = ok and await _d.yard_to_street()
	ok = ok and await _d.street_to_study()
	ok = ok and await _d.use_save_point()
	ok = ok and await _d.save_to_slot(1)
	if not ok:
		_finish(_d.error)
		return
	print("QA_RESTART phase=save saved slot 1: %s" % JSON.stringify(GameState.to_save_data()))
	print("QA_RESTART phase=save file %s" % ProjectSettings.globalize_path(_dir.path_join("slot_1.json")))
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
	print("QA_RESTART phase=save quitting through the pause menu")
	_d.key(KEY_E, true)
	# get_tree().quit() ends the process with exit 0 at the end of this frame; the watchdog catches a hang.


func _load_phase() -> void:
	if not await _d.wait_settled():
		_finish(_d.error)
		return
	_check(_d.here() == Driver.STREET, "a fresh process starts in the street (at %s)" % _d.here())
	_check(GameState.to_save_data()["flags"].is_empty() and GameState.get_choices().is_empty(),
			"a fresh process starts with a new game's state")
	var file_playtime: int = SaveManager.get_summary(1).playtime_seconds
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	if not _d.load_menu().is_open():
		_finish("the load menu did not open")
		return
	print("QA_RESTART phase=load rows: %s" % " / ".join(_d.row_texts(_d.load_menu())))
	if not await _d.select_row(_d.load_menu(), 1):
		_finish(_d.error)
		return
	await _d.press(KEY_E)
	if not await _d.wait_until(func() -> bool: return not _d.loads.is_empty(), "load_finished") \
			or not await _d.wait_settled():
		_finish(_d.error)
		return
	_check(_d.loads == [[1, OK]], "slot 1 loaded with OK (%s)" % [_d.loads])
	_check(GameState.has_flag(Driver.LETTER_FLAG), "flag_demo_read_letter is set")
	_check(GameState.has_flag(Driver.FERRYMAN_FLAG), "flag_demo_ferryman_called is set")
	_check(GameState.get_attitude(Driver.LAMPLIGHTER) == &"fearful", "the Lamplighter is fearful (%s)"
			% GameState.get_attitude(Driver.LAMPLIGHTER))
	_check(GameState.has_choice(Driver.THREAT_TAG), "the choice threatened_innocent is recorded")
	_check(_d.here() == Driver.STUDY, "the player is in the study (%s)" % _d.here())
	_check(_d.player().global_position == Driver.REST_FEET, "the player stands at the rest spawn %s (%s)"
			% [Driver.REST_FEET, _d.player().global_position])
	_check(_d.player().facing == Vector2i.UP, "the player faces up (%s)" % _d.player().facing)
	_check(SaveManager.get_playtime_seconds() >= file_playtime and file_playtime > 0,
			"play time restored (%d s in the file, %d s now)" % [file_playtime, SaveManager.get_playtime_seconds()])
	_check(_d.player().is_input_enabled() and not get_tree().paused, "the player has control, unpaused")
	print("QA_RESTART phase=load state: %s" % JSON.stringify(GameState.to_save_data()))
	_finish("")


func _check(passed: bool, what: String) -> void:
	print("QA_RESTART check %s: %s" % ["PASS" if passed else "FAIL", what])
	if not passed:
		_failures.append(what)


## Ends the phase: `problem` is a step failure ("" if none); any failed check fails it too.
func _finish(problem: String) -> void:
	if not problem.is_empty():
		_failures.append(problem)
	var passed: bool = _failures.is_empty()
	print("QA_RESTART phase=%s result=%s%s" % [_phase, "PASS" if passed else "FAIL",
			"" if passed else " (%s)" % "; ".join(_failures)])
	_teardown()
	get_tree().quit(0 if passed else 1)


func _teardown() -> void:
	if _d != null:
		_d.dispose()
	get_tree().paused = false


func _on_timeout() -> void:
	print("QA_RESTART phase=%s result=FAIL (timed out after %d s)" % [_phase, int(TIMEOUT_SECONDS)])
	_teardown()
	get_tree().quit(3)
