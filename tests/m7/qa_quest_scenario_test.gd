extends GdUnitTestSuite
## QA M7: the greybox quest quest_demo_broken_seal in the real game (core/main/main.tscn with the real
## SceneRouter, locations, player, Inspectables, NPCs, dialogue box, Enhanced Senses, journal and debug
## menu), played with injected key events through tests/m7/qa_driver_m7.gd (E interact, WASD, Q senses,
## J journal, Esc pause/cancel, F1 debug). Story state changes only through what the player does, except
## where a test says it uses the debug menu (pressed with Enter on a focused button).
## Saves go to user://test_saves/qa_m7_scenario (never user://saves), deleted around every test. GameState
## and Quests are reset, and pointed at the real registries, around every test. Fades are 0 s.

const Driver := preload("res://tests/m7/qa_driver_m7.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const SAVE_DIR := "user://test_saves/qa_m7_scenario"
const STUDY := &"loc_demo_study"
const STREET := &"loc_demo_street"
const YARD := &"loc_demo_yard"
const NPC_LAYER := 1 << 2
const TITLE := "The Broken Seal"
const SUMMARY := "Someone opened the letter in the study before Adrian did. Find out who."
const OBJ_TEXT_WITNESS := "Find someone who saw the study door tonight."
const OBJ_TEXT_EVIDENCE := "Find what was left behind, and put it to its owner."
const OBJ_TEXT_SETTLE := "Settle it with whoever opened the letter."
const LETTER_NAME := "Letter with a broken seal"
const LETTER_TEXT := "Folded once and left face down in the study. The seal was broken before Adrian found it."
const LAMPLIGHTER_INVESTIGATIVE := "The letter's seal was broken before I got there. Who else comes by at night?"
const M5_FERRYMAN_OPENING := "The lamplighter says you wanted me. I don't ask why, and I don't wait."

var _main: Node = null
var _d: Driver = null
var _saved_registry: LocationRegistry
var _saved_fades: Array[float] = []
var _saved_dir: String = ""
var _saved_consequences: ConsequenceRegistry
var _saved_quests: QuestRegistry
var _saved_quests_path: String = ""


func before_test() -> void:
	_saved_consequences = GameState.consequence_registry
	_saved_quests = Quests.registry
	_saved_quests_path = Quests.registry_path
	GameState.consequence_registry = null  # the real registry, loaded from its PATH
	Quests.registry = null
	Quests.registry_path = QuestRegistry.PATH
	GameState.reset()
	Quests.reset()
	Driver.delete_dir(SAVE_DIR)
	_saved_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_saved_registry = SceneRouter.registry
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.registry = load(REGISTRY_PATH) as LocationRegistry
	_set_fades(0.0)
	await _start_main()


func after_test() -> void:
	await _stop_main()
	get_tree().paused = false
	SceneRouter.registry = _saved_registry
	SceneRouter.fade_out_seconds = _saved_fades[0]
	SceneRouter.fade_in_seconds = _saved_fades[1]
	SceneRouter.first_fade_in_seconds = _saved_fades[2]
	Driver.delete_dir(SAVE_DIR)
	SaveManager.save_dir = _saved_dir
	GameState.reset()
	Quests.reset()
	GameState.consequence_registry = _saved_consequences
	Quests.registry = _saved_quests
	Quests.registry_path = _saved_quests_path


# --- Start ------------------------------------------------------------------------------------------------

func test_reading_the_study_letter_starts_the_quest_and_the_journal_shows_it_in_words() -> void:
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("inactive")
	_ok(await _d.start_quest())
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")
	assert_bool(GameState.has_item(Driver.LETTER)).is_true()
	assert_bool(GameState.has_flag(Driver.LETTER_FLAG)).is_true()
	assert_dict(_d.quest_record()).is_equal({"status": "active", "objectives": [], "approach": "", "outcome": ""})

	_ok(await _d.open_journal())
	assert_bool(get_tree().paused).is_true()
	assert_array(Array(_d.journal().get_quest_texts())).is_equal(["Active", ">", TITLE])
	# Active with no route recorded: both routes' open objectives are listed as the player's options, unmarked
	# by route, and the not-done mark is a visible "[-]".
	# M14 (plan E2): the next step is named ("Next: …", the first open required objective), and the items held are
	# on the Pocket tab instead of under the objectives.
	# M14 §4B F7 (the notebook): the quest's context comes after its objectives.
	assert_array(Array(_d.journal().get_detail_texts())).is_equal([TITLE, "Active",
			"Next: " + OBJ_TEXT_WITNESS, "Objectives", "[-] " + OBJ_TEXT_WITNESS, "[-] " + OBJ_TEXT_EVIDENCE,
			"[-] " + OBJ_TEXT_SETTLE, SUMMARY])
	_assert_no_numbers()
	# Paused: holding right moves the journal to its next tab (M14: Notes), never the player.
	var feet := _d.player().global_position
	await _d.hold(KEY_D, 20)
	assert_vector(_d.player().global_position).is_equal(feet)
	assert_str(String(_d.journal().get_tab())).is_equal("notes")
	await _d.hold(KEY_D, 20)
	assert_str(String(_d.journal().get_tab())).is_equal("pocket")
	assert_array(_d.journal().get_listed()).is_equal([Driver.LETTER])
	assert_array(Array(_d.journal().get_detail_texts())).contains([LETTER_NAME, LETTER_TEXT])
	_assert_no_numbers()
	_ok(await _d.close_journal())
	assert_bool(get_tree().paused).is_false()
	assert_bool(_d.player().is_input_enabled()).is_true()


# --- Talk -------------------------------------------------------------------------------------------------

func test_the_talk_approach_from_start_to_finish_in_the_real_game() -> void:
	_ok(await _d.start_quest())
	_ok(await _d.study_to_street())
	_ok(await _d.street_to_yard())
	_assert_ferryman(false)
	_ok(await _d.talk_to(&"Lamplighter"))
	_ok(await _d.choose_text(Driver.EMPATHETIC))
	_ok(await _d.finish_conversation())
	_assert_ferryman(true)

	_ok(await _d.talk_to(&"Ferryman"))
	assert_array(Array(_d.box().get_response_texts())).is_equal([Driver.DIPLOMATIC, Driver.SARCASTIC, Driver.ASK])
	_ok(await _d.choose_text(Driver.ASK))
	assert_bool(GameState.has_flag(Driver.DEFLECTED)).is_true()
	_ok(await _d.finish_conversation())

	var witness := await _d.listen(&"Lamplighter")
	assert_str(_d.error).is_empty()
	assert_str(witness[0] if not witness.is_empty() else "").is_equal(Driver.WITNESS_FIRST)
	assert_bool(GameState.has_flag(Driver.TOLD)).is_true()
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_WITNESS)).is_true()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")

	_ok(await _d.talk_to(&"Ferryman"))
	assert_array(Array(_d.box().get_response_texts())).is_equal([Driver.DIPLOMATIC, Driver.SARCASTIC,
			Driver.TESTIMONY])
	_ok(await _d.choose_text(Driver.TESTIMONY))
	# The convergence beat: the approach is recorded, the quest is still active until the settle choice.
	assert_array(Array(_d.box().get_response_texts())).is_equal([Driver.WORD, Driver.WARN])
	assert_str(String(Quests.approach(Driver.QUEST))).is_equal("talk")
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("active")
	_ok(await _d.settle(Driver.WORD))

	assert_dict(_d.quest_record()).is_equal({"status": "completed",
			"objectives": ["obj_demo_settle", "obj_demo_witness"], "approach": "talk", "outcome": "word_given"})
	assert_bool(GameState.has_choice(Driver.THREAT_TAG)).is_false()
	assert_bool(GameState.has_item(Driver.NOTEBOOK) or GameState.has_item(Driver.PAGE)).is_false()
	assert_array(Array(await _d.listen(&"Ferryman"))).is_equal([Driver.AFTER_TALK, Driver.AFTER_WORD])

	_ok(await _d.open_journal())
	assert_array(Array(_d.journal().get_quest_texts())).is_equal(["Completed", ">", TITLE])
	var details := _d.journal().get_detail_texts()
	# The Investigate route's objective isn't listed: the two done objectives are the whole list (M14: the items
	# held are on the Pocket tab, and a completed quest has no next step).
	assert_array(Array(details)).is_equal([TITLE, "Completed", "Objectives",
			"[x] " + OBJ_TEXT_WITNESS, "[x] " + OBJ_TEXT_SETTLE, SUMMARY])
	_assert_no_numbers()
	_ok(await _d.close_journal())


