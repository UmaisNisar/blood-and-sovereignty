class_name GameStart
extends RefCounted
## How the title screen starts a game (M13 plan H1): New Game resets every manager to a fresh process's state
## and then the NewGameData's start (its night, dusk when `start_at_dusk`, the opening consequence); both New Game and Continue build the Main that becomes the current
## scene, with the end-of-slice card added to it. Main's own defaults are never changed (every test and harness
## instances `main.tscn` and relies on them); the title sets the instance's exports instead.
##
## A fresh process is: the opening night (night 0, phase night, no clock), no story state, quests, roster or
## queued politics, the HQ's and Blood's start values (each manager's `reset()`, all called by
## `GameState.reset()`), no last checkpoint and no play time (SaveManager), and the end card not yet shown.

const MAIN_SCENE_PATH := "res://core/main/main.tscn"
const END_CARD_SCENE_PATH := "res://ui/title/slice_end_card.tscn"
## The source GameState logs for the opening consequence.
const SOURCE := &"new_game"
## Main's `start_slot` when it should start its own trip (no save to load).
const NO_SLOT := -1

## Whether the missing `new_game.tres` was reported in this session (once is enough).
static var _reported_missing: bool = false


## The authored NewGameData, or null when `content/story/new_game.tres` is missing; then New Game uses Main's
## defaults, and a warning says so once per session.
static func load_data() -> NewGameData:
	var data := NewGameData.load_default()
	if data == null and not _reported_missing:
		_reported_missing = true
		push_warning("New Game: no %s; starting at Main's default location without an opening consequence."
				% NewGameData.PATH)
	return data


## Every manager back to a fresh process's state (see the class note). Saves on disk are never touched.
static func reset_to_fresh_start() -> void:
	GameState.reset()
	SaveManager.clear_last_checkpoint()
	SaveManager.reset_playtime()
	SliceEndCard.reset_session()


## New Game's state: a fresh start; then, from `data` (nothing more when it is null), the night `start_night`,
## dusk when `start_at_dusk` (M13 plan H2: planning at the HQ, the clock runs once Adrian leaves), and
## `opening_consequence` through GameState (skipped when empty). Applied before Main exists, so the first location
## already sees its flags; the consequence comes last, so it is recorded on the new game's night.
static func begin_new_game(data: NewGameData) -> void:
	reset_to_fresh_start()
	if data == null:
		return
	if data.start_night > 0:
		GameState.set_night(data.start_night)
	if data.start_at_dusk:
		begin_at_dusk()
	if not data.opening_consequence.is_empty():
		GameState.apply_consequence(data.opening_consequence, SOURCE)
	GuidanceDirector.announce_new_game = true  # M14 review: the first objective is announced once Main is up


## Puts NightCycle at dusk of the current night, as a dawn leaves it (the clock full and stopped, nothing planned,
## no records), through its own validated save-section load: no NightCycle change. False, with an error and the
## opening night kept, if NightCycle refuses the section.
static func begin_at_dusk() -> bool:
	var section := {
		NightCycle.KEY_PHASE: String(NightPhase.DUSK),
		NightCycle.KEY_CLOCK: {NightCycle.KEY_RUNNING: false, NightCycle.KEY_SECONDS_LEFT: NightCycle.NIGHT_SECONDS},
		NightCycle.KEY_PLAN: {NightCycle.KEY_OPERATION: "", NightCycle.KEY_ASSIGNMENT: "", NightCycle.KEY_ASSIGNEE: ""},
		NightCycle.KEY_RECORDS: {},
	}
	var problem: String = NightCycle.validate_save_data(section)
	if not problem.is_empty():
		push_error("New Game: NightCycle refused dusk (%s); the game begins in the opening night." % problem)
		return false
	NightCycle.load_save_data(section)
	return NightCycle.get_phase() == NightPhase.DUSK


## A Main instance, not yet in the tree: it starts at `data`'s location and spawn (Main's defaults where `data`
## is null or leaves them empty), or loads `slot` when it is not NO_SLOT. The end-of-slice card is added on its
## own layer, above the game's UI and below the screen fade.
static func make_main(data: NewGameData, slot: int) -> Node:
	var main := (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	if data != null and not data.start_location.is_empty():
		main.set(&"start_location", data.start_location)
		main.set(&"start_spawn", data.start_spawn)
	main.set(&"start_slot", slot)
	if slot != NO_SLOT:
		main.set(&"start_slot_refused", func(_error: Error) -> void: return_to_title(main))
	var card := (load(END_CARD_SCENE_PATH) as PackedScene).instantiate() as SliceEndCard
	card.new_game_data = data
	main.add_child(card)
	return main


## The slot Continue loads: the newest loadable save of any slot (the autosave included), or NO_SLOT.
static func newest_slot(saves: Node) -> int:
	var summaries: Array[SaveSlotSummary] = []
	if saves == null:
		return NO_SLOT
	for slot: int in all_slots():
		summaries.append(saves.call(&"get_summary", slot) as SaveSlotSummary)
	return newest_of(summaries)


## Continue whose load was refused (the file vanished or is damaged): back to the title, which says so, rather
## than Main's start trip to the demo street. Changes scene only when `main` is the current scene (the real game).
static func return_to_title(main: Node) -> void:
	TitleScreen.pending_notice = TitleScreen.LOAD_FAILED_NOTICE
	if not main.is_inside_tree() or main.get_tree().current_scene != main:
		push_warning("GameStart.return_to_title(): Main is not the current scene; not changing scene.")
		return
	main.get_tree().change_scene_to_file(SliceEndCard.TITLE_SCENE_PATH)


## Every save slot, the autosave first.
static func all_slots() -> Array[int]:
	var slots: Array[int] = [SaveManager.AUTOSAVE_SLOT]
	slots.append_array(SaveManager.MANUAL_SLOTS)
	return slots


## The newest READY or BACKUP slot in `summaries` (a backup loads too); on equal times the earlier entry wins,
## so the result never depends on anything but the summaries. NO_SLOT when none can be loaded.
static func newest_of(summaries: Array[SaveSlotSummary]) -> int:
	var best: SaveSlotSummary = null
	for summary: SaveSlotSummary in summaries:
		if summary == null or not (summary.status == SaveSlotSummary.Status.READY
				or summary.status == SaveSlotSummary.Status.BACKUP):
			continue
		if best == null or summary.saved_at_unix > best.saved_at_unix:
			best = summary
	return best.slot if best != null else NO_SLOT
