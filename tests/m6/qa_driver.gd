extends RefCounted
## QA M6 (test harness, not game code): plays the real main scene with injected key events, for
## qa_scenario_test.gd, the two-process restart harness (qa_restart/) and qa_capture.gd. Keys are sent
## through Input.parse_input_event with both the physical and the logical keycode, so the project's input
## map (physical WASD, E, Esc, F1) and Godot's ui_* actions (Enter, Tab) both see a real key press.
##
## `place_at` puts the player near a target between steps to save walking, as QA M5 did; every location
## change goes through a real door or edge exit, and every menu is driven by keys. Every wait is capped
## in real time (WAIT_MS) and records what it waited for in `error` instead of hanging. Each step returns
## true when it worked; the first failure is kept in `error`.

const STREET := &"loc_demo_street"
const STUDY := &"loc_demo_study"
const YARD := &"loc_demo_yard"
const REST := &"rest"
const REST_FEET := Vector2(100, 116)
const LAMPLIGHTER := &"char_demo_lamplighter"
const LETTER_FLAG := &"flag_demo_read_letter"
const FERRYMAN_FLAG := &"flag_demo_ferryman_called"
const THREAT_TAG := &"threatened_innocent"
const THREAT_PREFIX := "Come down off the ladder"
const WAIT_MS := 8000
const MOVE_KEYS: Array[Key] = [KEY_W, KEY_A, KEY_S, KEY_D]

var main: Node
var tree: SceneTree
## The first failure in words; "" while every step worked.
var error: String = ""
## SceneRouter.transition_started count.
var transitions: int = 0
## [slot, error] per SaveManager.save_finished / load_finished.
var saves: Array[Array] = []
var loads: Array[Array] = []


func _init(main_node: Node) -> void:
	main = main_node
	tree = Engine.get_main_loop() as SceneTree
	SceneRouter.transition_started.connect(_on_transition_started)
	SaveManager.save_finished.connect(_on_save_finished)
	SaveManager.load_finished.connect(_on_load_finished)


## Releases held keys and disconnects. Call before freeing the main scene.
func dispose() -> void:
	for code: Key in MOVE_KEYS:
		key(code, false)
	if SceneRouter.transition_started.is_connected(_on_transition_started):
		SceneRouter.transition_started.disconnect(_on_transition_started)
	if SaveManager.save_finished.is_connected(_on_save_finished):
		SaveManager.save_finished.disconnect(_on_save_finished)
	if SaveManager.load_finished.is_connected(_on_load_finished):
		SaveManager.load_finished.disconnect(_on_load_finished)


func fail(why: String) -> bool:
	if error.is_empty():
		error = why
	return false


# --- Lookups --------------------------------------------------------------------------------------------

func player() -> Player:
	return main.get(&"_player") as Player


func interactor() -> Interactor:
	return player().get_node(^"Interactor") as Interactor


func prompt() -> InteractionPrompt:
	return main.get_node(^"UI/InteractionPrompt") as InteractionPrompt


func box() -> DialogueBox:
	return main.get_node(^"UI/DialogueBox") as DialogueBox


func notice() -> InspectNotice:
	return main.get_node(^"UI/InspectNotice") as InspectNotice


func save_menu() -> SaveMenu:
	return main.get_node(^"UI/SaveMenu") as SaveMenu


func pause_menu() -> PauseMenu:
	return main.get_node(^"UI/PauseMenu") as PauseMenu


func load_menu() -> LoadMenu:
	return pause_menu().get_load_menu()


func debug_menu() -> DebugMenu:
	return main.get_node_or_null(^"UI/DebugMenu") as DebugMenu


func here() -> StringName:
	var location: Location = SceneRouter.current_location()
	return location.location_id if location != null else &""


func target_name() -> String:
	var target: Interactable = interactor().target
	return String(target.name) if target != null else ""


func npc(npc_name: StringName) -> Npc:
	return SceneRouter.current_location().get_sorted_root().get_node_or_null(NodePath(String(npc_name))) as Npc