# --- Investigate ------------------------------------------------------------------------------------------

func test_the_investigate_approach_from_start_to_finish_in_the_real_game() -> void:
	_ok(await _d.start_quest())
	# Senses off: the torn page is neither drawn nor a target, and E there does nothing.
	_d.player().place_at(Driver.PAGE_FEET, Vector2i.UP)
	await _d.physics_frames(6)
	assert_bool(_d.senses().is_active()).is_false()
	assert_bool(_d.page_node().is_visible_in_tree()).is_false()
	assert_str(_d.target_name()).is_equal("")
	assert_bool(_d.prompt().visible).is_false()
	await _d.press(KEY_E)
	assert_bool(_d.notice().is_open()).is_false()
	assert_bool(GameState.has_item(Driver.PAGE)).is_false()

	# Senses on (Q): it is drawn, it becomes the target, and inspecting it gives the torn page.
	await _d.press(Driver.KEY_SENSES)
	assert_bool(_d.senses().is_active()).is_true()
	assert_bool(_d.page_node().is_visible_in_tree()).is_true()
	_ok(await _d.await_target(&"InspectPage"))
	assert_str(_d.prompt().get_text()).is_equal("[E] Inspect")
	_ok(await _d.find_page())
	assert_bool(GameState.has_item(Driver.PAGE)).is_true()
	# Off again: the page is gone and so is the target.
	await _d.press(Driver.KEY_SENSES)
	await _d.physics_frames(4)
	assert_bool(_d.page_node().is_visible_in_tree()).is_false()
	assert_str(_d.target_name()).is_equal("")

	# Only the page and the letter: the Ferryman offers no evidence response.
	_ok(await _d.study_to_street())
	_ok(await _d.street_to_yard())
	_ok(await _d.talk_to(&"Lamplighter"))
	_ok(await _d.choose_text(LAMPLIGHTER_INVESTIGATIVE))
	_ok(await _d.finish_conversation())
	_ok(await _d.talk_to(&"Ferryman"))
	assert_array(Array(_d.box().get_response_texts())).is_equal([Driver.DIPLOMATIC, Driver.SARCASTIC, Driver.ASK])
	_ok(await _d.choose_text(Driver.DIPLOMATIC))
	_ok(await _d.finish_conversation())

	# The notebook too: now the evidence response appears.
	_ok(await _d.yard_to_street())
	_ok(await _d.find_notebook())
	assert_bool(GameState.has_item(Driver.NOTEBOOK)).is_true()
	_ok(await _d.street_to_yard())
	_ok(await _d.talk_to(&"Ferryman"))
	assert_array(Array(_d.box().get_response_texts())).is_equal([Driver.DIPLOMATIC, Driver.SARCASTIC, Driver.ASK,
			Driver.EVIDENCE])
	_ok(await _d.choose_text(Driver.EVIDENCE))
	assert_array(Array(_d.box().get_response_texts())).is_equal([Driver.WORD, Driver.WARN])
	assert_str(String(Quests.approach(Driver.QUEST))).is_equal("investigate")
	assert_bool(Quests.is_objective_done(Driver.QUEST, Driver.OBJ_EVIDENCE)).is_true()
	_ok(await _d.settle(Driver.WARN))

	assert_dict(_d.quest_record()).is_equal({"status": "completed",
			"objectives": ["obj_demo_evidence", "obj_demo_settle"], "approach": "investigate", "outcome": "warned_off"})
	assert_bool(GameState.has_choice(Driver.THREAT_TAG)).is_true()
	assert_bool(GameState.has_flag(Driver.DEFLECTED) or GameState.has_flag(Driver.TOLD)).is_false()
	for item: StringName in [Driver.LETTER, Driver.NOTEBOOK, Driver.PAGE]:
		assert_bool(GameState.has_item(item)).override_failure_message("%s not held" % item).is_true()
	var later := await _d.listen(&"Ferryman")
	assert_array(Array(later)).is_equal([Driver.AFTER_INVESTIGATE, Driver.AFTER_WARNED])
	assert_str(later[0] if not later.is_empty() else "").is_not_equal(Driver.AFTER_TALK)


