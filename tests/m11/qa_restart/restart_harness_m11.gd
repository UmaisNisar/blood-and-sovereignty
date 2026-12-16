extends Node
## QA M11 (test harness, not game code): one phase of the two-process restart test of the family simulation (save
## version 6). It sets SaveManager.save_dir, boots the real core/main/main.tscn and plays it with injected keys
## (tests/m11/qa_driver_m11.gd). run_restart_test.py runs the phases as separate processes.
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m11/qa_restart/restart_harness_m11.tscn -- `
##       --phase=save|load|clean --save-dir=user://test_saves/qa_m11_restart
##
## - save:  needs an empty folder. New game → HQ → sleep (night 0) → dusk of night 1; recruits the demo recruit;
##          the ambush with the contacts (Partial success: the loud kill, a vacancy, a passer-by hurt: Civilian
##          Harm noticed, the Butcher); dawn. Dusk of night 2: Money +50 (debug Night page) and the Map room built;
##          the strike at Morvane's head with the recruit (Success: a succession, an unsolved attack recorded on
##          night 2, the Ghost); dawn. Dusk of night 3: StoryBridge.apply("csq_demo_frame_morvane") (the stand-in for
##          a dialogue's `do story.apply`) queues a frame for dawn; saves slot 1 at the HQ save point. Then plays
##          the night on **without saving or loading** and writes what that dawn produced (its report lines, the
##          Factions section after it) to expected_dawn.json in the same test folder; quits through the pause menu.
## - load:  a fresh process. Checks a new game's political world, slot 1's file (version 6 and each piece in its
##          factions section), loads it through Pause > Load and checks Factions equals the file's section and every
##          piece survived (vacancy, succession, waiting attack, queue, reputations, harm, the recruit's loyalty);
##          then plays the same night and checks the dawn's lines and the Factions section after it equal the
##          unsaved run's.
## - clean: deletes the folder (only under user://test_saves/).
## Prints `QA_M11_RESTART …` lines. Exit 0 pass, 1 a check or step failed, 2 bad arguments, 3 timed out.

const Driver := preload("res://tests/m11/qa_driver_m11.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const TIMEOUT_SECONDS := 170.0
const TAG := "QA_M11_RESTART"
const EXPECTED := "expected_dawn.json"
const FRAME_CSQ := "csq_demo_frame_morvane"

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
	var ok: bool = await _d.wait_settled() and await _d.opening_night_to_dusk() and await _d.recruit_the_recruit()
	ok = ok and await _d.plan(Driver.OP_AMBUSH) and await _night("night 1, the ambush")
	ok = ok and (Factions.figure_state(Driver.LIEUTENANT) == Politics.FIGURE_VACANT or _d.fail("the lieutenant is not dead"))
	ok = ok and await _d.afford_and_build_map_room() and await _d.plan_with_recruit(Driver.OP_STRIKE)
	ok = ok and await _night("night 2, the strike")
	ok = ok and (Factions.head_state(Politics.MORVANE) == Politics.HEAD_SUCCESSION or _d.fail("no succession"))
	if not ok:
		_finish(_d.error)
		return
	StoryBridge.new(&"qa_m11_dialogue_stand_in").apply(FRAME_CSQ)
	ok = Factions.queued_count() == 1 or _d.fail("the frame was not queued")
	ok = ok and await _d.save_at_hq(1)
	if not ok:
		_finish(_d.error)
		return
	var saved: Dictionary = Factions.to_save_data()
	print("%s phase=save slot 1 factions %s roster %s night %d" % [TAG, JSON.stringify(saved),
			JSON.stringify(Roster.to_save_data()), GameState.get_night()])
	_check(not (saved[FactionsSection.ATTACKS] as Array).is_empty() and (saved[FactionsSection.QUEUE] as Array).size() == 1
			and Factions.civilian_harm() > 0 and Factions.reputation_value(Politics.GHOST) > 0
			and Factions.reputation_value(Politics.BUTCHER) > 0, "slot 1 holds a waiting attack, a queue, harm and reputations")
	# The unsaved continuation: the same night, played on in this process.
	if not await _d.night_and_sleep():
		_finish(_d.error)
		return
	var lines: PackedStringArray = _d.dawn_screen().get_lines()
	print("%s phase=save unsaved dawn: %s" % [TAG, " / ".join(lines)])
	var expected := {"lines": Array(lines), "factions": Driver.factions_text(), "loyalty": Roster.get_loyalty(Driver.RECRUIT)}
	var file := FileAccess.open(_dir.path_join(EXPECTED), FileAccess.WRITE)
	if file == null:
		_finish("could not write %s" % EXPECTED)
		return
	file.store_string(JSON.stringify(expected))
	file.close()
	if not await _d.close_dawn():
		_finish(_d.error)
		return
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


func _load_phase() -> void:
	if not await _d.wait_settled():
		_finish(_d.error)
		return
	var fresh: Dictionary = Factions.to_save_data()
	_check(_d.here() == Driver.STREET and GameState.get_night() == 0 and Factions.figure_state(Driver.LIEUTENANT) == Politics.FIGURE_PRESENT
			and Factions.head_state(Politics.MORVANE) == Politics.HEAD_PRESENT and Factions.queued_count() == 0
			and Factions.civilian_harm() == 0 and (fresh[FactionsSection.ATTACKS] as Array).is_empty(),
			"a fresh process starts a new game's political world")
	var file: Dictionary = _read_json(_dir.path_join("slot_1.json"))
	var expected: Dictionary = _read_json(_dir.path_join(EXPECTED))
	var section: Dictionary = file.get("factions", {}) as Dictionary
	_check(int(file.get("save_version", 0)) == 7, "slot 1 is version 7 (%s)" % file.get("save_version"))
	_check(not expected.is_empty(), "the unsaved run's dawn was written")
	var figure: Dictionary = (section.get("figures", {}) as Dictionary).get(String(Driver.LIEUTENANT), {}) as Dictionary
	var morvane: Dictionary = (section.get("families", {}) as Dictionary).get(String(Politics.MORVANE), {}) as Dictionary
	_check(figure.get("state") == "vacant" and int(figure.get("nights_left", 0)) > 0, "the file: a vacancy in progress (%s)" % [figure])
	_check((morvane.get("head", {}) as Dictionary).get("state") == "succession", "the file: Morvane's succession (%s)" % [morvane.get("head")])
	_check((section.get("attacks", []) as Array).size() == 1 and (section.get("queue", []) as Array).size() == 1,
			"the file: one waiting attack and one queued consequence (%s, %s)" % [section.get("attacks"), section.get("queue")])
	_check(int(section.get("civilian_harm", 0)) > 0 and section.get("harm_band") == "noticed",
			"the file: Civilian Harm, band noticed (%s, %s)" % [section.get("civilian_harm"), section.get("harm_band")])
	if not await _d.load_row(1):
		_finish(_d.error)
		return
	_check(_d.loads == [[1, OK]], "slot 1 loaded with OK (%s)" % [_d.loads])
	var canonical_file: String = JSON.stringify(section, "", true)
	_check(Driver.factions_text() == canonical_file, "Factions equals the file's section")
	_check(Factions.figure_state(Driver.LIEUTENANT) == Politics.FIGURE_VACANT and Factions.head_state(Politics.MORVANE) == Politics.HEAD_SUCCESSION
			and Factions.queued_count() == 1 and Factions.civilian_harm_band() == Politics.HARM_NOTICED
			and Factions.reputation_value(Politics.GHOST) > 0 and Factions.reputation_value(Politics.BUTCHER) > 0
			and Factions.relation(Politics.DRAVEN, Politics.MORVANE) == Politics.DISTRUSTFUL,
			"loaded: vacant, succession, one queued, harm noticed, Ghost and Butcher, the frame not yet applied")
	_check(Roster.get_state(Driver.RECRUIT) == RecruitState.RECRUITED and Roster.get_loyalty(Driver.RECRUIT) == 50,
			"loaded: the recruit recruited, loyalty 50 (60 − 10 for the harm band's rise)")
	_check(NightCycle.get_phase() == NightPhase.DUSK and GameState.get_night() == 3 and _d.here() == Driver.HQ,
			"dusk of night 3 at the HQ")
	if not await _d.night_and_sleep():
		_finish(_d.error)
		return
	var lines: PackedStringArray = _d.dawn_screen().get_lines()
	print("%s phase=load dawn: %s" % [TAG, " / ".join(lines)])
	_check(Array(lines) == (expected.get("lines", []) as Array), "the dawn's lines equal the unsaved run's")
	_check(Driver.factions_text() == String(expected.get("factions", "")), "Factions after the dawn equals the unsaved run's")
	_check(Roster.get_loyalty(Driver.RECRUIT) == int(expected.get("loyalty", -1)), "the recruit's loyalty equals the unsaved run's")
	_check(_d.dawn_digits().is_empty(), "no political number on the dawn report (%s)" % _d.dawn_digits())
	_finish("")


## A night with what is planned, from dusk at the HQ, to the next dusk.
func _night(what: String) -> bool:
	if not await _d.night_and_sleep():
		return false
	print("%s phase=save %s: %s" % [TAG, what, " / ".join(_d.dawn_screen().get_lines())])
	return await _d.close_dawn()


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
