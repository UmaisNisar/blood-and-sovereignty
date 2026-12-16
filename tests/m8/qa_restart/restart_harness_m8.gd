extends Node
## QA M8 (test harness, not game code): one phase of the two-process restart test (save version 3 in M8; 4 since
## M9 added the HQ and night sections; 7 since M14, which removed Adrian's Blood and the Blood Bolt (plan §4C, G2
## and G3), so this test no longer spends or checks Blood). It sets SaveManager.save_dir, boots the real core/main/main.tscn and plays it with injected keys
## (tests/m8/qa_driver_m8.gd). run_restart_test.py runs the phases as separate processes.
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m8/qa_restart/restart_harness_m8.tscn -- `
##       --phase=save|load|clean --save-dir=user://test_saves/qa_m8_restart
##
## - save:  needs an empty folder. Reads the study letter (the M7 quest starts), walks to the arena and back to
##          the study, rests at its save point, saves to slot 1 and quits through the pause menu's Quit and its
##          confirmation.
## - load:  a fresh process. Loads slot 1 through Pause > Load, checks the file's save_version (4 since M9, 5 since
##          M10, 6 since M11, 7 since M14) and that it has no `vitals`, full Health, game_state and quests against
##          the file, the study's rest spawn; then walks to the arena and defeats a brawler with swings, printing
##          frame times over the fight.
## - clean: deletes the folder (only under user://test_saves/).
## Prints `QA_M8_RESTART …` lines. Exit 0 pass, 1 a check or step failed, 2 bad arguments, 3 timed out.

const Driver := preload("res://tests/m8/qa_driver_m8.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const TIMEOUT_SECONDS := 150.0
const TAG := "QA_M8_RESTART"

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
	var ok: bool = await _d.wait_settled() and await _d.start_quest()
	ok = ok and await _d.study_to_street() and await _d.street_to_arena()
	if not ok:
		_finish(_d.error)
		return
	_d.player().place_at(Driver.ARENA_ENTRY, Vector2i.UP)
	ok = await _d.arena_to_yard() and await _d.yard_to_street() and await _d.street_to_study()
	ok = ok and await _d.use_save_point() and await _d.save_to_slot(1)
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
	_check(_d.here() == Driver.STREET and Quests.to_save_data().is_empty(),
			"a fresh process starts in the street with no quests")
	var file: Dictionary = _read_json(_dir.path_join("slot_1.json"))
	_check(int(file.get("save_version", 0)) == 7, "the file is version 7 (%s)" % file.get("save_version"))
	_check(not file.has("vitals"), "the file has no vitals section (M14)")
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
	_check(_d.health().current == _d.health().maximum, "Health is full (%d)" % _d.health().current)
	_check(JSON.parse_string(JSON.stringify(GameState.to_save_data())) == file.get("game_state"),
			"game_state equals the file's")
	_check(JSON.parse_string(JSON.stringify(Quests.to_save_data())) == file.get("quests"), "quests equals the file's")
	_check(Quests.status(Driver.QUEST) == &"active" and GameState.has_item(Driver.LETTER), "the M7 quest is active")
	_check(_d.here() == Driver.STUDY and _d.player().global_position == Driver.REST_FEET,
			"the player stands at the study's rest spawn (%s %s)" % [_d.here(), _d.player().global_position])
	_check(_d.hud().get_health_fill_width() == Hud.BAR_SIZE.x, "the HUD shows full Health (%d)" % _d.hud().get_health_fill_width())
	await _fight()
	_finish("")


## In the arena: swings at the east brawler in its punish windows until it is defeated, with frame times over the
## fight. (Until M14 a Blood Bolt opened the fight; with no bolt the brawler gets more openings, 16, not 12.)
func _fight() -> void:
	if not (await _d.study_to_street() and await _d.street_to_arena()):
		_check(false, "reached the arena: %s" % _d.error)
		return
	var far: Enemy = _d.enemy("Brawler2")
	_d.player().place_at(far.global_position + Vector2(-100, 0), Vector2i.RIGHT)
	var worst: Array[float] = [0.0, 0.0]
	var totals: Array[float] = [0.0, 0.0, 0.0]
	var sample := func() -> void:
		var process: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var physics: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		worst[0] = maxf(worst[0], process)
		worst[1] = maxf(worst[1], physics)
		totals[0] += process
		totals[1] += physics
		totals[2] += 1.0
	get_tree().process_frame.connect(sample)
	for i: int in 16:
		if far.is_defeated():
			break
		await _d.wait_until(func() -> bool: return far.get_state() in [EnemyBrain.State.RECOVER,
				EnemyBrain.State.STAGGERED, EnemyBrain.State.HURT] or far.is_defeated(), "an opening", 6000)
		_d.player().place_at(far.global_position + Vector2(-14, 0), Vector2i.RIGHT)
		await _d.tap(Driver.KEY_ATTACK)
		await _d.wait_until(func() -> bool: return not _d.melee().combo.is_swinging(), "the swing", 2000)
	get_tree().process_frame.disconnect(sample)
	_check(far.is_defeated(), "the brawler was defeated after the load (Health %d)" % far.get_health().current)
	print("%s phase=load fight frames %d: process avg %.3f ms max %.3f ms; physics avg %.3f ms max %.3f ms" % [TAG,
			int(totals[2]), totals[0] / maxf(1.0, totals[2]), worst[0], totals[1] / maxf(1.0, totals[2]), worst[1]])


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