# --- Senses -----------------------------------------------------------------------------------------------

## M14 §4C G4 (lead decision on QA O1, replacing M7's "turns off on a location change and on a menu"): Senses stays
## on until the player toggles it off. A location change keeps it on (the look fades back in); a menu or a
## conversation only suspends the look; Q is refused while one is up, and while an inspect notice is up.
func test_senses_stays_on_through_a_location_change_menus_and_dialogue_and_is_refused_in_them() -> void:
	var senses := _d.senses()
	# The UI is never under the dimming: the shader and rim layers sit between the world and the UI.
	var ui := _main.get_node(^"UI") as CanvasLayer
	assert_int(senses.get_shader_layer().layer).is_less(ui.layer)
	assert_int(senses.get_rim_layer().layer).is_less(ui.layer)
	assert_bool(senses.get_shader_layer().is_ancestor_of(_d.prompt())).is_false()

	await _d.press(Driver.KEY_SENSES)
	assert_bool(senses.is_active()).is_true()
	_ok(await _d.senses_settled(1.0))
	# A location change keeps it on, and the look comes back once the new location is in.
	_ok(await _d.street_to_study())
	assert_bool(senses.is_active()).is_true()
	_ok(await _d.senses_settled(1.0))

	# Menus: the look is suspended (still on), and Q does nothing while the pause menu, the journal or the debug
	# menu is up.
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.pause_menu().is_open()).is_true()
	assert_bool(senses.is_suspended()).is_true()
	await _d.press(Driver.KEY_SENSES)
	assert_bool(senses.is_active()).is_true()
	await _d.press(KEY_ESCAPE)
	_ok(await _d.open_journal())
	await _d.press(Driver.KEY_SENSES)
	assert_bool(senses.is_active()).is_true()
	assert_bool(_d.journal().is_open()).is_true()
	_ok(await _d.close_journal())
	await _d.press(KEY_F1)
	assert_bool(_d.debug_menu().is_open()).is_true()
	await _d.press(Driver.KEY_SENSES)
	assert_bool(senses.is_active()).is_true()
	_ok(await _d.close_debug())
	assert_bool(senses.is_suspended()).is_false()
	_ok(await _d.senses_settled(1.0))

	# Only the player's own toggle turns it off (and on again).
	await _d.frames(2)
	await _d.press(Driver.KEY_SENSES)
	assert_bool(senses.is_active()).is_false()
	await _d.frames(2)
	await _d.press(Driver.KEY_SENSES)
	assert_bool(senses.is_active()).is_true()

	# An inspect notice neither suspends it nor lets Q toggle it.
	_d.player().place_at(Vector2(252, 172), Vector2i.UP)
	_ok(await _d.await_target(&"InspectLetter"))
	await _d.press(KEY_E)
	assert_bool(_d.notice().is_open()).is_true()
	assert_bool(senses.is_suspended()).is_false()
	await _d.press(Driver.KEY_SENSES)
	assert_bool(senses.is_active()).is_true()
	for i: int in 4:
		if _d.notice().is_open():
			await _d.press(KEY_E)
	assert_bool(_d.notice().is_open()).is_false()

	# Two more doors and a conversation: still on, suspended while the conversation is up, Q refused during it.
	_ok(await _d.study_to_street())
	_ok(await _d.street_to_yard())
	assert_bool(senses.is_active()).is_true()
	_ok(await _d.talk_to(&"Lamplighter"))
	assert_bool(senses.is_active()).is_true()
	assert_bool(senses.is_suspended()).is_true()
	await _d.press(Driver.KEY_SENSES)
	assert_bool(senses.is_active()).is_true()
	_ok(await _d.choose_text(Driver.EMPATHETIC))
	_ok(await _d.finish_conversation())
	assert_bool(senses.is_active()).is_true()
	# One signal per change, in order: on, then the player's off and on. Doors, menus and dialogue send none.
	assert_array(_d.senses_events).is_equal([true, false, true])


