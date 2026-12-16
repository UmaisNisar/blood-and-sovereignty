extends Node
## QA M13 (test harness, not game code): one phase of the slice's two-process restart test. It plays the game from
## the real title **instanced under this harness** (never the started scene, so the title and Main never name or
## read the player's settings file) with injected keys (tests/m13/qa_session_m13.gd, qa_driver_m13.gd).
## run_restart_test.py runs the phases as separate processes:
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m13/qa_restart/restart_harness_m13.tscn -- --phase=save|load|clean
##
## - save:  a fresh process. New Game from the title; the packet, the board (the warehouse), the quay door; the
##          tally slip; Hanne's tip; rest at the quay bench and save to slot 1 through the save menu; then quit
##          through the pause menu (Quit, confirm): a real process exit.
## - load:  a fresh process (nothing in memory: no slice flag, the opening night). The title offers Continue and
##          selects it; Continue loads the bench's save: the quay at the bench, night 1 at night with the clock
##          running and the seconds no more than saved, the plan, the quest, flags and items. Then it finishes the
##          night through one method (the hatch, the keepers, Bram, Ida, the pay desk by Senses, the Factor
##          eliminated quietly, out by the hatch, home, the bed), checks the dawn (success, Sable's price on the
##          killer, "does not know who struck it", the locked-door rumour, no demo line, the autosave), then the end
##          card after the report and "Continue playing" (dusk of night 2, the end note on the desk).
## - clean: deletes the save folder and the settings file (only under user://test_saves/m13_qa/ and
##          user://test_settings/m13_qa/).
## Saves: user://test_saves/m13_qa/restart; settings: user://test_settings/m13_qa/restart.cfg.
## Prints `QA_M13_RESTART …` lines. Exit 0 pass, 1 a check or step failed, 2 bad arguments, 3 timed out.

const Session := preload("res://tests/m13/qa_session_m13.gd")
const Driver := preload("res://tests/m13/qa_driver_m13.gd")
const SAVE_DIR := "user://test_saves/m13_qa/restart"
const SETTINGS := "user://test_settings/m13_qa/restart.cfg"
const TIMEOUT_SECONDS := 150.0
const TAG := "QA_M13_RESTART"
const QUEST := &"quest_slice_factors_books"
const NOBODY := "House Sable does not know who struck it."

var _phase: String = ""
var _s: Session = null
var _d: Driver = null
var _failures: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		if parts.size() == 2 and parts[0] == "phase":
			_phase = parts[1]
	if not ["save", "load", "clean"].has(_phase):
		printerr("%s usage: -- --phase=save|load|clean" % TAG)
		get_tree().quit(2)
		return
	get_tree().create_timer(TIMEOUT_SECONDS, true, false, true).timeout.connect(_on_timeout)
	if _phase == "clean":
		Driver.delete_dir(SAVE_DIR)
		if FileAccess.file_exists(SETTINGS):
			DirAccess.remove_absolute(SETTINGS)
		for folder: String in [Session.SETTINGS_DIR, Session.SAVE_ROOT]:
			if DirAccess.dir_exists_absolute(folder) and DirAccess.get_files_at(folder).is_empty() \
					and DirAccess.get_directories_at(folder).is_empty():
				DirAccess.remove_absolute(folder)
		print("%s phase=clean deleted %s and %s" % [TAG, ProjectSettings.globalize_path(SAVE_DIR),
				ProjectSettings.globalize_path(SETTINGS)])
		get_tree().quit(0)
		return
	_check(Audio.settings_path.is_empty(), "a fresh process starts with Audio's settings path empty")
	_check(not GameState.has_flag(&"flag_slice_active") and NightCycle.get_phase() == NightPhase.NIGHT
			and GameState.get_night() == 0, "a fresh process: no slice flag, the opening night")
	_s = Session.new()
	_d = await _s.start_title(self, SAVE_DIR, SETTINGS, _phase == "load")
	if _phase == "save":
		await _save_phase()
	else:
		await _load_phase()


func _save_phase() -> void:
	_check(not _s.title.can_continue(), "no save yet: Continue is not offered")
	var ok: bool = await _d.new_game(_s.title)
	ok = ok and await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks()
	if ok:
		var slip := await _d.inspect("InspectTallySlip")
		ok = not slip.is_empty() or _d.fail("the tally slip")
	ok = ok and await _d.hanne_tip()
	ok = ok and await _d.wait_until(func() -> bool: return NightCycle.get_seconds_left() <= 955, "some night spent")
	ok = ok and await _d.reach(Driver.DOCKS_BENCH, &"SavePoint")
	if ok:
		await _d.press(KEY_E)
		ok = await _d.wait_until(_d.save_menu().is_open, "the bench's save menu") and await _d.save_to_slot(1)
	if not ok:
		_finish(_d.error)
		return
	print("%s phase=save saved slot 1 at %s %s: night %d %s, %d s left, plan %s, flags %s, items %s, quest %s" % [TAG,
			_d.here(), _d.player().global_position, GameState.get_night(), NightCycle.get_phase(),
			NightCycle.get_seconds_left(), NightCycle.planned_operation(), GameState.to_save_data()["flags"],
			GameState.to_save_data()["items"], Quests.to_save_data()])
	_check(FileAccess.file_exists(SAVE_DIR.path_join("slot_1.json")), "slot_1.json written in the test folder")
	if not _failures.is_empty():
		_finish("")
		return
	await _quit_through_the_pause_menu()


