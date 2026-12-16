extends Node
## QA M7 screenshots (QA harness, not game code). Boots the real main scene with SaveManager.save_dir set to
## user://test_saves/qa_m7_capture (deleted before and after), plays quest_demo_broken_seal with injected keys
## (tests/m7/qa_driver_m7.gd) and saves the 640×360 view at each beat: the quest start, the journal mid-quest,
## Senses off and on at the torn page, the evidence response, the later line of each approach, the journal
## with the quest completed, and the load menu with the genuine M6 saves. It also compares the interaction
## prompt's pixels with Senses off and fully on (the UI must not be dimmed) and prints QA_CAPTURE_UI_DIM.
##
## Run with a window (headless can't render):
##   & $env:GODOT_BIN --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m7/qa_capture.tscn [-- --out=<abs dir>]
## --out defaults to reports/m7/qa/screens. Each shot is saved at 1× and as a ×3 nearest-neighbour copy.
## Exit 0 every shot saved and the prompt undimmed, 1 otherwise.

const Driver := preload("res://tests/m7/qa_driver_m7.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const SAVE_DIR := "user://test_saves/qa_m7_capture"
const FIXTURES := "res://tests/m7/fixtures/"
const ZOOM: int = 3

var _out: String = ProjectSettings.globalize_path("res://reports/m7/qa/screens")
var _main: Node = null
var _d: Driver = null
var _failed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		if parts[0] == "out" and parts.size() > 1:
			_out = parts[1]
	DirAccess.make_dir_recursive_absolute(_out)
	Driver.delete_dir(SAVE_DIR)
	SaveManager.save_dir = SAVE_DIR
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_d = Driver.new(_main)
	await _run()
	if not _d.error.is_empty():
		_failed = true
		printerr("QA_CAPTURE step failed: ", _d.error)
	_d.dispose()
	get_tree().paused = false
	Driver.delete_dir(SAVE_DIR)
	print("QA_CAPTURE_%s %s" % ["FAILED" if _failed else "DONE", _out])
	get_tree().quit(1 if _failed else 0)


func _run() -> void:
	if not await _d.wait_settled() or not await _d.street_to_study():
		return
	# The quest start: the letter's second page, then the journal.
	_d.player().place_at(Vector2(252, 172), Vector2i.UP)
	if not await _d.await_target(&"InspectLetter"):
		return
	await _d.press(KEY_E)
	await _d.press(KEY_E)
	await _shot("01_quest_start_letter_notice")
	while _d.notice().is_open():
		await _d.press(KEY_E)
	if not await _d.open_journal():
		return
	await _shot("02_journal_quest_started")
	await _d.close_journal()

	# The UI isn't dimmed: the prompt at the letter, Senses off and fully on.
	await _d.physics_frames(4)
	var off_image: Image = await _grab()
	await _d.press(Driver.KEY_SENSES)
	if not await _d.senses_settled(1.0):
		return
	var on_image: Image = await _grab()
	_compare_prompt(off_image, on_image)
	await _d.press(Driver.KEY_SENSES)
	await _d.senses_settled(0.0)

	# The torn page, Senses off and on.
	# Beside the page, not on it: a character's body hides the rim (EnhancedSenses), and would hide the page.
	_d.player().place_at(Vector2(184, 124), Vector2i.RIGHT)
	await _d.physics_frames(6)
	print("QA_CAPTURE page target with Senses off: '%s'" % _d.target_name())
	await _shot("03_torn_page_senses_off")
	await _d.press(Driver.KEY_SENSES)
	if not await _d.senses_settled(1.0) or not await _d.await_target(&"InspectPage"):
		return
	await _shot("04_torn_page_senses_on")
	if not await _d.find_page():
		return
	if not await _d.study_to_street() or not await _d.find_notebook() or not await _d.street_to_yard():
		return
	if not await _d.talk_to(&"Lamplighter") or not await _d.choose_text(Driver.EMPATHETIC) \
			or not await _d.finish_conversation():
		return
	if not await _d.talk_to(&"Ferryman") or not await _d.choose_text(Driver.ASK) or not await _d.finish_conversation():
		return
	if (await _d.listen(&"Lamplighter")).is_empty() or not await _d.finish_conversation():
		return
	await _d.frames(2)
	if not await _d.open_journal():
		return
	await _shot("05_journal_mid_quest")
	await _d.close_journal()

	# The evidence response, selected.
	if not await _d.talk_to(&"Ferryman"):
		return
	var index: int = Array(_d.box().get_response_texts()).find(Driver.EVIDENCE)
	if index < 0:
		_d.fail("no evidence response")
		return
	for i: int in index:
		await _d.press(KEY_S)
	await _shot("06_evidence_response_in_dialogue")
	await _d.press_and_settle(KEY_E)
	if not await _d.to_choice_or_end() or not await _d.settle(Driver.WARN):
		return
	await _later_line_shot(Driver.AFTER_INVESTIGATE, "07_later_line_investigate")
	await _d.frames(2)
	if not await _d.open_journal():
		return
	await _shot("08_journal_quest_completed")
	await _d.close_journal()

	# The Talk approach from a new game, for its later line.
	GameState.reset()
	Quests.reset()
	if not await _d.yard_to_street() or not await _d.start_quest() or not await _d.talk_to_settle() \
			or not await _d.settle(Driver.WORD):
		return
	await _later_line_shot(Driver.AFTER_TALK, "09_later_line_talk")

	# The load menu with the genuine M6 saves.
	Driver.delete_dir(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var placed: Dictionary[String, String] = {"autosave.json": "m6_genuine_restart_autosave.json",
			"slot_1.json": "m6_genuine_restart_slot_1.json", "slot_2.json": "m6_genuine_rich_slot_2.json"}
	for file_name: String in placed:
		Driver.write_bytes(SAVE_DIR.path_join(file_name), FileAccess.get_file_as_bytes(FIXTURES + placed[file_name]))
	await _d.frames(2)
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	await _d.select_row(_d.load_menu(), 2)
	await _shot("10_load_menu_migrated_m6_saves")
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_ESCAPE)


func _later_line_shot(line: String, shot_name: String) -> void:
	if not await _d.face_npc(&"Ferryman"):
		return
	await _d.press(KEY_E)
	for i: int in 20:
		if not _d.box().is_open():
			_d.fail("the later line '%s' never showed" % line)
			return
		if _d.box().is_line_complete() and _d.box().get_text() == line:
			await _shot(shot_name)
			break
		await _d.press_and_settle(KEY_E)
	await _d.finish_conversation()


## The prompt's rectangle must be pixel-identical with Senses off and fully on.
func _compare_prompt(off_image: Image, on_image: Image) -> void:
	var prompt: Control = _d.prompt()
	var rect := Rect2i(prompt.get_global_rect()).intersection(Rect2i(Vector2i.ZERO, off_image.get_size()))
	var differing: int = 0
	var opaque: int = 0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if off_image.get_pixel(x, y) != on_image.get_pixel(x, y):
				differing += 1
			opaque += 1
	var world_changed: bool = off_image.get_pixel(20, 300) != on_image.get_pixel(20, 300)
	print("QA_CAPTURE_UI_DIM prompt '%s' rect %s: %d of %d pixels differ; a world pixel changed: %s" % [
			_d.prompt().get_text(), rect, differing, opaque, world_changed])
	off_image.save_png(_out.path_join("11_prompt_at_letter_senses_off.png"))
	on_image.save_png(_out.path_join("12_prompt_at_letter_senses_on.png"))
	if rect.size == Vector2i.ZERO or not _d.prompt().visible or not world_changed:
		print("QA_CAPTURE_UI_DIM inconclusive (no prompt, or the world did not change)")
		_failed = true
	elif differing > 0:
		print("QA_CAPTURE_UI_DIM FAILED: the prompt is drawn differently under Senses")
		_failed = true


func _grab() -> Image:
	await _d.frames(3)
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _shot(shot_name: String) -> void:
	var image: Image = await _grab()
	var ok: bool = image.save_png(_out.path_join(shot_name + ".png")) == OK
	var big: Image = image.duplicate() as Image
	big.resize(image.get_width() * ZOOM, image.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	ok = big.save_png(_out.path_join("%s_x%d.png" % [shot_name, ZOOM])) == OK and ok
	print("QA_CAPTURE %s %dx%d %s" % [shot_name, image.get_width(), image.get_height(), "saved" if ok else "FAILED"])
	if not ok:
		_failed = true