# --- Journal ----------------------------------------------------------------------------------------------

func test_the_journal_lists_active_then_completed_quests_with_marked_objectives_and_no_numbers() -> void:
	# A second, fixture quest listed first in the registry (and completed), so the order shown is the
	# sections' (active, then completed), not the registry's. The real quest is the registry's second.
	Quests.registry = _registry_with_side_quest()
	var effects: Array[StoryEffectData] = [_effect(StoryEffectData.Type.START_QUEST, &"quest_qa_side"),
			_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, &"quest_qa_side", &"obj_qa_side")]
	GameState.apply_effects(effects, &"qa")
	assert_str(String(Quests.status(&"quest_qa_side"))).is_equal("completed")
	_ok(await _d.start_quest())

	_ok(await _d.open_journal())
	assert_array(Array(_d.journal().get_quest_texts())).is_equal(["Active", ">", TITLE, "Completed", "A Side Errand"])
	assert_str(String(_d.journal().get_selected())).is_equal(String(Driver.QUEST))
	await _d.press(KEY_S)
	assert_str(String(_d.journal().get_selected())).is_equal("quest_qa_side")
	# M14 F7: optional objectives under their own "Optional" heading, the context last.
	assert_array(Array(_d.journal().get_detail_texts())).is_equal(["A Side Errand", "Completed",
			"Objectives", "[x] Do the errand.", "Optional", "[-] Linger over it.", "Run a small errand."])
	_assert_no_numbers()
	# M14 G5 (no nested menus): on a page that fits, E opens no inner pane; then closed with Esc (cancel).
	await _d.press(KEY_E)
	assert_bool(_d.journal().is_in_details()).is_false()
	assert_bool(_d.journal().is_open()).is_true()
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.journal().is_open()).is_false()
	assert_bool(_d.pause_menu().is_open()).override_failure_message("Esc closing the journal also opened pause").is_false()
	assert_bool(get_tree().paused).is_false()


