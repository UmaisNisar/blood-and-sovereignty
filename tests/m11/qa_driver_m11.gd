extends "res://tests/m10/qa_driver_m10.gd"
## QA M11 (test harness, not game code): the M10 driver (unchanged, with M6–M9 underneath) plus what the family
## simulation needs in the real main scene: the HQ's map table reached on foot and the politics screen driven by
## named-action keys or simulated gamepad buttons (no physical controller); the board's M11 operations; the
## debug menu's Factions page pressed with Enter on a focused button (used only to set up states that would take
## many nights); and checks that no release screen shows a political number (Q-51). Every wait is capped in
## real time, as in M6–M10.

const MAP_TABLE := &"MapTableStation"
## Below the map table's point of use (456, 174), facing up.
## M14 pass 2: the chart table moved to the HQ's work corner (tools/world/build_demo_hq.gd POLITICS_TABLE); the walk-up
## start is still a step below its station.
const MAP_TABLE_FEET := Vector2(288, 162)
const LIEUTENANT := &"kf_demo_lieutenant"
const OP_WATCH := &"op_demo_watch_draven"
const OP_BLACKMAIL := &"op_demo_lieutenant_blackmail"
const OP_AMBUSH := &"op_demo_lieutenant_ambush"
const OP_TURN := &"op_demo_lieutenant_turn_soldiers"
const OP_FRAME := &"op_demo_frame_morvane"
const OP_STRIKE := &"op_demo_strike_morvane_head"
const NOT_TONIGHT := "I will. Not tonight."
const INTEL_RESPONSE := "I've been watching House Draven. Its lieutenant rules the soldiers by fear."
const INTEL_REPLY := "Then you know more than most. Fear holds until the day it doesn't."
const PAD_R := JOY_BUTTON_DPAD_RIGHT
## Lines on the dawn report that may hold digits: they are not political (Q-18: the night number; money and the
## Blood reserve are shown as signed numbers since M9).
const ALLOWED_DIGIT_LINES: Array[String] = ["^Dawn ends night \\d+\\.$", "^Money [+-]\\d+$",
		"^Blood reserve [+-]\\d+$"]


func dispose() -> void:
	pad_button(PAD_R, false)
	super.dispose()


func politics_screen() -> PoliticsScreen:
	return main.get_node(^"UI/PoliticsScreen") as PoliticsScreen


func map_screen() -> MapScreen:
	return main.get_node(^"UI/MapScreen") as MapScreen


func factions_section() -> DebugFactionsSection:
	return debug_menu().get_factions_section()


## The release screens' texts, now with the politics screen.
func release_texts() -> PackedStringArray:
	var texts: PackedStringArray = super()
	if politics_screen().is_open():
		texts.append_array(politics_screen().get_texts())
	return texts


# --- The map table and the politics screen --------------------------------------------------------------

## Walks to the map table and uses it (E, or the A button): since M14 (plan E8) that opens the map of
## Gravenholm, and E (or A) again opens its family reports, the politics screen. True when they opened.
func open_politics(pad: bool = false) -> bool:
	if not await reach(MAP_TABLE_FEET, MAP_TABLE):
		return false
	for screen: Callable in [map_screen().is_open, politics_screen().is_open]:
		if pad:
			await pad_tap_button(PAD_A)
		else:
			await press(KEY_E)
		if not await wait_until(screen, "the map" if screen == map_screen().is_open else "the politics screen"):
			return false
	return true


## M14: closing the family reports goes back to the map, so closing them opened from the table closes the map
## too (Esc, or the B button, once each).
func close_screen(screen: HqScreen, pad: bool = false) -> bool:
	if not (screen is PoliticsScreen and map_screen().is_open()):
		return await super(screen, pad)
	if pad:
		await pad_tap_button(PAD_B)
	else:
		await press(KEY_ESCAPE)
	if not await wait_until(func() -> bool: return not screen.is_open(), "the family reports to close"):
		return false
	return await super(map_screen(), pad)


