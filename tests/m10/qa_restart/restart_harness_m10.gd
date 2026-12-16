extends Node
## QA M10 (test harness, not game code): one phase of the two-process restart test of recruitment (save
## version 5). It sets SaveManager.save_dir, boots the real core/main/main.tscn and plays it with injected keys
## and simulated gamepad buttons (tests/m10/qa_driver_m10.gd). run_restart_test.py runs the phases as separate
## processes.
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m10/qa_restart/restart_harness_m10.tscn -- `
##       --phase=save|load|clean --save-dir=user://test_saves/qa_m10_restart
##
## - save:  needs an empty folder. New game -> HQ -> sleep (night 0) -> dusk of night 1; meets the recruit (the
##          kept_word answer: loyalty 60, candidate); Reserve +10 on the debug Night page (30); recruits them at
##          the roster station; plans the restock with the recruit as "Who goes" (gamepad); asks for their
##          consent (disclosure, ask: they agree), then "Not now"; saves slot 1 at the HQ save point. Then turns
##          them (disclosure, ask, agree, turn: reserve 0, transitioning, 3 nights left; the planned assignee is
##          cleared, since they can't go); saves slot 2; quits through the pause menu.
## - load:  a fresh process. Checks a new game (the recruit unknown) and both files (version 5, the roster entry,
##          the plan); loads slot 2 through Pause > Load and checks the transitioning recruit, nights left, consent
##          and the cleared assignee; loads slot 1 and checks the recruited recruit, consent and assignee, that the
##          loaded consent doesn't skip the disclosure, then plays on to a dawn (out, back, sleep): the recruit
##          takes the restock (Success).
## - clean: deletes the folder (only under user://test_saves/).
## Prints `QA_M10_RESTART …` lines. Exit 0 pass, 1 a check or step failed, 2 bad arguments, 3 timed out.

const Driver := preload("res://tests/m10/qa_driver_m10.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const TIMEOUT_SECONDS := 150.0
const TAG := "QA_M10_RESTART"
## The two saved roster entries (slot 1: recruited and consenting; slot 2: transitioning).
const RECRUITED := {"state": "recruited", "loyalty": 60, "consent": true, "turning_failed": false, "nights_left": 0,
		"lost_reason": "", "warned": false}
const TURNED := {"state": "transitioning", "loyalty": 60, "consent": true, "turning_failed": false, "nights_left": 3,
		"lost_reason": "", "warned": false}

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
	ok = ok and await _d.answer_recruit(Driver.KEPT_WORD) and await _d.debug_night(&"reserve_add")
	ok = ok and await _d.open_roster() and await _d.panel_act() and await _d.flow_take(RecruitmentFlowScreen.RECRUIT)
	ok = ok and await _d.close_flow() and await _d.close_screen(_d.roster_panel())
	ok = ok and await _d.open_board() and await _d.plan_note(Driver.AS_RESTOCK) and await _select_assignee_row()
	if ok:
		await _d.pad_tap_button(Driver.PAD_A)
		ok = NightCycle.planned_assignee() == Driver.RECRUIT or _d.fail("Who goes did not change to the recruit")
	ok = ok and await _d.close_screen(_d.board())
	ok = ok and await _d.open_roster() and await _d.panel_act(true) and await _d.flow_take(RecruitmentFlowScreen.ASK, true)
	ok = ok and await _d.flow_take(RecruitmentFlowScreen.NOT_NOW, true)
	ok = ok and await _d.wait_until(func() -> bool: return not _d.flow().is_open(), "Not now to close the flow")
	ok = ok and await _d.close_screen(_d.roster_panel())
	ok = ok and (Roster.has_consent(Driver.RECRUIT) or _d.fail("their agreement was not recorded"))
	ok = ok and await _d.use_hq_save_point() and await _d.save_to_slot(1) and await _d.close_save_menu()
	_print_state("slot 1")
	ok = ok and await _d.open_roster() and await _d.panel_act(true)
	ok = ok and await _d.flow_take(RecruitmentFlowScreen.ASK, true) and await _d.flow_take(RecruitmentFlowScreen.TURN, true)
	ok = ok and (Roster.get_state(Driver.RECRUIT) == RecruitState.TRANSITIONING or _d.fail("the turning did not happen"))
	ok = ok and await _d.close_flow() and await _d.close_screen(_d.roster_panel())
	ok = ok and await _d.use_hq_save_point() and await _d.save_to_slot(2)
	if not ok:
		_finish(_d.error)
		return
	_print_state("slot 2")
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


func _print_state(what: String) -> void:
	print("%s phase=save %s roster %s plan %s reserve %d night %d" % [TAG, what, JSON.stringify(Roster.to_save_data()),
			JSON.stringify(NightCycle.to_save_data().get("plan")), Headquarters.get_blood_reserve(), GameState.get_night()])


func _load_phase() -> void:
	if not await _d.wait_settled():
		_finish(_d.error)
		return
	_check(_d.here() == Driver.STREET and GameState.get_night() == 0 and Roster.get_state(Driver.RECRUIT) == RecruitState.UNKNOWN
			and Roster.to_save_data().is_empty() and Headquarters.get_blood_reserve() == 20,
			"a fresh process starts a new game: the street, night 0, the recruit unknown, reserve 20")
	var files: Array[Dictionary] = [_read_json(_dir.path_join("slot_1.json")), _read_json(_dir.path_join("slot_2.json"))]
	var entries: Array[Dictionary] = [RECRUITED, TURNED]
	var assignees: Array[String] = [String(Driver.RECRUIT), ""]
	for i: int in 2:
		var roster: Dictionary = files[i].get("roster", {}) as Dictionary
		var plan: Dictionary = (files[i].get("night_cycle", {}) as Dictionary).get("plan", {}) as Dictionary
		# Version 5 in M10; 6 since M11.
		_check(int(files[i].get("save_version", 0)) == 7, "slot %d is version 7 (%s)" % [i + 1, files[i].get("save_version")])
		_check(roster == JSON.parse_string(JSON.stringify({String(Driver.RECRUIT): entries[i]})),
				"slot %d's roster is %s (%s)" % [i + 1, entries[i]["state"], roster])
		_check(plan == {"operation": "", "assignment": String(Driver.AS_RESTOCK), "assignee": assignees[i]},
				"slot %d's plan is the restock, assignee '%s' (%s)" % [i + 1, assignees[i], plan])
	# Slot 2: the transitioning recruit.
	if not await _d.load_row(2):
		_finish(_d.error)
		return
	_check(JSON.parse_string(JSON.stringify(Roster.to_save_data())) == files[1].get("roster"), "slot 2: the Roster equals the file's")
	_check(Roster.get_state(Driver.RECRUIT) == RecruitState.TRANSITIONING and Roster.get_loyalty(Driver.RECRUIT) == 60
			and Roster.has_consent(Driver.RECRUIT) and not Roster.turning_failed(Driver.RECRUIT)
			and Roster.nights_left(Driver.RECRUIT) == 3 and NightCycle.planned_assignee().is_empty()
			and Headquarters.get_blood_reserve() == 0,
			"slot 2: transitioning, loyalty 60, consent, not failed, 3 nights left, no assignee, reserve 0")
	if await _d.open_roster():
		_check(_d.roster_note_text() == "Recovering from the turning. Loyalty: steady." and _d.loyalty_leaks(60).is_empty(),
				"slot 2: the panel reads '%s', no loyalty number" % _d.roster_note_text())
		await _d.close_screen(_d.roster_panel())
	# Slot 1: recruited, consenting, planned to go.
	if not await _d.load_row(1):
		_finish(_d.error)
		return
	_check(_d.loads == [[2, OK], [1, OK]], "slots 2 and 1 loaded with OK (%s)" % [_d.loads])
	_check(JSON.parse_string(JSON.stringify(Roster.to_save_data())) == files[0].get("roster"), "slot 1: the Roster equals the file's")
	_check(Roster.get_state(Driver.RECRUIT) == RecruitState.RECRUITED and Roster.get_loyalty(Driver.RECRUIT) == 60
			and Roster.has_consent(Driver.RECRUIT) and Roster.nights_left(Driver.RECRUIT) == 0
			and NightCycle.planned_assignment() == Driver.AS_RESTOCK and NightCycle.planned_assignee() == Driver.RECRUIT
			and Headquarters.get_blood_reserve() == 30, "slot 1: recruited, loyalty 60, consent, the recruit planned, reserve 30")
	_check(NightCycle.get_phase() == NightPhase.DUSK and GameState.get_night() == 1 and _d.here() == Driver.HQ,
			"dusk of night 1 at the HQ")
	# A loaded consent isn't current: the flow opens on the disclosure and asks again.
	if await _d.open_roster() and await _d.panel_act():
		_check(_d.flow().get_step() == RecruitmentFlowScreen.Step.DISCLOSURE
				and not _d.flow().get_choices().has(RecruitmentFlowScreen.TURN), "slot 1: the flow opens on the disclosure")
		await _d.close_flow()
		await _d.close_screen(_d.roster_panel())
	if await _d.open_board():
		print("%s phase=load board: %s / %s" % [TAG, _d.board().get_assignee_line(), _d.note_line(Driver.AS_RESTOCK)])
		_check(_d.board().get_assignee_line() == "Who goes: %s, steady" % Roster.display_name(Driver.RECRUIT)
				and _d.note_line(Driver.AS_RESTOCK) == "Expected: Favourable" and _d.loyalty_leaks(60).is_empty(),
				"the board: the recruit goes, Favourable, no loyalty number")
		await _d.close_screen(_d.board())
	if not (await _d.hq_to_yard() and await _d.yard_to_hq() and await _d.sleep()):
		_finish(_d.error)
		return
	# M14 (QA): the report puts a result word on its own line under the title since addendum 3 (G12); dawn_lines() adds
	# the "Title: Result" pairs, so the check reads as it did.
	var lines: PackedStringArray = _d.dawn_lines()
	print("%s phase=load dawn report: %s" % [TAG, " / ".join(lines)])
	_check(lines.has("Restock the reserve: Success") and _d.dawns.back().assignee == Driver.RECRUIT
			and _d.loyalty_leaks(60).is_empty(), "the dawn report: the recruit's restock succeeded, no loyalty number")
	_check(Roster.get_state(Driver.RECRUIT) == RecruitState.RECRUITED and GameState.get_night() == 2
			and NightCycle.get_phase() == NightPhase.DUSK, "still recruited, dusk of night 2")
	_finish("")


func _select_assignee_row() -> bool:
	for i: int in 6:
		if _d.board().is_assignee_selected():
			return true
		await _d.pad_tap_button(Driver.PAD_DOWN)
	return _d.board().is_assignee_selected() or _d.fail("the Who goes row was never selected")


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