## Code review M7: the physical Tab key is bound to `journal` and is also Godot's `ui_focus_next`. It must
## open and close the journal from free play, and still do so after a conversation or a menu had the focus.
func test_tab_opens_and_closes_the_journal_also_after_dialogue_and_menus_had_focus() -> void:
	_ok(await _tab_toggles_journal("free play"))
	# A conversation.
	_ok(await _d.street_to_yard())
	_ok(await _d.talk_to(&"Lamplighter"))
	_ok(await _d.choose_text(Driver.EMPATHETIC))
	_ok(await _d.finish_conversation())
	_ok(await _tab_toggles_journal("after a conversation"))
	# The pause menu, and the load menu inside it.
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.pause_menu().is_open()).is_true()
	await _d.press(KEY_S)
	await _d.press(KEY_E)
	assert_bool(_d.load_menu().is_open()).is_true()
	await _d.press(KEY_ESCAPE)
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.pause_menu().is_open()).is_false()
	_ok(await _tab_toggles_journal("after the pause and load menus"))
	# The debug menu, with a button pressed (so a Control had the GUI focus).
	_ok(await _d.open_debug_quests())
	_ok(await _d.close_debug())
	_ok(await _tab_toggles_journal("after the debug menu"))
	# The save point's save menu.
	_ok(await _d.yard_to_street())
	_ok(await _d.street_to_study())
	_ok(await _d.use_save_point())
	await _d.press(KEY_ESCAPE)
	assert_bool(_d.save_menu().is_open()).is_false()
	_ok(await _tab_toggles_journal("after the save menu"))
	# From inside a tab that took the focus too (M14: a page that fits has no details pane, so the Map's focus).
	_ok(await _press_tab_until(true, "opening for the map's focus"))
	for i: int in Journal.TABS.size():
		if _d.journal().get_tab() != Journal.MAP:
			await _d.press(KEY_D)
	await _d.press(KEY_E)
	assert_bool(_d.journal().is_map_focused()).is_true()
	_ok(await _press_tab_until(false, "closing from the map's focus"))
	assert_bool(get_tree().paused).is_false()
	assert_bool(_d.player().is_input_enabled()).is_true()


# --- Debug menu -------------------------------------------------------------------------------------------

