extends GdUnitTestSuite
## QA M13, scenario 1 (the start): the real title (instanced under the suite with test paths set first, never the
## started scene), driven by keys and by gamepad buttons; New Game with the real content/story/new_game.tres into
## the real Main. Checks: New Game / Continue / Quit with Continue dimmed and skipped while there is no save; Quit;
## New Game at the HQ's `rest` spawn at dusk of night 1 with the slice flag, the clock full and stopped; no demo
## piece visible (the yard door, the demo recruit, demo operations or assignments on the board); the notebook's
## action tokens filled with the real key names for the keyboard, then the gamepad's button names once the pad is
## used. Saves: user://test_saves/m13_qa/start; settings: user://test_settings/m13_qa/start.cfg.

const Session := preload("res://tests/m13/qa_session_m13.gd")
const Driver := preload("res://tests/m13/qa_driver_m13.gd")
const SAVE_DIR := "user://test_saves/m13_qa/start"
const SETTINGS := "user://test_settings/m13_qa/start.cfg"
## M14 (plan E1): Shadow Step is gone; the dash key is Blood Veil, and the notebook names it.
## M14 plan 4C (G2): Blood Bolt, Predatory Grasp and Blood Frenzy are gone, and the notebook no longer teaches them.
const NOTEBOOK_ACTIONS: Array[StringName] = [&"interact", &"attack", &"dash", &"senses", &"feed", &"journal",
		&"pause"]

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_title(self, SAVE_DIR, SETTINGS)


func after_test() -> void:
	await _s.stop()


func test_title_offers_new_game_and_quit_without_saves_and_continue_is_skipped() -> void:
	var title := _s.title
	assert_array(Array(title.get_item_texts())).is_equal(["New Game", "Continue", "Quit"])
	assert_str(title.get_name_text()).is_equal("Blood & Sovereignty")
	assert_bool(title.can_continue()).is_false()
	assert_int(title.get_selected()).is_equal(TitleScreen.Item.NEW_GAME)
	var row := title.get_panel().get_node(^"Item1") as Label
	assert_object(row.get_theme_color(&"font_color")).is_equal(TitleScreen.STONE_3)
	await _d.menu_down()
	assert_int(title.get_selected()).override_failure_message("down skips Continue").is_equal(TitleScreen.Item.QUIT)
	await _d.menu_up(true)
	assert_int(title.get_selected()).is_equal(TitleScreen.Item.NEW_GAME)
	await _d.menu_down(true)
	await _d.menu_accept(true)
	assert_int(_s.quits).override_failure_message("Quit (gamepad A)").is_equal(1)
	assert_int(_s.mains_started).is_equal(0)
	print("QA_M13 title: %s, hint '%s', Continue dimmed, Quit chosen once" % [title.get_item_texts(), title.get_hint()])


func test_new_game_starts_at_the_hq_at_dusk_with_the_slice_and_no_demo_pieces() -> void:
	_ok(await _d.new_game(_s.title))
	assert_int(_s.mains_started).is_equal(1)
	assert_str(String(_d.here())).is_equal(String(Driver.HQ))
	assert_object(_d.player().global_position).is_equal(Driver.HQ_REST_FEET)
	assert_int(GameState.get_night()).is_equal(1)
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.DUSK))
	assert_bool(NightCycle.is_clock_running()).is_false()
	assert_int(NightCycle.get_seconds_left()).is_equal(NightCycle.NIGHT_SECONDS)
	assert_int(NightCycle.NIGHT_SECONDS).is_equal(960)
	assert_bool(GameState.has_flag(&"flag_slice_active")).is_true()
	# Demo pieces hidden; the slice's own present.
	for hidden: String in ["DoorToYard", "YardDoor", "Recruit", "Sleep", "EndNote", "Ida"]:
		assert_bool(_d.present(hidden)).override_failure_message("%s shows in the slice" % hidden).is_false()
	for shown: String in ["DoorToQuay", "QuayDoor", "ContactPacket", "Notebook", "OperationsBoard", "SavePoint",
			"RosterStation", "HanneHq"]:
		assert_bool(_d.present(shown)).override_failure_message("%s is missing" % shown).is_true()
	# M14 (G7): nothing to plan before the letter and Hanne's scene; then the board holds only the slice's operation.
	_ok(await _d.open_board())
	assert_array(_d.board().get_note_ids()).is_empty()
	_ok(await _d.close_screen(_d.board()))
	_ok(await _d.read_packet())
	assert_bool(_d.present("HanneHq")).override_failure_message("Hanne stays after her scene").is_false()
	_ok(await _d.open_board())
	var notes: Array[StringName] = _d.board().get_note_ids()
	print("QA_M13 new game: %s spawn %s, night %d, %s, clock %d s stopped; board %s"
			% [_d.here(), _d.player().global_position, GameState.get_night(), NightCycle.get_phase(),
			NightCycle.get_seconds_left(), notes])
	assert_array(notes).is_equal([Driver.OP_WAREHOUSE])
	_ok(await _d.close_screen(_d.board()))
	# Nothing saved by New Game itself.
	assert_array(Array(DirAccess.get_files_at(SAVE_DIR) if DirAccess.dir_exists_absolute(SAVE_DIR) else
			PackedStringArray())).is_empty()