## The heading line of `family` on the open screen ("House Draven: Limited intelligence"), or "".
func politics_heading(family: StringName) -> String:
	var name: String = Factions.family_name(family) + ": "
	for line: String in politics_screen().get_lines():
		if line.begins_with(name) and politics_screen().tier_words(family) in line:
			return line
	return ""


## The lines under `family`'s heading on the open screen, up to the next heading.
func politics_block(family: StringName) -> PackedStringArray:
	var block := PackedStringArray()
	var heading: String = politics_heading(family)
	var headings: Array[String] = []
	for other: StringName in Politics.FAMILIES:
		headings.append("%s: %s" % [Factions.family_name(other), politics_screen().tier_words(other)])
	var inside := false
	for line: String in politics_screen().get_lines():
		if line in headings:
			inside = line == heading
		elif inside:
			block.append(line)
	return block


## On the open politics screen: right (D key, or the D-pad) until `family` carries the cursor.
func politics_to(family: StringName, pad: bool = false) -> bool:
	for i: int in Politics.FAMILIES.size():
		if politics_screen().get_current_family() == family:
			return true
		if pad:
			await pad_tap_button(PAD_R)
		else:
			await press(KEY_D)
	return politics_screen().get_current_family() == family \
			or fail("the politics screen's cursor is on %s, not %s" % [politics_screen().get_current_family(), family])


# --- Nights ---------------------------------------------------------------------------------------------

## At dusk at the HQ: the board, `id` planned (keys or the D-pad), the board closed.
func plan(id: StringName, pad: bool = false) -> bool:
	return await open_board() and await plan_note(id, pad) and await close_screen(board(), pad)


## At dusk: plans `id` with the recruit as "Who goes" (down to the row, interact).
func plan_with_recruit(id: StringName) -> bool:
	if not (await open_board() and await plan_note(id)):
		return false
	for i: int in 8:
		if board().is_assignee_selected():
			break
		await press(KEY_S)
	if not board().is_assignee_selected():
		return fail("the Who goes row was never selected")
	await press(KEY_E)
	if NightCycle.planned_assignee() != RECRUIT:
		return fail("Who goes is '%s', not the recruit" % NightCycle.planned_assignee())
	return await close_screen(board())


## From dusk at the HQ: out to the yard (the night begins), back, sleep. True when the dawn report is open.
func night_and_sleep() -> bool:
	return await hq_to_yard() and await yard_to_hq() and await sleep()


## A whole night with whatever is planned: out, back, sleep, the report read and closed. Returns its lines.
func play_night() -> PackedStringArray:
	if not await night_and_sleep():
		return PackedStringArray()
	var lines: PackedStringArray = dawn_lines()
	if not await close_dawn():
		return PackedStringArray()
	return lines


## Money +50 on the debug Night page (the Map room costs 40, a new game has 30), then the Map room built at the
## slot with real presses.
func afford_and_build_map_room() -> bool:
	return await debug_night(&"money_add") and await build_map_room()


## Meets the recruit with the kept_word answer (loyalty 60, candidate).
func meet_recruit() -> bool:
	return await answer_recruit(KEPT_WORD)


## Meets the recruit and recruits them through the flow at the roster station (keyboard).
func recruit_the_recruit() -> bool:
	return await meet_recruit() and await open_roster() and await panel_act() \
			and await flow_take(RecruitmentFlowScreen.RECRUIT) and await close_flow() and await close_screen(roster_panel())


## The candidate's conversation up to its choice: the responses offered.
func candidate_responses() -> PackedStringArray:
	if not await talk_to(RECRUIT_NPC):
		return PackedStringArray()
	return box().get_response_texts()


# --- Debug menu's Factions page --------------------------------------------------------------------------

func open_debug_factions() -> bool:
	await press(KEY_F1)
	if debug_menu() == null or not debug_menu().is_open():
		return fail("F1 did not open the debug menu")
	return await press_button(debug_menu().get_node(^"FactionsPage") as Button)


