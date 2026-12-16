extends Node
## M8 lead (test tool, not game code): writes genuine version-2 (M7) saves by playing the unchanged M7 build
## with injected keys, before any M8 change. The files it wrote were copied to tests/m8/fixtures/m7_genuine_*
## (2026-11-02) and are the inputs of the 2 → 3 migration tests. Kept as their provenance; there is no need to
## run it again (once M8 changed the format, it writes version 3).
##
##   & $env:GODOT_BIN --headless --path . --scene res://tests/m8/fixtures/capture_m7_saves.tscn -- `
##       --case=complete|fail --save-dir=user://test_saves/m8_capture_m7_<case>
##
## Each case is a fresh game process:
## - complete: the demo quest completed by the Talk approach with the outcome `word_given`; saved to slot 2.
## - fail:     the demo quest started, then failed through the debug menu's Quests page; saved to slot 3.
## Both save at the study's save point (its autosave is written too). Slot 1 and an autosave with the quest
## mid-way come from tests/m7/qa_restart (its save phase). Exit 0 written, 1 a step failed, 2 bad arguments.

const Driver := preload("res://tests/m7/qa_driver_m7.gd")
const MAIN_SCENE := "res://core/main/main.tscn"

var _dir: String = ""
var _case: String = ""
var _main: Node = null
var _d: Driver = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		if parts.size() == 2 and parts[0] == "save-dir":
			_dir = parts[1]
		elif parts.size() == 2 and parts[0] == "case":
			_case = parts[1]
	if not ["complete", "fail"].has(_case) or not _dir.begins_with(Driver.TEST_ROOT) or _dir.length() <= Driver.TEST_ROOT.length():
		printerr("CAPTURE usage: -- --case=complete|fail --save-dir=%s<name>" % Driver.TEST_ROOT)
		get_tree().quit(2)
		return
	get_tree().create_timer(240.0, true, false, true).timeout.connect(func() -> void: _end("timed out"))
	SaveManager.save_dir = _dir
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_d = Driver.new(_main)
	var ok: bool = await _d.wait_settled() and await _d.start_quest()
	if _case == "complete":
		ok = ok and await _d.talk_to_settle() and await _d.settle(Driver.WORD)
		ok = ok and await _d.yard_to_street() and await _d.street_to_study()
		ok = ok and await _d.use_save_point() and await _d.save_to_slot(2)
	else:
		ok = ok and await _d.open_debug_quests() and await _d.press_debug(Driver.QUEST, "Fail")
		ok = ok and await _d.close_debug()
		ok = ok and await _d.use_save_point() and await _d.save_to_slot(3)
	print("CAPTURE case=%s quests %s" % [_case, JSON.stringify(Quests.to_save_data())])
	_end("" if ok else _d.error)


func _end(problem: String) -> void:
	print("CAPTURE result=%s %s" % ["PASS" if problem.is_empty() else "FAIL", problem])
	if _d != null:
		_d.dispose()
	get_tree().paused = false
	get_tree().quit(0 if problem.is_empty() else 1)
