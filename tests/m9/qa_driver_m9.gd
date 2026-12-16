extends "res://tests/m8/qa_driver_m8.gd"
## QA M9 (test harness, not game code): the M8 driver (unchanged, with the M7 quest and the M6 menus) plus
## what the night cycle and the HQ need in the real main scene: the yard's HQ door and the HQ's door back,
## the HQ's stations reached on foot (the operations board, the facility slot, the bed, the save point), the
## three HQ screens driven by named-action keys or simulated gamepad buttons (no physical controller), the
## debug menu's Night page pressed with Enter on a focused button, and counters for NightCycle's signals.
## Every wait is capped in real time, as in M6–M8.

const HQ := &"loc_demo_hq"
const HQ_REST_FEET := Vector2(160, 116)
const HQ_FROM_YARD := Vector2(64, 76)
const YARD_FROM_HQ := Vector2(216, 140)
## Below each HQ station, facing up (the Interactor's 24 px reach, facing half-plane first).
const BOARD_FEET := Vector2(272, 72)
const SLOT_FEET := Vector2(368, 156)
const BED_FEET := Vector2(456, 104)
const OP_SEAL := &"op_demo_broken_seal"
const OP_GUARD := &"op_demo_quiet_guard"
## The three assignments, difficulty 2, 3 and 4 (plan D15).
const AS_WATCH := &"op_demo_watch_quay"
const AS_RESTOCK := &"op_demo_restock_reserve"
const AS_LEDGER := &"op_demo_copy_ledger"
const MAP_ROOM := &"facility_map_room"
const PAD_A := JOY_BUTTON_A
const PAD_B := JOY_BUTTON_B
const PAD_UP := JOY_BUTTON_DPAD_UP
const PAD_DOWN := JOY_BUTTON_DPAD_DOWN

var dawns: Array[DawnReport] = []
var phases: Array[StringName] = []
var first_lights: int = 0
## [seconds_left, NightCycle.is_first_light(), the HUD's notice shown] when first_light fired.
var first_light_at: Array = []


func _init(main_node: Node) -> void:
	super(main_node)
	NightCycle.dawn_reported.connect(_on_dawn_reported)
	NightCycle.phase_changed.connect(_on_phase_changed)
	NightCycle.first_light.connect(_on_first_light)


func dispose() -> void:
	for button: JoyButton in [PAD_A, PAD_B, PAD_UP, PAD_DOWN]:
		pad_button(button, false)
	super.dispose()
	for pair: Array in [[NightCycle.dawn_reported, _on_dawn_reported], [NightCycle.phase_changed, _on_phase_changed],
			[NightCycle.first_light, _on_first_light]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])


# --- Lookups --------------------------------------------------------------------------------------------

func board() -> OperationsBoard:
	return main.get_node(^"UI/OperationsBoard") as OperationsBoard


func build_prompt() -> FacilityPrompt:
	return main.get_node(^"UI/FacilityPrompt") as FacilityPrompt


func dawn_screen() -> DawnReportScreen:
	return main.get_node(^"UI/DawnReport") as DawnReportScreen


## The dawn screen's lines, plus "<operation title>: <result word>" for every title shown right above its result
## word. Since M14 (addendum 3, G12) the report puts an operation's title and its result on two lines; the pair
## keeps a check tied to that operation's own result, as the one-line "Title: Result" did before.
func dawn_lines() -> PackedStringArray:
	var lines: PackedStringArray = dawn_screen().get_lines()
	var found := PackedStringArray(lines)
	var words: Array = DawnReportScreen.RESULT_WORDS.values()
	for i: int in range(1, lines.size()):
		if lines[i] in words and not lines[i - 1] in words:
			found.append("%s: %s" % [lines[i - 1], lines[i]])
	return found


## The first-light notice's lines once it is on the notice card (M14 G10: a critical notice on the card, shown on
## the card's next frame rather than as a HUD line in the signal's own frame), or [] if it never shows in time.
func first_light_notice() -> PackedStringArray:
	if not await wait_until(hud().is_notice_shown, "the first-light notice on the card", 1000):
		return PackedStringArray()
	return (main.get_node(^"UI/PickupToast") as GuidanceCard).get_texts()


func hq_clock() -> HqScreenClock:
	return main.get_node_or_null(^"HqScreenClock") as HqScreenClock


func map_table() -> FacilityVisual:
	var location: Location = SceneRouter.current_location()
	return location.get_sorted_root().get_node_or_null(^"MapTable") as FacilityVisual if location != null else null


func station(node_name: String) -> Interactable:
	var location: Location = SceneRouter.current_location()
	return location.get_sorted_root().get_node_or_null(node_name) as Interactable if location != null else null


func night_section() -> DebugNightSection:
	return debug_menu().get_night_section()


## The second line of an assignment's note on the open board ("Expected: Uncertain").
func note_line(id: StringName) -> String:
	var note: OperationCard = board().get_note(id)
	return "" if note == null else note.get_line()


## Every visible label text on the HUD.
func hud_texts() -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in hud().find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			found.append(label.text)
	return found


# --- Walking --------------------------------------------------------------------------------------------

func yard_to_hq() -> bool:
	return await through_door(YARD_FROM_HQ, &"DoorToHq", HQ)


func hq_to_yard() -> bool:
	return await through_door(HQ_FROM_YARD, &"DoorToYard", YARD)


func street_to_hq() -> bool:
	return await street_to_yard() and await yard_to_hq()


func hq_to_street() -> bool:
	return await hq_to_yard() and await yard_to_street()


