extends Node
## QA M12 (test harness, not game code): one phase of the two-process restart test of the audio settings (M12 plan
## G5). It boots the real core/main/main.tscn **instanced under this harness** (never the started scene) and plays
## it with injected keys (tests/m12/qa_driver_m12.gd). run_restart_test.py runs the phases as separate processes.
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m12/qa_restart/restart_harness_m12.tscn -- `
##       --phase=set|check|clean --settings=user://test_settings/qa_m12_restart/audio.cfg `
##       --save-dir=user://test_saves/qa_m12_restart
##
## - set:   needs no settings file yet. A fresh process starts with Audio's path empty; the harness sets the test
##          path, boots Main and checks Main kept it; then Esc → Audio and, with real presses, Master 60%, Music 50%,
##          Ambience 80%, Effects 30%, Mute on (each checked on the AudioServer at once); Back writes the file;
##          then quits through the pause menu (Quit, confirm).
## - check: a fresh process. Audio's path is empty and the buses are at the defaults; Main booted by the harness
##          with the path empty leaves it empty (the real-game rule: only a Main that is the started scene sets the
##          real path). Then the harness sets the test path and loads it: the volumes, Mute and the AudioServer
##          buses match what the set phase chose; the audio screen shows them; closing it unchanged rewrites
##          nothing (the file's text is the same).
## - clean: deletes the test settings folder and the save folder (only under user://test_settings/ and
##          user://test_saves/).
## Prints `QA_M12_RESTART …` lines. Exit 0 pass, 1 a check or step failed, 2 bad arguments, 3 timed out.

