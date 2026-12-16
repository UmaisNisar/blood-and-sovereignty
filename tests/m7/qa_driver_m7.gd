extends "res://tests/m6/qa_driver.gd"
## QA M7 (test harness, not game code): the M6 driver (tests/m6/qa_driver.gd, unchanged) plus what the M7
## quest needs in the real main scene: the clues (the street notebook, the Senses-only torn page), Enhanced
## Senses (`senses`, Q), the journal (`journal`, J), conversations chosen by their text and listened to line
## by line, and the debug menu's Quests page pressed with Enter on a focused button. Every key goes through
## Input.parse_input_event as in M6, and every wait is capped (WAIT_MS).

const QUEST := &"quest_demo_broken_seal"
const LETTER := &"item_demo_letter"
const NOTEBOOK := &"item_demo_notebook"
const PAGE := &"item_demo_torn_page"
const DEFLECTED := &"flag_demo_ferryman_deflected"
const TOLD := &"flag_demo_lamplighter_told"
const OBJ_WITNESS := &"obj_demo_witness"
const OBJ_EVIDENCE := &"obj_demo_evidence"
const OBJ_SETTLE := &"obj_demo_settle"
const KEY_SENSES := KEY_Q
const KEY_JOURNAL := KEY_J

## Where the player stands to reach each clue (InteractionTargeting: 24 px reach, facing half-plane first).
const NOTEBOOK_FEET := Vector2(488, 176)
## 14 px below the torn page (206, 121); the desk's origin (232, 114) is 33 px away, out of reach.
const PAGE_FEET := Vector2(206, 135)

## The dialogue note's responses (docs/quests/dlg_demo_ferryman_letter.md, field 4).
const DIPLOMATIC := "Then we'll get along. I'll find you at the gate."
const SARCASTIC := "You don't ask why. How many fares does that buy you?"
const ASK := "Someone opened a letter in the study tonight. Were you near the house?"
const TESTIMONY := "The lamplighter saw you take a letter to the study door. Try again."
const EVIDENCE := "This page was by the study desk. It came out of your notebook."
const WORD := "Keep your secret. Just bring the next one sealed."
const WARN := "Open another letter of mine and you'll swim the crossing."
const EMPATHETIC := "You've been at this since dusk. Finish the lamp; I'll hold the ladder."
## The later lines (ferryman_after): approach first, then outcome.
const AFTER_TALK := "Next time you want to know something about me, ask me. Not the lamplighter."
const AFTER_INVESTIGATE := "You found a page I didn't know I'd lost. I'll keep the book closer."
const AFTER_WARNED := "The gate, when you're ready. I haven't touched anything of yours."
const AFTER_WORD := "The gate, when you're ready. Anything of yours crosses sealed."
const WITNESS_FIRST := "The ferryman says nothing on this street gets past your ladder. Who went to the study door tonight?"

## EventBus.senses_changed values, in order.
var senses_events: Array[bool] = []


func _init(main_node: Node) -> void:
	super(main_node)
	EventBus.senses_changed.connect(_on_senses_changed)


func dispose() -> void:
	super.dispose()
	if EventBus.senses_changed.is_connected(_on_senses_changed):
		EventBus.senses_changed.disconnect(_on_senses_changed)


# --- Lookups --------------------------------------------------------------------------------------------

func senses() -> EnhancedSenses:
	return main.get_node(^"EnhancedSenses") as EnhancedSenses


func journal() -> Journal:
	return main.get_node(^"UI/Journal") as Journal


func page_reveal() -> SensesReveal:
	return SceneRouter.current_location().get_node_or_null(^"FloorProps/SensesPage/SensesReveal") as SensesReveal


func page_node() -> Node2D:
	return SceneRouter.current_location().get_node_or_null(^"FloorProps/SensesPage") as Node2D


## The quest's state in one dictionary, from the Quests autoload's own save section.
func quest_record() -> Dictionary:
	return Quests.to_save_data().get(String(QUEST), {}) as Dictionary


# --- Clues ----------------------------------------------------------------------------------------------

## Stands at `feet` facing `facing`, waits for `target`, interacts and pages the inspect notice closed.
func inspect_at(feet: Vector2, facing: Vector2i, target: StringName) -> bool:
	player().place_at(feet, facing)
	if not await await_target(target):
		return false
	await press(KEY_E)
	if not notice().is_open():
		return fail("%s's notice did not open" % target)
	for i: int in 8:
		if not notice().is_open():
			return true
		await press(KEY_E)
	return fail("%s's notice did not close" % target)


## In the street: inspects the notebook by the study door.
func find_notebook() -> bool:
	return await inspect_at(NOTEBOOK_FEET, Vector2i.UP, &"InspectNotebook")


## In the study: turns Senses on with Q (if off), inspects the torn page, and leaves Senses on.
func find_page() -> bool:
	if not senses().is_active():
		player().place_at(PAGE_FEET, Vector2i.UP)
		await press(KEY_SENSES)
		if not senses().is_active():
			return fail("Q did not turn Enhanced Senses on")
	return await inspect_at(PAGE_FEET, Vector2i.UP, &"InspectPage")