func test_the_debug_menu_quest_controls_reach_each_outcome_and_the_later_line_reads_them() -> void:
	_ok(await _d.street_to_yard())
	var combos: Array[Array] = [["investigate", "obj_demo_evidence", "word_given", Driver.AFTER_INVESTIGATE,
			Driver.AFTER_WORD], ["talk", "obj_demo_witness", "warned_off", Driver.AFTER_TALK, Driver.AFTER_WARNED]]
	for combo: Array in combos:
		GameState.reset()
		Quests.reset()
		await _d.physics_frames(2)
		_ok(await _d.talk_to(&"Lamplighter"))
		_ok(await _d.choose_text(Driver.EMPATHETIC))
		_ok(await _d.finish_conversation())
		_ok(await _d.open_debug_quests())
		for label: String in ["Start", "approach %s" % combo[0], String(combo[1]), "outcome %s" % combo[2],
				"obj_demo_settle"]:
			_ok(await _d.press_debug(Driver.QUEST, label))
		var line := _d.debug_menu().get_quest_section().get_line(Driver.QUEST)
		assert_str(line).is_equal("quest_demo_broken_seal: completed   approach: %s   outcome: %s" % [combo[0], combo[2]])
		_ok(await _d.close_debug())
		assert_str(String(Quests.status(Driver.QUEST))).is_equal("completed")
		assert_array(Array(await _d.listen(&"Ferryman"))).is_equal([combo[3], combo[4]])

	# Fail is reachable too: the quest shows under Failed, and the Ferryman has no later line for it.
	GameState.reset()
	Quests.reset()
	await _d.physics_frames(2)
	_ok(await _d.talk_to(&"Lamplighter"))
	_ok(await _d.choose_text(Driver.EMPATHETIC))
	_ok(await _d.finish_conversation())
	_ok(await _d.open_debug_quests())
	_ok(await _d.press_debug(Driver.QUEST, "Start"))
	_ok(await _d.press_debug(Driver.QUEST, "Fail"))
	_ok(await _d.close_debug())
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("failed")
	await _d.frames(2)
	_ok(await _d.open_journal())
	assert_array(Array(_d.journal().get_quest_texts())).is_equal(["Failed", ">", TITLE])
	_ok(await _d.close_journal())
	var opening := await _d.listen(&"Ferryman")
	assert_str(opening[0] if not opening.is_empty() else "").is_equal(M5_FERRYMAN_OPENING)
	_ok(await _d.choose_text(Driver.DIPLOMATIC))
	_ok(await _d.finish_conversation())


# --- Re-reading the letter ----------------------------------------------------------------------------------

func test_re_reading_the_letter_after_completion_changes_nothing_and_logs_no_warning() -> void:
	_ok(await _d.start_quest())
	_ok(await _d.open_debug_quests())
	for label: String in ["approach talk", "obj_demo_witness", "outcome word_given", "obj_demo_settle"]:
		_ok(await _d.press_debug(Driver.QUEST, label))
	_ok(await _d.close_debug())
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("completed")
	var game_before := GameState.to_save_data()
	var quests_before := Quests.to_save_data()
	var log := QaLog.new()
	OS.add_logger(log)
	var changes: Array[int] = [0]
	var count := func() -> void: changes[0] += 1
	GameState.changed.connect(count)
	Quests.changed.connect(count)
	await _d.frames(2)
	var ok: bool = await _d.read_letter()
	GameState.changed.disconnect(count)
	Quests.changed.disconnect(count)
	OS.remove_logger(log)
	_ok(ok)
	assert_dict(GameState.to_save_data()).is_equal(game_before)
	assert_dict(Quests.to_save_data()).is_equal(quests_before)
	assert_int(changes[0]).override_failure_message("changed was sent %d times" % changes[0]).is_equal(0)
	assert_array(Array(log.problems)).is_empty()


# --- Save and load in one process ---------------------------------------------------------------------------

func test_a_completed_quest_survives_a_save_and_load_through_the_menus() -> void:
	_ok(await _d.start_quest())
	_ok(await _d.talk_to_settle())
	_ok(await _d.settle(Driver.WARN))
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("completed")
	_ok(await _d.yard_to_street())
	_ok(await _d.street_to_study())
	_ok(await _d.use_save_point())
	_ok(await _d.save_to_slot(1))
	var game_saved := GameState.to_save_data()
	var quests_saved := Quests.to_save_data()
	await _d.press(KEY_ESCAPE)
	var file := _read_json(SAVE_DIR + "/slot_1.json")
	assert_int(int(file.get("save_version", 0))).is_equal(SaveManager.SAVE_VERSION)
	assert_dict(file.get("quests", {}) as Dictionary).is_equal(_json(quests_saved))

	GameState.reset()  # stands in for any later, different state
	Quests.reset()
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("inactive")
	_ok(await _d.load_row(1))
	assert_dict(GameState.to_save_data()).is_equal(game_saved)
	assert_dict(Quests.to_save_data()).is_equal(quests_saved)
	assert_dict(_d.quest_record()).is_equal({"status": "completed",
			"objectives": ["obj_demo_settle", "obj_demo_witness"], "approach": "talk", "outcome": "warned_off"})
	assert_str(String(_d.here())).is_equal(String(STUDY))
	_ok(await _d.study_to_street())
	_ok(await _d.street_to_yard())
	assert_array(Array(await _d.listen(&"Ferryman"))).is_equal([Driver.AFTER_TALK, Driver.AFTER_WARNED])