## Stands at `feet` facing up and walks up until `target` is the Interactor's target.
func reach(feet: Vector2, target: StringName) -> bool:
	player().place_at(feet, Vector2i.UP)
	await physics_frames(2)
	if interactor().target != null and interactor().target.name == target:
		return true
	key(KEY_W, true)
	var found: bool = false
	for i: int in 60:
		if interactor().target != null and interactor().target.name == target:
			found = true
			break
		await tree.physics_frame
	key(KEY_W, false)
	await physics_frames(3)
	return (found and interactor().target != null and interactor().target.name == target) \
			or fail("%s never became the target (target '%s')" % [target, target_name()])


# --- The HQ's stations and screens ------------------------------------------------------------------

func open_board() -> bool:
	if not await reach(BOARD_FEET, &"OperationsBoard"):
		return false
	await press(KEY_E)
	return await wait_until(board().is_open, "the operations board")


## On the open board: moves to `id`'s note with real down/up presses (or the D-pad with `pad`), then
## presses interact (E, or the A button). True when the plan holds `id` afterwards.
func plan_note(id: StringName, pad: bool = false) -> bool:
	var ids: Array[StringName] = board().get_note_ids()
	if not id in ids:
		return fail("the board lists %s, not %s" % [ids, id])
	for i: int in 12:
		var at: int = ids.find(board().get_selected_id())
		if at == ids.find(id):
			break
		var down: bool = at < ids.find(id)
		if pad:
			await pad_tap_button(PAD_DOWN if down else PAD_UP)
		else:
			await press(KEY_S if down else KEY_W)
	if board().get_selected_id() != id:
		return fail("the board's selection is %s, not %s" % [board().get_selected_id(), id])
	if pad:
		await pad_tap_button(PAD_A)
	else:
		await press(KEY_E)
	return id in [NightCycle.planned_operation(), NightCycle.planned_assignment()] \
			or fail("pressing on %s did not plan it (%s)" % [id, board().get_message()])


## Esc (or the B button) closes the open HQ screen; true once it is closed and the player has control.
func close_screen(screen: HqScreen, pad: bool = false) -> bool:
	if pad:
		await pad_tap_button(PAD_B)
	else:
		await press(KEY_ESCAPE)
	return await wait_until(func() -> bool: return not screen.is_open() and player().is_input_enabled(),
			"%s to close" % screen.name)


## At dusk: the slot's build prompt, "Build" (up from "Not now"), interact. True when it closed built.
func build_map_room() -> bool:
	if not await reach(SLOT_FEET, &"FacilitySlot"):
		return false
	await press(KEY_E)
	if not await wait_until(build_prompt().is_open, "the build prompt"):
		return false
	if build_prompt().get_selected() != FacilityPrompt.Choice.NOT_NOW:
		return fail("the build prompt did not open on Not now")
	await press(KEY_W)
	await press(KEY_E)
	return await wait_until(func() -> bool: return not build_prompt().is_open(), "the build prompt to close") \
			and (Headquarters.has_facility(MAP_ROOM) or fail("Build did not build the Map room"))


## At the HQ bed at night: Sleep. True when dawn was reported and its screen opened.
func sleep() -> bool:
	if not await reach(BED_FEET, &"Sleep"):
		return false
	var before: int = dawns.size()
	await press(KEY_E)
	return await wait_until(func() -> bool: return dawns.size() > before and dawn_screen().is_open(),
			"dawn after sleeping")


## Interact closes the dawn report; true once the player has control again.
func close_dawn() -> bool:
	await press(KEY_E)
	return await wait_until(func() -> bool: return not dawn_screen().is_open() and player().is_input_enabled(),
			"the dawn report to close")


## Waits for a dawn after `before` reports, then for the report screen.
func await_dawn(before: int, limit_ms: int = WAIT_MS) -> bool:
	var done := func() -> bool:
		return dawns.size() > before and dawn_screen().is_open() and not SceneRouter.is_transitioning()
	return await wait_until(done, "a dawn", limit_ms)


## From a new game (the street): yard, HQ, sleep, close the report. Ends at dusk of night 1 by the bed.
func opening_night_to_dusk() -> bool:
	return await street_to_hq() and await sleep() and await close_dawn()


## At the HQ save point: walks up until it is the target, presses interact; the save menu opens.
func use_hq_save_point() -> bool:
	if not await reach(HQ_REST_FEET, &"SavePoint"):
		return false
	await press(KEY_E)
	return await wait_until(save_menu().is_open, "the save menu")


# --- Debug menu's Night page -----------------------------------------------------------------------------

func open_debug_night() -> bool:
	await press(KEY_F1)
	if debug_menu() == null or not debug_menu().is_open():
		return fail("F1 did not open the debug menu")
	return await press_button(debug_menu().get_node(^"NightPage") as Button)


## Presses the Night page's button `id` (seconds_full, seconds_before_first_light, seconds_nearly_dawn,
## force_dawn, money_add, notoriety_add, map_room, ...) with a real Enter.
func press_night(id: StringName) -> bool:
	return await press_button(night_section().get_button(id))


## F1, Night page, the button, F1. For a press that starts a transition (Force dawn), the menu closes itself.
func debug_night(id: StringName) -> bool:
	if not await open_debug_night() or not await press_night(id):
		return false
	if debug_menu().is_open():
		return await close_debug()
	return true


# --- Signals --------------------------------------------------------------------------------------------

func _on_dawn_reported(report: DawnReport) -> void:
	dawns.append(report)


func _on_phase_changed(phase: StringName) -> void:
	phases.append(phase)


func _on_first_light() -> void:
	first_lights += 1
	first_light_at = [NightCycle.get_seconds_left(), NightCycle.is_first_light(), hud().is_notice_shown()]