## F1, Factions page, each of `keys` (DebugFactionsSection.get_button keys) pressed with a real Enter, F1.
func debug_factions(keys: Array[String]) -> bool:
	if not await open_debug_factions():
		return false
	for key: String in keys:
		if not await press_button(factions_section().get_button(key)):
			return false
	return await close_debug()


# --- Q-51: no political number on a release screen ------------------------------------------------------

## Texts of the open politics screen holding any digit.
func politics_digits() -> PackedStringArray:
	return _with_digits(politics_screen().get_texts(), [])


## Texts of the open board holding a digit, other than its money and Blood reserve line (M9, not political).
func board_digits() -> PackedStringArray:
	return _with_digits(board().get_texts(), ["^Money \\d+\\s+Blood reserve \\d+$"])


## Texts of the open dawn report holding a digit, other than the night number, money and the Blood reserve.
func dawn_digits() -> PackedStringArray:
	return _with_digits(dawn_screen().get_texts(), ALLOWED_DIGIT_LINES)


## Every political line of the last dawn (DawnReport.political_lines) holding a digit.
func political_line_digits() -> PackedStringArray:
	return _with_digits(dawns.back().political_lines if not dawns.is_empty() else PackedStringArray(), [])


static func _with_digits(texts: PackedStringArray, allowed: Array[String]) -> PackedStringArray:
	var found := PackedStringArray()
	var digit := RegEx.create_from_string("\\d")
	for text: String in texts:
		if digit.search(text) == null:
			continue
		var ok := false
		for pattern: String in allowed:
			ok = ok or RegEx.create_from_string(pattern).search(text) != null
		if not ok:
			found.append(text)
	return found


## Draven's (or any family's) entry of the live state without `last_intel_night`: the "same family state"
## compared across intelligence tiers.
static func family_without_intel(family: StringName) -> Dictionary:
	var entry: Dictionary = Factions.state().family(family).duplicate(true)
	entry.erase(PoliticsState.KEY_LAST_INTEL_NIGHT)
	return entry


# --- F8, from the plan's text (not from Recovery) ---------------------------------------------------------

## The vacancy a killing leaves: the figure's delay, one night shorter at Resources >= 4, one longer at
## Stability <= 1, at least 1 (read from `state` just after the losses).
static func f8_delay(state: PoliticsState, figure: KeyFigureData) -> int:
	var delay := figure.replacement_delay_nights
	if state.attribute(figure.family, Politics.RESOURCES) >= 4:
		delay -= 1
	if state.attribute(figure.family, Politics.STABILITY) <= 1:
		delay += 1
	return maxi(1, delay)


## The refill: the first that applies of less competent (Resources <= 1), more aggressive (standing hostile or at
## war, or the Butcher known), politically vulnerable (Stability <= 1, or the figure was compromised), like for
## like.
static func f8_type(state: PoliticsState, figure: KeyFigureData) -> StringName:
	var family := figure.family
	if state.attribute(family, Politics.RESOURCES) <= 1:
		return Politics.LESS_COMPETENT
	if state.standing(family) in [Politics.STANDING_HOSTILE, Politics.AT_WAR] \
			or Politics.level_of(int(state.reputation.get(Politics.BUTCHER, 0))) == Politics.KNOWN:
		return Politics.MORE_AGGRESSIVE
	var entry: Dictionary = state.figures.get(figure.id, {})
	if state.attribute(family, Politics.STABILITY) <= 1 or bool(entry.get(PoliticsState.KEY_WAS_COMPROMISED, false)):
		return Politics.POLITICALLY_VULNERABLE
	return Politics.LIKE_FOR_LIKE


## Factions' save section as canonical JSON text (key order ignored), to compare before a save and after a load.
static func factions_text() -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(Factions.to_save_data())), "", true)


## At the HQ: the save point, slot `slot`, the menu closed.
func save_at_hq(slot: int) -> bool:
	return await use_hq_save_point() and await save_to_slot(slot) and await close_save_menu()