# --- Helpers ----------------------------------------------------------------------------------------------

## Captures every error and warning Godot reports while it is installed.
class QaLog extends Logger:
	var problems: PackedStringArray = []
	var _mutex := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		problems.append("type %d %s:%d %s %s" % [error_type, file, line, code, rationale])
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _start_main() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_d = Driver.new(_main)
	_ok(await _d.wait_settled())


func _stop_main() -> void:
	if _d != null:
		_d.dispose()
		await _d.physics_frames(2)
		_d = null
	get_tree().paused = false
	if _main != null:
		_main.free()
		_main = null
	SceneRouter.setup(null, null, null, null)


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()


func _set_fades(seconds: float) -> void:
	SceneRouter.fade_out_seconds = seconds
	SceneRouter.fade_in_seconds = seconds
	SceneRouter.first_fade_in_seconds = seconds


func _assert_ferryman(present: bool) -> void:
	var ferryman := _d.npc(&"Ferryman")
	assert_object(ferryman).is_not_null()
	if ferryman == null:
		return
	assert_bool(ferryman.visible).override_failure_message("Ferryman visible: expected %s" % present).is_equal(present)
	assert_int(ferryman.collision_layer).is_equal(NPC_LAYER if present else 0)


## Tab opens the journal (paused), and Tab closes it (unpaused, the player free).
func _tab_toggles_journal(when: String) -> bool:
	await _d.frames(2)
	if not await _press_tab_until(true, "opening %s" % when):
		return false
	if not get_tree().paused:
		return _d.fail("the journal opened by Tab %s did not pause" % when)
	if not await _press_tab_until(false, "closing %s" % when):
		return false
	if get_tree().paused or not _d.player().is_input_enabled():
		return _d.fail("closing the journal by Tab %s left the game paused or blocked" % when)
	return true


## One real Tab press; the journal must then be open (or closed) as asked.
func _press_tab_until(open: bool, what: String) -> bool:
	await _d.press(KEY_TAB)
	if _d.journal().is_open() != open:
		return _d.fail("Tab did not %s the journal (%s; focus on '%s')" % ["open" if open else "close", what,
				get_viewport().gui_get_focus_owner()])
	return true


## No digit and no percent sign in any label of the open journal (GDD §1A, §12.4.8).
func _assert_no_numbers() -> void:
	var digits := RegEx.create_from_string("[0-9%]")
	for text: String in _d.journal().get_quest_texts() + _d.journal().get_detail_texts():
		assert_object(digits.search(text)).override_failure_message("a number in '%s'" % text).is_null()


func _effect(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	effect.value = value
	return effect


## The real registry's quests, after a fixture side quest with one required and one optional objective.
func _registry_with_side_quest() -> QuestRegistry:
	var side := QuestData.new()
	side.id = &"quest_qa_side"
	side.title = "A Side Errand"
	side.summary = "Run a small errand."
	var errand := ObjectiveData.new()
	errand.id = &"obj_qa_side"
	errand.description = "Do the errand."
	var linger := ObjectiveData.new()
	linger.id = &"obj_qa_linger"
	linger.description = "Linger over it."
	linger.optional = true
	var objectives: Array[ObjectiveData] = [errand, linger]
	side.objectives = objectives
	var registry := QuestRegistry.new()
	var real := load(QuestRegistry.PATH) as QuestRegistry
	var quests: Array[QuestData] = [side]
	quests.append_array(real.quests)
	registry.quests = quests
	return registry


func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _json(data: Dictionary) -> Variant:
	return JSON.parse_string(JSON.stringify(data))