## Every row of a slot menu as SlotRow.get_shown_text().
func row_texts(menu: SlotMenu) -> PackedStringArray:
	var texts := PackedStringArray()
	for i: int in 8:
		var row := menu.get_node_or_null(NodePath("Box/Row%d" % i)) as SlotRow
		if row == null:
			break
		texts.append(row.get_shown_text())
	return texts


# --- Input ----------------------------------------------------------------------------------------------

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


## One tap: down, two frames, up, two frames.
func press(code: Key) -> void:
	key(code, true)
	await frames(2)
	key(code, false)
	await frames(2)


func hold(code: Key, physics: int) -> void:
	key(code, true)
	await physics_frames(physics)
	key(code, false)
	await physics_frames(4)


## Types `text` as character events (no physical key, so no game action matches them).
func type_text(text: String) -> void:
	for i: int in text.length():
		var event := InputEventKey.new()
		event.unicode = text.unicode_at(i)
		event.pressed = true
		Input.parse_input_event(event)
		await frames(1)
		var release := event.duplicate() as InputEventKey
		release.pressed = false
		Input.parse_input_event(release)
		await frames(1)


# --- Waiting --------------------------------------------------------------------------------------------

func frames(count: int) -> void:
	for i: int in count:
		await tree.process_frame


func physics_frames(count: int) -> void:
	for i: int in count:
		await tree.physics_frame


## Polls `done` every frame for at most `limit_ms` of real time.
func wait_until(done: Callable, what: String, limit_ms: int = WAIT_MS) -> bool:
	var deadline: int = Time.get_ticks_msec() + limit_ms
	while Time.get_ticks_msec() < deadline:
		if bool(done.call()):
			return true
		await tree.process_frame
	return fail("timed out after %d ms waiting for %s" % [limit_ms, what])


func wait_settled() -> bool:
	return await wait_until(func() -> bool:
		return SceneRouter.current_location() != null and not SceneRouter.is_transitioning(), "a location")


## After a teleport the Interactor sees new overlaps only after a physics step or two.
func await_target(target: StringName, owner_npc: Npc = null) -> bool:
	for i: int in 30:
		var current: Interactable = interactor().target
		if current != null and current.name == target and (owner_npc == null or current.get_parent() == owner_npc):
			return true
		await tree.physics_frame
	return fail("the target is '%s', not %s" % [target_name(), target])


# --- Walking --------------------------------------------------------------------------------------------

func through_door(feet: Vector2, door: StringName, arrive: StringName) -> bool:
	player().place_at(feet, Vector2i.UP)
	await hold(KEY_W, 20)
	if not await await_target(door):
		return false
	await press(KEY_E)
	return await wait_until(func() -> bool: return here() == arrive and not SceneRouter.is_transitioning(),
			"arriving in %s" % arrive)


func street_to_study() -> bool:
	return await through_door(Vector2(456, 150), &"DoorToStudy", STUDY)


func study_to_street() -> bool:
	return await through_door(Vector2(328, 64), &"DoorToStreet", STREET)


func street_to_yard() -> bool:
	player().place_at(Vector2(912, 248), Vector2i.RIGHT)
	return await hold_until_transition(KEY_D, YARD)


func yard_to_street() -> bool:
	player().place_at(Vector2(40, 184), Vector2i.LEFT)
	return await hold_until_transition(KEY_A, STREET)


func hold_until_transition(code: Key, arrive: StringName) -> bool:
	var before: int = transitions
	key(code, true)
	var started: bool = await wait_until(func() -> bool: return transitions > before, "an exit")
	key(code, false)
	if not started:
		return false
	return await wait_until(func() -> bool: return here() == arrive and not SceneRouter.is_transitioning(),
			"arriving in %s" % arrive)


# --- The study ------------------------------------------------------------------------------------------

## In the study: reads the letter with the real Inspectable and pages the notice closed.
func read_letter() -> bool:
	player().place_at(Vector2(252, 172), Vector2i.UP)
	if not await await_target(&"InspectLetter"):
		return false
	await press(KEY_E)
	if not notice().is_open():
		return fail("the letter's notice did not open")
	for i: int in 6:
		if not notice().is_open():
			return true
		await press(KEY_E)
	return fail("the letter's notice did not close")


