extends Node
## Screenshots of the M10 screens at 640×360, in a real window (headless can't render), in the real Main with
## the real autoloads and the demo recruit, and a check of each: the roster panel (candidate, recruited, after
## the turning), the recruitment flow (the recruit confirm, the disclosure, the answer with the cost, the
## result), the board's "Who goes" row with the recruit, the dawn report's roster line, and the debug menu's
## Roster page. Nothing is saved: NightCycle's autosave is replaced for the run and SaveManager points at
## `user://test_saves/m10_ui_capture/`, removed afterwards. The recruit's loyalty is set to 47 first, and no
## release screen may show that number (Q-17).
##
##   & $env:GODOT_BIN --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m10/ui_capture.tscn -- --capture=<absolute dir>
##
## Each shot is saved at 1× and ×3 (nearest). Prints `CAPTURE <path>` per shot, `CHECK <what> ok=<bool>` per
## check, then `CAPTURE_DONE`. Exit 0 done, 1 a shot or a check failed, 2 bad arguments.

const MAIN_SCENE := "res://core/main/main.tscn"
const SAVE_DIR := "user://test_saves/m10_ui_capture"
const RECRUIT := &"recruit_demo_recruit"
const LOYALTY := 47
const ZOOM := 3
const TIMEOUT_FRAMES := 600

var _dir: String = ""
var _failed: bool = false
var _main: Node
var _saved_dir: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_dir = arg.trim_prefix("--capture=")
	if _dir.is_empty() or not _dir.is_absolute_path():
		printerr("ui_capture: --capture=<absolute dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	_saved_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	NightCycle.autosave_call = func(_location: StringName, _spawn: StringName) -> Error: return OK
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	GameState.reset()
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	await _settled()
	var panel := _main.get_node_or_null(^"UI/RosterPanel") as RosterPanel
	var flow := _main.get_node_or_null(^"UI/RecruitmentFlow") as RecruitmentFlowScreen
	var board := _main.get_node_or_null(^"UI/OperationsBoard") as OperationsBoard
	var report := _main.get_node_or_null(^"UI/DawnReport") as DawnReportScreen
	if panel == null or flow == null or board == null or report == null:
		_fail("an M10 screen is missing from main.tscn")
		_finish()
		return
	# The opening night's dawn, then the HQ at dusk with the recruit a candidate.
	NightCycle.run_dawn(false)
	report.close()
	SceneRouter.go_to(NightCycle.HQ_LOCATION, NightCycle.HQ_SPAWN)
	await _settled()
	Headquarters.set_blood_reserve(40)
	Roster.debug_set_state(RECRUIT, RecruitState.CANDIDATE)
	Roster.debug_set_loyalty(RECRUIT, LOYALTY)

	EventBus.roster_requested.emit()
	await _shot("m10_roster_candidate.png")
	_check_words(panel, "roster candidate")
	panel.choose()
	await _shot("m10_flow_recruit_confirm.png")
	_check(flow.get_step() == RecruitmentFlowScreen.Step.RECRUIT_CONFIRM, "the recruit confirm opens")
	flow.select_choice(RecruitmentFlowScreen.RECRUIT)
	flow.choose()
	await _shot("m10_flow_recruited.png")
	_check(Roster.get_state(RECRUIT) == RecruitState.RECRUITED, "recruited through the flow")
	flow.close()
	await _shot("m10_roster_recruited.png")
	_check_words(panel, "roster recruited")
	panel.close()

	# The board: plan an assignment, then send the recruit.
	EventBus.operations_board_requested.emit()
	for id: StringName in board.get_note_ids():
		if not board.is_playable_note(id):
			board.select_note(id)
			board.choose()
			break
	board.choose_next_assignee()
	await _shot("m10_board_who_goes.png")
	_check(NightCycle.planned_assignee() == RECRUIT, "the recruit is planned to go")
	_check_words(board, "board who goes")
	board.choose_next_assignee()  # back to your contacts before the turning
	board.close()

	# Turning: disclosure, ask, the answer with the cost, the result.
	EventBus.roster_requested.emit()
	panel.choose()
	await _shot("m10_flow_disclosure.png")
	_check(flow.get_step() == RecruitmentFlowScreen.Step.DISCLOSURE
			and flow.get_text().contains(RecruitmentFlow.DISCLOSURE_TERMS), "the disclosure comes first")
	_check(not Roster.has_consent(RECRUIT), "no consent before the ask")
	flow.select_choice(RecruitmentFlowScreen.ASK)
	flow.choose()
	await _shot("m10_flow_agreed_cost.png")
	_check(flow.get_step() == RecruitmentFlowScreen.Step.CONSENTED and Roster.has_consent(RECRUIT),
			"they agree and consent is recorded")
	_check_words(flow, "flow agreed")
	flow.select_choice(RecruitmentFlowScreen.TURN)
	flow.choose()
	await _shot("m10_flow_turned.png")
	_check(Roster.get_state(RECRUIT) == RecruitState.TRANSITIONING and Headquarters.get_blood_reserve() == 10,
			"turned, 30 paid")
	flow.close()
	await _shot("m10_roster_recovering.png")
	_check_words(panel, "roster recovering")
	panel.close()

	# The dawn's roster line.
	NightCycle.begin_night()
	NightCycle.run_dawn(false)
	await _shot("m10_dawn_roster_line.png")
	print("  TEXT %s" % " | ".join(report.get_lines()))
	_check(report.get_lines().has("%s is still in the transition." % Roster.display_name(RECRUIT)),
			"the dawn report has the transition line")
	report.close()

	var debug := _main.get_node_or_null(^"UI/DebugMenu") as DebugMenu
	if debug != null and debug.open():
		debug.show_page(DebugMenu.Page.ROSTER)
		await _shot("m10_debug_roster.png")
		print("  TEXT %s" % " | ".join(debug.get_roster_section().get_lines()))
		debug.close()
	else:
		_fail("the debug menu didn't open")
	_finish()


func _finish() -> void:
	NightCycle.autosave_call = Callable()
	SaveManager.save_dir = _saved_dir
	if _main != null:
		_main.queue_free()
	GameState.reset()
	_remove_dir(SAVE_DIR)
	print("CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


## A release screen must be open and must not show the loyalty number.
func _check_words(screen: HqScreen, what: String) -> void:
	var texts := screen.get_texts()
	var leaked: PackedStringArray = []
	for text: String in texts:
		if text.contains(str(LOYALTY)):
			leaked.append(text)
	print("  TEXT %s" % " | ".join(texts))
	_check(screen.is_open() and leaked.is_empty(), "%s: open, no loyalty number %s" % [what, leaked])


func _check(ok: bool, what: String) -> void:
	print("CHECK %s ok=%s" % [what, ok])
	if not ok:
		_failed = true


func _remove_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		dir.remove(file_name)
	DirAccess.remove_absolute(path)


func _settled() -> void:
	for i: int in TIMEOUT_FRAMES:
		await get_tree().process_frame
		if SceneRouter.current_location() != null and not SceneRouter.is_transitioning():
			break
	await _frames(4)


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _fail(why: String) -> void:
	printerr("ui_capture: " + why)
	_failed = true


func _shot(file_name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = _dir.path_join(file_name)
	var big: Image = image.duplicate()
	big.resize(image.get_width() * ZOOM, image.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	var ok: bool = image.save_png(path) == OK
	ok = big.save_png(path.get_basename() + "_x%d.png" % ZOOM) == OK and ok
	if not ok:
		_fail("could not save %s" % path)
		return
	print("CAPTURE %s %dx%d" % [path, image.get_width(), image.get_height()])