func test_the_notebook_names_real_keys_then_gamepad_buttons() -> void:
	# M14 4C (G5): the notebook is a document, so it opens on the paper document page (DocumentReader), not the
	# inspect notice; E (or A) turns its pages and puts it down after the last.
	_ok(await _d.new_game(_s.title, true))
	_ok(await _d.approach("Notebook"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_reader().is_open, "the notebook", 2000))
	assert_bool(_d.notice().is_open()).is_false()
	var keyboard := PackedStringArray()
	for i: int in 12:
		if not _reader().is_open():
			break
		keyboard.append(_reader().get_page().get_page_text(_reader().get_page().get_page()))
		await _d.press(KEY_E)
	print("QA_M13 notebook (keyboard): %s" % [keyboard])
	assert_bool(_reader().is_open()).is_false()
	_assert_filled(keyboard, InputGlyphs.Device.KEYBOARD)
	assert_str(keyboard[0]).contains("[E] to look closer")
	# The gamepad: the stick nudges him back, A opens the notebook, every page shows the pad's names.
	_ok(await _d.approach("Notebook"))
	await _d.pad_tap_button(Driver.PAD_A)
	_ok(await _d.wait_until(_reader().is_open, "the notebook by A", 2000))
	var pad := PackedStringArray()
	for i: int in 12:
		if not _reader().is_open():
			break
		pad.append(_reader().get_page().get_page_text(_reader().get_page().get_page()))
		await _d.pad_tap_button(Driver.PAD_A)
	print("QA_M13 notebook (gamepad): %s" % [pad])
	assert_bool(_reader().is_open()).is_false()
	_assert_filled(pad, InputGlyphs.Device.JOYPAD)
	assert_str(pad[0]).contains("(A) to look closer")


func _reader() -> DocumentReader:
	return _d.main.get_node(^"UI/DocumentReader") as DocumentReader


## Every page read, in order, is the whole notebook with `device`'s keys filled in, and names every key it teaches.
func _assert_filled(pages: PackedStringArray, device: InputGlyphs.Device) -> void:
	var registry := load(ItemRegistry.PATH) as ItemRegistry
	var body: String = InputGlyphs.fill_action_tokens(registry.find(&"item_slice_notebook").body, device)
	var space := RegEx.create_from_string("\\s+")
	assert_str(space.sub(" ".join(pages), " ", true).strip_edges()).is_equal(space.sub(body, " ", true).strip_edges())
	var text := "\n".join(pages)
	assert_bool(text.contains("{")).override_failure_message("a token left as written: " + text).is_false()
	for action: StringName in NOTEBOOK_ACTIONS:
		var binding := InputGlyphs.binding_text(action, device)
		assert_str(binding).override_failure_message("%s has no binding" % action).is_not_empty()
		assert_str(text).override_failure_message("%s (%s) missing" % [action, binding]).contains(binding)


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