## In the study: stands at the `rest` spawn, walks up until the save point is the target ("Rest").
func walk_to_save_point() -> bool:
	player().place_at(REST_FEET, Vector2i.UP)
	await physics_frames(2)
	key(KEY_W, true)
	var reached: bool = false
	for i: int in 60:
		if interactor().target is SavePoint:
			reached = true
			break
		await tree.physics_frame
	key(KEY_W, false)
	await physics_frames(3)
	if not reached or not interactor().target is SavePoint:
		return fail("the save point never became the target (target '%s')" % target_name())
	return true


## Walks to the save point and presses interact: the autosave runs and the save menu opens.
func use_save_point() -> bool:
	if not await walk_to_save_point():
		return false
	await press(KEY_E)
	return await wait_until(save_menu().is_open, "the save menu")


# --- Menus ----------------------------------------------------------------------------------------------

## Moves a slot menu's selection to `index` with real up/down presses.
func select_row(menu: SlotMenu, index: int) -> bool:
	for i: int in 8:
		if menu.get_selected() == index:
			return true
		await press(KEY_S if menu.get_selected() < index else KEY_W)
	return fail("the selection stayed at %d, not %d" % [menu.get_selected(), index])


## In the save menu: saves to `slot`, confirming the overwrite when asked. True when "Saved." shows.
func save_to_slot(slot: int) -> bool:
	var menu: SaveMenu = save_menu()
	if not await select_row(menu, SaveManager.MANUAL_SLOTS.find(slot)):
		return false
	var before: int = saves.size()
	await press(KEY_E)
	if menu.is_confirming():
		await press(KEY_W)
		await press(KEY_E)
	if not await wait_until(func() -> bool: return saves.size() > before, "save_finished"):
		return false
	if menu.get_message() != "Saved.":
		return fail("the save menu says '%s'" % menu.get_message())
	return true


## Opens the pause menu with Esc, chooses Load, then loads row `index` (0 is the autosave). True when the
## load finished with OK.
func load_row(index: int) -> bool:
	if not pause_menu().is_open():
		await press(KEY_ESCAPE)
	if not pause_menu().is_open():
		return fail("Esc did not open the pause menu")
	for i: int in 4:
		if pause_menu().get_selected() >= PauseMenu.Item.LOAD:
			break
		await press(KEY_S)
	await press(KEY_E)
	if not load_menu().is_open():
		return fail("Load did not open the load menu")
	if not await select_row(load_menu(), index):
		return false
	var before: int = loads.size()
	await press(KEY_E)
	if not await wait_until(func() -> bool: return loads.size() > before, "load_finished"):
		return false
	if loads.back()[1] != OK:
		return fail("the load ended with %s" % error_string(loads.back()[1]))
	return await wait_settled()


# --- Dialogue -------------------------------------------------------------------------------------------

## Puts the player 20 px west of the NPC, walks into it and waits for its hook to be the target.
func face_npc(npc_name: StringName) -> bool:
	var who: Npc = npc(npc_name)
	if who == null:
		return fail("no %s here" % npc_name)
	player().place_at(who.global_position + Vector2(-20, 0), Vector2i.RIGHT)
	await hold(KEY_D, 20)
	return await await_target(&"NpcHook", who)


## In the yard: talks to the Lamplighter and takes the intimidating response (fearful, the choice tag and
## the Ferryman's flag), then pages to the end.
func threaten_lamplighter() -> bool:
	if not await face_npc(&"Lamplighter"):
		return false
	await press(KEY_E)
	if not box().is_open():
		return fail("the conversation did not open")
	if not await advance_to_choice():
		return false
	var texts: PackedStringArray = box().get_response_texts()
	var index: int = -1
	for i: int in texts.size():
		if texts[i].begins_with(THREAT_PREFIX):
			index = i
	if index < 0:
		return fail("no intimidating response in %s" % texts)
	if not await choose(index):
		return false
	return await finish_conversation()