## Waits until the Senses look has fully faded to `strength` (0 or 1).
func senses_settled(strength: float) -> bool:
	return await wait_until(func() -> bool: return is_equal_approx(senses().get_strength(), strength),
			"Senses strength %s" % strength, 3000)


# --- Conversations --------------------------------------------------------------------------------------

## Faces the NPC, presses E and advances to the first choice or the end. True when the box opened.
func talk_to(npc_name: StringName) -> bool:
	if not await face_npc(npc_name):
		return false
	await press(KEY_E)
	if not box().is_open():
		return fail("the conversation with %s did not open" % npc_name)
	return await to_choice_or_end()


## Advances until a choice is shown or the conversation ends.
func to_choice_or_end() -> bool:
	for i: int in 24:
		if not box().is_open() or (box().is_line_complete() and not box().get_response_texts().is_empty()):
			return true
		await press_and_settle(KEY_E)
	return fail("neither a choice nor the end; the box shows '%s'" % box().get_text())


## Chooses the response with `text` (by its index, with real down presses), then advances to the next choice
## or the end.
func choose_text(text: String) -> bool:
	var index: int = Array(box().get_response_texts()).find(text)
	if index < 0:
		return fail("no response '%s' in %s" % [text, box().get_response_texts()])
	if not await choose(index):
		return false
	return await to_choice_or_end()


## Talks to the NPC and records every line shown, in order, up to the end (or the first choice, whose line
## is included). Then pages to the end if there was no choice.
func listen(npc_name: StringName) -> PackedStringArray:
	var lines := PackedStringArray()
	if not await face_npc(npc_name):
		return lines
	await press(KEY_E)
	if not box().is_open():
		fail("the conversation with %s did not open" % npc_name)
		return lines
	for i: int in 30:
		if not box().is_open():
			return lines
		if box().is_line_complete():
			var text: String = box().get_text()
			if lines.is_empty() or lines[lines.size() - 1] != text:
				lines.append(text)
			if not box().get_response_texts().is_empty():
				return lines
		await press_and_settle(KEY_E)
	fail("the conversation with %s did not end" % npc_name)
	return lines


# --- Journal --------------------------------------------------------------------------------------------

func open_journal() -> bool:
	await press(KEY_JOURNAL)
	return journal().is_open() or fail("J did not open the journal")


func close_journal() -> bool:
	await press(KEY_JOURNAL)
	return not journal().is_open() or fail("J did not close the journal")


# --- Debug menu -----------------------------------------------------------------------------------------

## F1, then the Quests page (its button focused, Enter).
func open_debug_quests() -> bool:
	await press(KEY_F1)
	if debug_menu() == null or not debug_menu().is_open():
		return fail("F1 did not open the debug menu")
	return await press_button(debug_menu().get_node(^"QuestPage") as Button)


## Presses the quest control of `quest_id` whose text ends with `label` ("Start", "approach talk",
## "outcome warned_off", "obj_demo_settle", "Fail"): focus, then a real Enter (ui_accept).
func press_debug(quest_id: StringName, label: String) -> bool:
	for button: Button in debug_menu().get_quest_section().get_buttons(quest_id):
		if button.text.ends_with(label):
			return await press_button(button)
	return fail("no debug control '%s' for %s" % [label, quest_id])


func press_button(button: Button) -> bool:
	if button == null or not button.is_visible_in_tree():
		return fail("the button is not shown")
	button.grab_focus()
	await frames(1)
	var pressed: Array[bool] = [false]
	var mark := func() -> void: pressed[0] = true
	button.pressed.connect(mark)
	await press(KEY_ENTER)
	button.pressed.disconnect(mark)
	return pressed[0] or fail("Enter did not press '%s'" % button.text)


func close_debug() -> bool:
	await press(KEY_F1)
	return not debug_menu().is_open() or fail("F1 did not close the debug menu")


# --- Whole paths ----------------------------------------------------------------------------------------

## From the street, a new game: reads the letter in the study (the quest starts). Ends in the study.
func start_quest() -> bool:
	return await street_to_study() and await read_letter()


## From the study with the quest active: the Talk approach to the settle choice. Ends in the yard with the
## settle choice shown.
func talk_to_settle() -> bool:
	var ok: bool = await study_to_street() and await street_to_yard()
	ok = ok and await talk_to(&"Lamplighter") and await choose_text(EMPATHETIC) and await finish_conversation()
	ok = ok and await talk_to(&"Ferryman") and await choose_text(ASK) and await finish_conversation()
	ok = ok and (await listen(&"Lamplighter")).size() > 0 and await finish_conversation()
	return ok and await talk_to(&"Ferryman") and await choose_text(TESTIMONY)


## Settles with `response` (WORD or WARN) and pages to the end.
func settle(response: String) -> bool:
	return await choose_text(response) and await finish_conversation()


# --- Signals --------------------------------------------------------------------------------------------

func _on_senses_changed(active: bool) -> void:
	senses_events.append(active)
