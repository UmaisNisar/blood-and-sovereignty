extends Node
## QA M7, Done-when 1 "survive save and load" (test harness, not game code): one phase of the two-process
## restart test with the quest. It sets SaveManager.save_dir, boots the real core/main/main.tscn and plays it
## with injected keys (tests/m7/qa_driver_m7.gd). run_restart_test.py runs the phases as separate processes.
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m7/qa_restart/restart_harness_m7.tscn -- `
##       --phase=save|load|clean --save-dir=user://test_saves/qa_m7_restart
##
## - save:  needs an empty folder. Plays the quest to a mid-point: reads the letter (the quest starts), finds
##          the torn page with Enhanced Senses (Q) and the street notebook, calls the Ferryman through the
##          Lamplighter, asks him (deflected), hears the Lamplighter's testimony (obj_demo_witness). The
##          dialogue records an approach only in the same conversation that settles the quest, so the
##          approach (`investigate`) is recorded with the debug menu's Quests page (F1, Enter). Then it saves
##          to slot 1 at the study's save point and quits through the pause menu's Quit and its confirmation.
## - load:  a fresh process. Checks a new game's state, loads slot 1 through Pause > Load, checks the quest's
##          status, objectives, approach, the items, flags, attitude, the checkpoint and the journal, against
##          the file; then finishes the quest (the evidence response, then the threat) and checks the later
##          line reads `investigate` and `warned_off`.
## - clean: deletes the folder (only under user://test_saves/).
## Prints `QA_M7_RESTART …` lines. Exit 0 pass, 1 a check or step failed, 2 bad arguments, 3 timed out.

const Driver := preload("res://tests/m7/qa_driver_m7.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const TIMEOUT_SECONDS := 150.0
const TAG := "QA_M7_RESTART"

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
	var ok: bool = await _d.wait_settled()
	ok = ok and await _d.start_quest()
	ok = ok and await _d.find_page()
	ok = ok and await _d.study_to_street()
	ok = ok and await _d.find_notebook()
	ok = ok and await _d.street_to_yard()
	ok = ok and await _d.talk_to(&"Lamplighter") and await _d.choose_text(Driver.EMPATHETIC)
	ok = ok and await _d.finish_conversation()
	ok = ok and await _d.talk_to(&"Ferryman") and await _d.choose_text(Driver.ASK) and await _d.finish_conversation()
	ok = ok and (await _d.listen(&"Lamplighter")).size() > 0 and await _d.finish_conversation()
	ok = ok and await _d.yard_to_street() and await _d.street_to_study()
	ok = ok and await _d.open_debug_quests() and await _d.press_debug(Driver.QUEST, "approach investigate")
	ok = ok and await _d.close_debug()
	if not ok:
		_finish(_d.error)
		return
	_check(Quests.status(Driver.QUEST) == &"active", "the quest is active before saving")
	_check(Quests.approach(Driver.QUEST) == &"investigate", "the approach investigate is recorded before saving")
	ok = await _d.use_save_point() and await _d.save_to_slot(1)
	if not ok:
		_finish(_d.error)
		return
	print("%s phase=save game_state %s" % [TAG, JSON.stringify(GameState.to_save_data())])
	print("%s phase=save quests %s" % [TAG, JSON.stringify(Quests.to_save_data())])
	print("%s phase=save file %s" % [TAG, ProjectSettings.globalize_path(_dir.path_join("slot_1.json"))])
	if not _failures.is_empty():
		_finish("")
		return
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
	_check(_d.here() == Driver.STREET, "a fresh process starts in the street (at %s)" % _d.here())
	_check(GameState.to_save_data()["flags"].is_empty() and Quests.to_save_data().is_empty(),
			"a fresh process starts with a new game's state and no quests")
	var file: Dictionary = _read_json(_dir.path_join("slot_1.json"))
	_check(int(file.get("save_version", 0)) == SaveManager.SAVE_VERSION, "the file is version %d (%s)"
			% [SaveManager.SAVE_VERSION, file.get("save_version")])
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
	_check(JSON.parse_string(JSON.stringify(GameState.to_save_data())) == file.get("game_state"),
			"game_state equals the file's")
	_check(JSON.parse_string(JSON.stringify(Quests.to_save_data())) == file.get("quests"), "quests equals the file's")
	_check(_d.quest_record() == {"status": "active", "objectives": ["obj_demo_witness"], "approach": "investigate",
			"outcome": ""}, "the quest: active, obj_demo_witness done, approach investigate, no outcome (%s)"
			% _d.quest_record())
	for item: StringName in [Driver.LETTER, Driver.NOTEBOOK, Driver.PAGE]:
		_check(GameState.has_item(item), "%s is held" % item)
	for flag: StringName in [Driver.LETTER_FLAG, Driver.FERRYMAN_FLAG, Driver.DEFLECTED, Driver.TOLD]:
		_check(GameState.has_flag(flag), "%s is set" % flag)
	_check(GameState.get_attitude(Driver.LAMPLIGHTER) == &"cooperative", "the Lamplighter is cooperative")
	_check(_d.here() == Driver.STUDY and _d.player().global_position == Driver.REST_FEET,
			"the player stands at the study's rest spawn (%s %s)" % [_d.here(), _d.player().global_position])
	_check(_d.player().is_input_enabled() and not get_tree().paused, "the player has control, unpaused")
	_check(not _d.senses().is_active(), "Enhanced Senses is off after the load")
	if await _d.open_journal():
		var details := _d.journal().get_detail_texts()
		# Journal rule after the M7 review: the recorded route's open objective (investigate) is listed, and the
		# other route's objective shows because it is done; the not-done mark is "[-]".
		_check(details.has("[x] Find someone who saw the study door tonight.")
				and details.has("[-] Find what was left behind, and put it to its owner.")
				and details.has("[-] Settle it with whoever opened the letter."), "the journal marks the objectives")
		# M14 addendum 2 moved items off the Objectives page to the journal's Pocket tab: the same check, there.
		_d.journal().set_tab(Journal.POCKET)
		var pocket := _d.journal().get_quest_texts()
		_check(pocket.has("Torn page") and pocket.has("Rain-swollen notebook"),
				"the journal lists the items (Pocket: %s)" % ", ".join(pocket))
		_d.journal().set_tab(Journal.OBJECTIVES)
		await _d.close_journal()
	else:
		_check(false, "the journal opens after the load")

	# Finish the quest: the evidence response, then the threat.
	var ok: bool = await _d.study_to_street() and await _d.street_to_yard() and await _d.talk_to(&"Ferryman")
	if not ok:
		_finish(_d.error)
		return
	var offered := _d.box().get_response_texts()
	_check(offered.has(Driver.TESTIMONY) and offered.has(Driver.EVIDENCE), "the Ferryman offers both prepared approaches (%s)"
			% offered)
	ok = await _d.choose_text(Driver.EVIDENCE) and await _d.settle(Driver.WARN)
	if not ok:
		_finish(_d.error)
		return
	_check(_d.quest_record() == {"status": "completed", "objectives": ["obj_demo_evidence", "obj_demo_settle", "obj_demo_witness"],
			"approach": "investigate", "outcome": "warned_off"}, "the quest completed (%s)" % _d.quest_record())
	_check(GameState.has_choice(Driver.THREAT_TAG), "threatened_innocent is recorded")
	var later := await _d.listen(&"Ferryman")
	_check(later == PackedStringArray([Driver.AFTER_INVESTIGATE, Driver.AFTER_WARNED]), "the later line reads investigate and warned_off (%s)" % later)
	print("%s phase=load quests %s" % [TAG, JSON.stringify(Quests.to_save_data())])
	_finish("")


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
	_teardown()
	get_tree().quit(0 if passed else 1)


func _teardown() -> void:
	if _d != null:
		_d.dispose()
	get_tree().paused = false


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _on_timeout() -> void:
	print("%s phase=%s result=FAIL (timed out after %d s)" % [TAG, _phase, int(TIMEOUT_SECONDS)])
	_teardown()
	get_tree().quit(3)