func advance_to_choice() -> bool:
	for i: int in 12:
		if box().is_line_complete() and not box().get_response_texts().is_empty():
			return true
		await press_and_settle(KEY_E)
	return fail("no choice reached; the box shows '%s'" % box().get_text())


func choose(index: int) -> bool:
	for i: int in 6:
		if box().get_selected() >= index:
			break
		await press(KEY_S)
	if box().get_selected() != index:
		return fail("the response selection is %d, not %d" % [box().get_selected(), index])
	await press_and_settle(KEY_E)
	return true


func finish_conversation() -> bool:
	for i: int in 20:
		if not box().is_open():
			return true
		await press_and_settle(KEY_E)
	return fail("the conversation did not end; the box shows '%s'" % box().get_text())


func press_and_settle(code: Key) -> void:
	var before: Array = _box_snapshot()
	await press(code)
	await wait_until(func() -> bool: return _box_snapshot() != before, "the dialogue box to react", 3000)


func _box_snapshot() -> Array:
	return [box().is_open(), box().get_text(), box().is_line_complete(), box().get_selected()]


# --- Save files placed by hand --------------------------------------------------------------------------

const FIXTURES := "res://tests/m6/fixtures/"
const HAND_EDITED := "qa_hand_edited_save.json"
const BACKUP := "qa_backup_save.json"
const TOO_NEW := "qa_too_new_save.json"
## Only folders under here are ever written or deleted by QA (never user://saves).
const TEST_ROOT := "user://test_saves/"


static func fixture(file_name: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(FIXTURES + file_name)


## The QA corruption set, as a player's folder could hold it after crashes and hand edits:
## - autosave.json: a hand-edited, valid save (reordered sections, unknown keys), plus a leftover
##   autosave.json.tmp from an interrupted save (half a file);
## - slot_1.json: truncated JSON (the first half of a valid save), no backup;
## - slot_2.json: made by a newer version (save_version 99; 7 until M14 made 7 the current version);
## - slot_3.json: damaged, with a valid slot_3.json.bak (the backup fixture: the yard).
static func place_corruption_files(dir: String) -> bool:
	if not dir.begins_with(TEST_ROOT):
		return false
	DirAccess.make_dir_recursive_absolute(dir)
	var hand: PackedByteArray = fixture(HAND_EDITED)
	var backup: PackedByteArray = fixture(BACKUP)
	var ok: bool = not hand.is_empty() and not backup.is_empty()
	ok = write_bytes(dir.path_join("autosave.json"), hand) and ok
	ok = write_bytes(dir.path_join("autosave.json.tmp"), backup.slice(0, floori(backup.size() / 3.0))) and ok
	ok = write_bytes(dir.path_join("slot_1.json"), hand.slice(0, floori(hand.size() / 2.0))) and ok
	ok = write_bytes(dir.path_join("slot_2.json"), fixture(TOO_NEW)) and ok
	ok = write_bytes(dir.path_join("slot_3.json"), "{\"save_version\": 1, \"game_version\": \"0.1".to_utf8_buffer()) and ok
	ok = write_bytes(dir.path_join("slot_3.json.bak"), backup) and ok
	return ok


static func write_bytes(path: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var stored: bool = file.store_buffer(bytes)
	file.close()
	return stored


## Deletes the files (and empty sub-folders) in a QA save folder, then the folder. Refuses anything outside TEST_ROOT.
static func delete_dir(dir: String) -> void:
	if not dir.begins_with(TEST_ROOT) or dir.length() <= TEST_ROOT.length():
		push_error("qa_driver: refusing to delete %s" % dir)
		return
	var access := DirAccess.open(dir)
	if access == null:
		return
	for file_name: String in access.get_files():
		access.remove(file_name)
	# Empty folders a test placed (one level: a folder in a save file's place).
	for folder: String in access.get_directories():
		access.remove(folder)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


# --- Signals --------------------------------------------------------------------------------------------

func _on_transition_started() -> void:
	transitions += 1


func _on_save_finished(slot: int, result: Error) -> void:
	saves.append([slot, result])


func _on_load_finished(slot: int, result: Error) -> void:
	loads.append([slot, result])