const Driver := preload("res://tests/m12/qa_driver_m12.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const SETTINGS_ROOT := "user://test_settings/qa_m12_restart/"
const TIMEOUT_SECONDS := 90.0
const TAG := "QA_M12_RESTART"
## What the set phase chooses (and the check phase expects).
const CHOSEN: Dictionary[StringName, float] = {
	AudioIds.MASTER: 0.6, AudioIds.MUSIC: 0.5, AudioIds.AMBIENCE: 0.8, AudioIds.SFX: 0.3}
## The rows in AudioSettingsScreen.ROWS order: the four volumes, then (M14) Text sounds (on by default), Mute (on), Hints
## (on by default).
const SHOWN: Array[String] = ["60%", "50%", "80%", "30%", "On", "On", "On"]

var _phase: String = ""
var _settings: String = ""
var _dir: String = ""
var _main: Node = null
var _d: Driver = null
var _failures: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2:
			continue
		match parts[0]:
			"phase":
				_phase = parts[1]
			"settings":
				_settings = parts[1]
			"save-dir":
				_dir = parts[1]
	if not ["set", "check", "clean"].has(_phase) or not _settings.begins_with(SETTINGS_ROOT) \
			or _settings.get_extension() != "cfg" or not _dir.begins_with(Driver.TEST_ROOT) \
			or _dir.length() <= Driver.TEST_ROOT.length():
		printerr("%s usage: -- --phase=set|check|clean --settings=%s<file>.cfg --save-dir=%s<name>"
				% [TAG, SETTINGS_ROOT, Driver.TEST_ROOT])
		get_tree().quit(2)
		return
	get_tree().create_timer(TIMEOUT_SECONDS, true, false, true).timeout.connect(_on_timeout)
	if _phase == "clean":
		_delete_settings_folder()
		Driver.delete_dir(_dir)
		print("%s phase=clean deleted %s and %s" % [TAG, ProjectSettings.globalize_path(SETTINGS_ROOT),
				ProjectSettings.globalize_path(_dir)])
		get_tree().quit(0)
		return
	SaveManager.save_dir = _dir
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_check(Audio.settings_path.is_empty(), "a fresh process starts with Audio's settings path empty")
	_check(_buses_are(AudioSettings.DEFAULT_VOLUMES, false), "a fresh process starts with the default buses")
	if _phase == "set":
		await _set_phase()
	else:
		await _check_phase()


func _set_phase() -> void:
	if FileAccess.file_exists(_settings):
		_finish("the test settings file exists; run --phase=clean first")
		return
	Audio.settings_path = _settings
	if not await _boot():
		return
	_check(Audio.settings_path == _settings, "Main kept the harness's test path (%s)" % Audio.settings_path)
	var ok: bool = await _d.open_pause() and await _d.open_audio_from_pause()
	ok = ok and await _lower(0, AudioIds.MASTER, 4) and await _lower(1, AudioIds.MUSIC, 3)
	ok = ok and await _lower(2, AudioIds.AMBIENCE, 2) and await _lower(3, AudioIds.SFX, 7)
	# M14 added "Text sounds" before Mute (and Hints after it): find Mute's row rather than count it.
	ok = ok and await _d.audio_to_row(AudioSettingsScreen.ROWS.find(AudioSettingsScreen.MUTE))
	if not ok:
		_finish(_d.error)
		return
	await _d.menu_accept()
	_check(Audio.is_muted() and _buses_are(CHOSEN, true), "Mute on: the AudioServer's Master is muted at once")
	_check(Array(_d.audio_screen().get_value_texts()) == SHOWN, "the screen shows %s" % [_d.audio_screen().get_value_texts()])
	_check(not FileAccess.file_exists(_settings), "nothing written while the screen is open")
	await _d.menu_back()
	_check(not _d.audio_screen().is_open() and _d.pause_menu().is_open(), "Back returned to the pause menu")
	_check(FileAccess.file_exists(_settings), "closing wrote the test settings file")
	print("%s phase=set wrote %s: %s" % [TAG, ProjectSettings.globalize_path(_settings),
			FileAccess.get_file_as_string(_settings).replace("\n", " ")])
	if not _failures.is_empty():
		_finish("")
		return
	# Quit through the pause menu: Audio → Quit, confirm (the question opens on Cancel), Quit.
	await _d.menu_down()
	await _d.menu_accept()
	await _d.menu_up()
	print("%s phase=set result=PASS (quitting through the pause menu)" % TAG)
	_d.key(KEY_E, true)


func _check_phase() -> void:
	if not FileAccess.file_exists(_settings):
		_finish("no test settings file; the set phase did not write it")
		return
	if not await _boot():
		return
	_check(Audio.settings_path.is_empty(), "a harness-instanced Main left the path empty (it never set one itself)")
	_check(_buses_are(AudioSettings.DEFAULT_VOLUMES, false), "and the buses stayed at the defaults (nothing was read)")
	Audio.settings_path = _settings
	var text_before: String = FileAccess.get_file_as_string(_settings)
	var error: Error = Audio.load_settings()
	_check(error == OK and Audio.settings_problem().is_empty(), "the test file loads cleanly (%s, '%s')"
			% [error_string(error), Audio.settings_problem()])
	var volumes: Array[String] = []
	for bus: StringName in AudioIds.BUSES:
		volumes.append("%s %.2f %s" % [bus, Audio.get_volume(bus), Driver.bus_state(bus)])
	print("%s phase=check loaded: %s, muted %s" % [TAG, ", ".join(volumes), Audio.is_muted()])
	for bus: StringName in CHOSEN:
		_check(absf(Audio.get_volume(bus) - CHOSEN[bus]) < 0.001, "%s is %.2f after the restart" % [bus, CHOSEN[bus]])
	_check(Audio.is_muted(), "Mute is on after the restart")
	_check(_buses_are(CHOSEN, true), "the AudioServer buses match the file")
	var ok: bool = await _d.open_pause() and await _d.open_audio_from_pause()
	if not ok:
		_finish(_d.error)
		return
	_check(Array(_d.audio_screen().get_value_texts()) == SHOWN, "the screen shows %s" % [_d.audio_screen().get_value_texts()])
	await _d.menu_back()
	await _d.menu_back()
	_check(FileAccess.get_file_as_string(_settings) == text_before, "closing the screen unchanged rewrote nothing")
	_finish("")


func _boot() -> bool:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_d = Driver.new(_main)
	if not await _d.wait_settled():
		_finish(_d.error)
		return false
	return true


## On the open audio screen: row `row`, then `steps` presses left, each checked on the AudioServer at once.
func _lower(row: int, bus: StringName, steps: int) -> bool:
	if not await _d.audio_to_row(row):
		return false
	for i: int in steps:
		var want: float = snappedf(Audio.get_volume(bus) - 0.1, 0.1)
		await _d.menu_left()
		if not Driver.bus_matches(bus, want, Audio.is_muted()):
			return _d.fail("%s: the AudioServer shows %s after a step to %.1f" % [bus, Driver.bus_state(bus), want])
	_check(absf(Audio.get_volume(bus) - CHOSEN[bus]) < 0.001, "%s set to %.1f with real presses" % [bus, CHOSEN[bus]])
	return true


## Deletes the files in SETTINGS_ROOT (only that folder, only under user://test_settings/), then the folder.
func _delete_settings_folder() -> void:
	var access := DirAccess.open(SETTINGS_ROOT)
	if access == null:
		return
	for file_name: String in access.get_files():
		access.remove(file_name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_ROOT))


func _buses_are(volumes: Dictionary, muted: bool) -> bool:
	for bus: StringName in AudioIds.BUSES:
		if not Driver.bus_matches(bus, float(volumes.get(bus, 1.0)), muted):
			return false
	return true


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


func _on_timeout() -> void:
	print("%s phase=%s result=FAIL (timed out after %d s)" % [TAG, _phase, int(TIMEOUT_SECONDS)])
	if _d != null:
		_d.dispose()
	get_tree().paused = false
	get_tree().quit(3)
