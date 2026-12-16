extends "res://tests/m9/qa_driver_m9.gd"
## QA M10 (test harness, not game code): the M9 driver (unchanged) plus what recruitment needs in the real
## main scene: the demo recruit's NPC and the roster station in the HQ, reached on foot; the roster panel and the
## recruitment flow screen driven by named-action keys or simulated gamepad buttons (no physical controller);
## the debug menu's Roster page pressed with Enter on a focused button; and a check that no release screen
## shows a loyalty number (Q-17). Every wait is capped in real time, as in M6–M9.

const RECRUIT := &"recruit_demo_recruit"
const RECRUIT_NPC := &"Recruit"
## Below the roster desk's station (96, 170), facing up.
const ROSTER_FEET := Vector2(96, 196)
const KEPT_WORD := "It's settled. I paid it tonight, as I said I would."
const BROKE_DEAL := "The lender agreed to wait. That's as good as paid, surely."
const PAD_LEFT := JOY_BUTTON_DPAD_LEFT
const PAD_RIGHT := JOY_BUTTON_DPAD_RIGHT


func dispose() -> void:
	for button: JoyButton in [PAD_LEFT, PAD_RIGHT]:
		pad_button(button, false)
	super.dispose()


# --- Lookups --------------------------------------------------------------------------------------------

func roster_panel() -> RosterPanel:
	return main.get_node(^"UI/RosterPanel") as RosterPanel


func flow() -> RecruitmentFlowScreen:
	return main.get_node(^"UI/RecruitmentFlow") as RecruitmentFlowScreen


func roster_section() -> DebugRosterSection:
	return debug_menu().get_roster_section()


## The recruit's note on the open panel: `part` "Line" (kind and role) or "Body" ("A candidate. Loyalty:
## steady." plus any reason line).
func roster_note_text(part: String = "Body") -> String:
	var note: HqNote = roster_panel().get_note(RECRUIT)
	return "" if note == null else (note.get_node(NodePath(part)) as Label).text


# --- The HQ's recruit and roster station ----------------------------------------------------------------

## Talks to the recruit, takes `response`, and pages to the end of the conversation.
func answer_recruit(response: String) -> bool:
	return await talk_to(RECRUIT_NPC) and await choose_text(response) and await finish_conversation()


func open_roster() -> bool:
	if not await reach(ROSTER_FEET, &"RosterStation"):
		return false
	await press(KEY_E)
	return await wait_until(roster_panel().is_open, "the roster panel")


## On the open panel (the recruit's note is the first): interact. True when the flow screen opened.
func panel_act(pad: bool = false) -> bool:
	if pad:
		await pad_tap_button(PAD_A)
	else:
		await press(KEY_E)
	return await wait_until(flow().is_open, "the recruitment flow screen", 2000)


## On the open flow screen: moves to `choice` with real left/right presses (or the D-pad), then interact.
func flow_take(choice: StringName, pad: bool = false) -> bool:
	if not choice in flow().get_choices():
		return fail("the flow offers %s, not %s (step %s)" % [flow().get_choices(), choice, flow().get_step()])
	for i: int in 4:
		var at: int = flow().get_choices().find(flow().get_selected_choice())
		var want: int = flow().get_choices().find(choice)
		if at == want:
			break
		if pad:
			await pad_tap_button(PAD_LEFT if want < at else PAD_RIGHT)
		else:
			await press(KEY_A if want < at else KEY_D)
	if flow().get_selected_choice() != choice:
		return fail("the flow's selection is %s, not %s" % [flow().get_selected_choice(), choice])
	if pad:
		await pad_tap_button(PAD_A)
	else:
		await press(KEY_E)
	return true


## Closes the flow (its safe choice is selected on every step) and waits for the panel to take input again.
func close_flow() -> bool:
	await press(KEY_ESCAPE)
	return await wait_until(func() -> bool: return not flow().is_open() and not roster_panel().is_in_flow(),
			"the flow to close")


# --- Debug menu's Roster page ----------------------------------------------------------------------------

func open_debug_roster() -> bool:
	await press(KEY_F1)
	if debug_menu() == null or not debug_menu().is_open():
		return fail("F1 did not open the debug menu")
	return await press_button(debug_menu().get_node(^"RosterPage") as Button)


## On the open Roster page: presses the recruit's `kind` button (state, loyalty_0, loyalty_down, loyalty_up,
## loyalty_max) with a real Enter.
func press_roster(kind: String) -> bool:
	return await press_button(roster_section().get_button(RECRUIT, kind))


## F1, Roster page: sets the recruit's loyalty to `value` (a multiple of 10) with real presses, reads the
## page's number, F1. True when the page shows it.
func debug_loyalty(value: int) -> bool:
	if not await open_debug_roster():
		return false
	var from_top: bool = value > 50
	if not await press_roster("loyalty_max" if from_top else "loyalty_0"):
		return false
	for i: int in absi((RecruitState.MAX_LOYALTY - value) if from_top else value) / 10:
		if not await press_roster("loyalty_down" if from_top else "loyalty_up"):
			return false
	var shown: int = debug_number()
	return await close_debug() and (shown == value or fail("the Roster page shows loyalty %d, not %d" % [shown, value]))


## F1, Roster page, "Next state" until the recruit is `state`, F1.
func debug_state(state: StringName) -> bool:
	if not await open_debug_roster():
		return false
	for i: int in RecruitState.ALL.size():
		if Roster.get_state(RECRUIT) == state:
			break
		if not await press_roster("state"):
			return false
	return await close_debug() and (Roster.get_state(RECRUIT) == state or fail("the debug page never reached %s" % state))


## The loyalty number the open Roster page shows for the recruit (-1 when it shows none).
func debug_number() -> int:
	var found := RegEx.create_from_string("loyalty (\\d+) ").search(roster_section().recruit_text(RECRUIT))
	return int(found.get_string(1)) if found != null else -1


# --- Release screens and loyalty numbers -----------------------------------------------------------------

## Every visible text on the release screens: the HUD, the dialogue box, and each open HQ screen.
func release_texts() -> PackedStringArray:
	var texts: PackedStringArray = hud_texts()
	if box().is_open():
		texts.append(box().get_text())
		texts.append_array(box().get_response_texts())
	for screen: HqScreen in [roster_panel(), flow(), board(), dawn_screen()]:
		if screen.is_open():
			texts.append_array(screen.get_texts())
	return texts


## The release texts that show `loyalty` as a number (a whole word), or none.
func loyalty_leaks(loyalty: int) -> PackedStringArray:
	var leaks := PackedStringArray()
	var word := RegEx.create_from_string("\\b%d\\b" % loyalty)
	for text: String in release_texts():
		if word.search(text) != null:
			leaks.append(text)
	return leaks
