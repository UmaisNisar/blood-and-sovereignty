extends Node
## QA M14 (test harness, not game code): one phase of the abilities' two-process restart test (plan §4A: no ability
## state is saved; since §4C, G2 and G3, Adrian has three abilities and no Blood, so nothing of them is saved at all). It plays from the real title **instanced under this harness** (never the started
## scene, so the title and Main never name or read the player's settings file) with injected keys
## (tests/m14/qa_session_m14.gd, qa_driver_m14.gd). run_restart_test.py runs the phases as separate processes:
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m14/qa_restart/restart_harness_m14.tscn -- --phase=save|load|clean
##
## - save:  a fresh process. New Game; the packet, the board, the quay door; Blood Veil (L) used; at the quay bench,
##          rest and save slot 1 (a file with no `vitals`); quit through the pause menu (a real process exit). (Until
##          §4C a Blood Bolt and a running Blood Frenzy gave the save an active effect and counting cooldowns; the Veil's
##          short cooldown has run out by the bench, so the save no longer checks for one.)
## - load:  a fresh process. The title's Continue: the quay bench, Health full, every cooldown ready, the bar with
##          the three abilities; then Blood Veil works at once.
## - clean: deletes the save folder and the settings file (only under user://test_saves/m14_qa/ and
##          user://test_settings/m14_qa/).
## Saves: user://test_saves/m14_qa/restart; settings: user://test_settings/m14_qa/restart.cfg.
## Prints `QA_M14_RESTART …` lines. Exit 0 pass, 1 a check or step failed, 2 bad arguments, 3 timed out.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/restart"
const SETTINGS := "user://test_settings/m14_qa/restart.cfg"
const TIMEOUT_SECONDS := 120.0
const TAG := "QA_M14_RESTART"
const ABILITIES: Array[StringName] = [&"blood_veil", &"enhanced_senses", &"feed"]
## Open quay floor below the bench, clear to the right.
const NEAR_BENCH := Vector2(540, 194)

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
		for folder: String in [Session.SETTINGS_DIR_M14, Session.SAVE_ROOT_M14]:
			if DirAccess.dir_exists_absolute(folder) and DirAccess.get_files_at(folder).is_empty() \
					and DirAccess.get_directories_at(folder).is_empty():
				DirAccess.remove_absolute(folder)
		print("%s phase=clean deleted %s and %s" % [TAG, ProjectSettings.globalize_path(SAVE_DIR),
				ProjectSettings.globalize_path(SETTINGS)])
		get_tree().quit(0)
		return
	_check(Audio.settings_path.is_empty(), "a fresh process starts with Audio's settings path empty")
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS, _phase == "load")
	if _phase == "save":
		await _save_phase()
	else:
		await _load_phase()


func _save_phase() -> void:
	_check(not _s.title.can_continue(), "no save yet: Continue is not offered")
	var ok: bool = await _d.new_game(_s.title)
	ok = ok and await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks()
	if ok:
		_d.player().place_at(NEAR_BENCH, Vector2i.RIGHT)
		await _d.physics_frames(4)
		await _d.press(Driver.KEY_VEIL)
		await _d.physics_frames(30)
	# At the bench, then rest.
	ok = ok and await _d.reach(Driver.DOCKS_BENCH, &"SavePoint")
	if ok:
		await _d.press(KEY_E)
		ok = await _d.wait_until(_d.save_menu().is_open, "the bench's save menu") and await _d.save_to_slot(1)
	if not ok:
		_finish(_d.error)
		return
	var cooling := _cooling()
	print("%s phase=save saved slot 1 at %s %s: Health %d, cooling %s" % [TAG, _d.here(),
			_d.player().global_position, _d.player().get_health().current, cooling])
	_check(FileAccess.file_exists(SAVE_DIR.path_join("slot_1.json")), "slot_1.json written in the test folder")
	var file: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_DIR.path_join("slot_1.json")))
	_check(file is Dictionary and not (file as Dictionary).has("vitals"), "the save has no vitals section (§4C, G3)")
	if not _failures.is_empty():
		_finish("")
		return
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
	if not await _d.continue_game(title):
		_finish(_d.error)
		return
	await _d.physics_frames(4)
	for id: StringName in ABILITIES:
		_check(_d.status_of(id) != null, "the %s status exists" % id)
	var cooling := _cooling()
	print("%s phase=load continued at %s %s: Health %d/%d, cooling %s" % [TAG, _d.here(),
			_d.player().global_position, _d.player().get_health().current, _d.player().get_health().maximum, cooling])
	_check(_d.here() == Driver.DOCKS and _d.player().global_position == Driver.DOCKS_BENCH, "at the quay bench")
	_check(cooling.is_empty(), "no cooldown carried")
	_check(_d.player().get_health().current == _d.player().get_health().maximum, "Health full")
	_check(_d.ability_bar().is_shown() and _d.ability_bar().get_slots().size() == 3, "the ability bar with three")
	_d.player().place_at(NEAR_BENCH, Vector2i.RIGHT)
	await _d.physics_frames(4)
	var from: Vector2 = _d.player().global_position
	await _d.press(Driver.KEY_VEIL)
	await _d.physics_frames(30)
	_check(_d.player().global_position.distance_to(from) > 40.0 and not _d.veil().is_ready(),
			"Blood Veil works at once after the load (moved, cooling down)")
	_finish("")


func _cooling() -> PackedStringArray:
	var cooling := PackedStringArray()
	for id: StringName in ABILITIES:
		var status := _d.status_of(id)
		if status != null and status.cooldown_left > 0.0:
			cooling.append("%s %.2f s" % [id, status.cooldown_left])
	return cooling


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