## Closes the save menu, then quits through the pause menu: Esc, down to Quit, accept, up to confirm, accept.
func _quit_through_the_pause_menu() -> void:
	if not await _d.close_save_menu() or not await _d.open_pause():
		_finish(_d.error)
		return
	for i: int in 3:
		await _d.menu_down()
	await _d.menu_accept()
	await _d.menu_up()
	print("%s phase=save result=PASS (quitting through the pause menu)" % TAG)
	_d.dispose()
	_d.key(KEY_E, true)


func _load_phase() -> void:
	var title := _s.title
	_check(title.can_continue(), "the title offers Continue")
	_check(title.get_selected() == TitleScreen.Item.CONTINUE, "and selects it")
	print("%s phase=load Continue slot %d" % [TAG, title.get_continue_slot()])
	if not await _d.continue_game(title):
		_finish(_d.error)
		return
	print("%s phase=load continued at %s %s: night %d %s, %d s left (running %s), plan %s, flags %s, items %s, quest %s"
			% [TAG, _d.here(), _d.player().global_position, GameState.get_night(), NightCycle.get_phase(),
			NightCycle.get_seconds_left(), NightCycle.is_clock_running(), NightCycle.planned_operation(),
			GameState.to_save_data()["flags"], GameState.to_save_data()["items"], Quests.to_save_data()])
	_check(_d.here() == Driver.DOCKS and _d.player().global_position == Driver.DOCKS_BENCH, "at the quay bench")
	_check(GameState.get_night() == 1 and NightCycle.get_phase() == NightPhase.NIGHT and NightCycle.is_clock_running(),
			"night 1, at night, the clock running")
	_check(NightCycle.get_seconds_left() <= 955 and NightCycle.get_seconds_left() > 900, "the saved seconds left")
	_check(NightCycle.planned_operation() == Driver.OP_WAREHOUSE, "the warehouse planned")
	_check(Quests.status(QUEST) == &"active" and Quests.is_objective_done(QUEST, &"obj_slice_read_intel"),
			"the quest active with the packet read")
	for flag: StringName in [&"flag_slice_active", &"flag_slice_work_pending", &"flag_slice_found_hatch"]:
		_check(GameState.has_flag(flag), "flag %s" % flag)
	for item: StringName in [&"item_slice_contact_note", &"item_slice_tally_slip"]:
		_check(GameState.has_item(item), "item %s" % item)
	_check(_d.guards().size() == 2, "both quay guards standing")
	# Finish the night: sneak in by the hatch, eliminate quietly.
	var ok: bool = await _d.docks_to_hatch() and await _d.free_and_find() and await _d.meet_factor("eliminate")
	ok = ok and await _d.warehouse_to_hatch() and await _d.docks_to_hq() and await _d.sleep()
	if not ok:
		_finish(_d.error)
		return
	var lines := Array(_d.dawn_lines())
	print("%s phase=load dawn: %s" % [TAG, lines])
	var content := load(PoliticsContent.PATH) as PoliticsContent
	_check(Quests.approach(QUEST) == &"sneak" and Quests.outcome(QUEST) == &"eliminate", "sneak + eliminate recorded")
	_check("The Sable warehouse: Success" in lines, "the operation succeeded")
	_check(content.find_event(&"fe_slice_sable_prices_killer").report_text in lines, "Sable prices the killer")
	_check(NOBODY in lines, "the quiet attribution line")
	var rumour := ""
	for each: RumourData in content.rumours:
		if each.id == &"rm_slice_locked_door":
			rumour = each.text
	_check(not rumour.is_empty() and rumour in lines, "the locked-door rumour")
	for each: FamilyEventData in content.events:
		if String(each.id).begins_with("fe_demo_"):
			_check(not each.report_text in lines, "no demo event %s" % each.id)
	_check(_d.dawn_screen().get_report().autosave_error == OK, "the dawn autosave")
	if not await _d.close_report() or not await _d.wait_until(func() -> bool: return _d.end_card().is_open(), "the card"):
		_finish(_d.error)
		return
	_check(_d.end_card().get_title_text() == "The night is over", "the end card after the report")
	if not await _d.card_choose(false):
		_finish(_d.error)
		return
	await _d.physics_frames(4)
	_check(GameState.get_night() == 2 and NightCycle.get_phase() == NightPhase.DUSK, "dusk of night 2")
	_check(_d.present("EndNote"), "the end note on the desk")
	_finish("")


func _check(passed: bool, what: String) -> void:
	print("%s check %s: %s" % [TAG, "PASS" if passed else "FAIL", what])
	if not passed:
		_failures.append(what)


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


func _on_timeout() -> void:
	print("%s phase=%s result=FAIL (timed out after %d s)" % [TAG, _phase, int(TIMEOUT_SECONDS)])
	if _d != null:
		_d.dispose()
	get_tree().paused = false
	get_tree().quit(3)
