extends GdUnitTestSuite
## QA M14, scenario 6 (owner criterion 6: every advertised interaction works), in the real game from the title. In
## each story state reached by real play (the HQ at dusk; the quay at night; the hold with the keepers down; the
## counting-room with the ledger found; the HQ at dusk of night 2), every Interactable that is offered (present and
## enabled, with Enhanced Senses off, then the ones only Senses shows) is walked up to until it is the target, the
## prompt shows its verb, interact is pressed, and something visible must follow within a second: an inspect notice,
## a conversation with a line, a screen or menu, a location change, or a pick-up toast. Then it is closed the way a
## player would (notice paged, conversation played taking the last response, Esc for a screen). Doors and the bed are
## used last (one per state) since they leave the state; the rest of the doors are scenarios 1 and 3's.
## M14 F8 (agent W, owner 2026-11-08: prompt <=> action <=> visible result), on top: while the result is open the
## prompt is hidden; the result is the kind the object promises (an Inspectable a notice, an NpcHook a conversation, a
## SavePoint and the HQ stations a screen, the facility slot a screen or a notice); and after it is closed, if the object
## is still offered it is used again and must do something again ("Read again"), otherwise it is no longer the target
## when Adrian stands at it (its prompt has gone). Any failure is reported with the rest ("WRONG", "PROMPT", "STALE").
## Saves: user://test_saves/m14_qa/interactions; settings: user://test_settings/m14_qa/interactions.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/interactions"
const SETTINGS := "user://test_settings/m14_qa/interactions.cfg"
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN]

var _s: Session = null
var _d: Driver = null
## What happened since the last press: kind → detail.
var _events: Dictionary[String, String] = {}
## [state, node path, verb, result]
var _results: Array[Array] = []


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_d.watch_cards()
	EventBus.inspect_requested.connect(_on_inspect)
	EventBus.dialogue_started.connect(_on_dialogue)
	EventBus.menu_opened.connect(_on_menu)
	SceneRouter.transition_started.connect(_on_transition)
	_d.toast().displayed.connect(_on_toast)
	_results.clear()


func after_test() -> void:
	for pair: Array in [[EventBus.inspect_requested, _on_inspect], [EventBus.dialogue_started, _on_dialogue],
			[EventBus.menu_opened, _on_menu], [SceneRouter.transition_started, _on_transition]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])
	for entry: Array in _results:
		print("QA_M14 interact [%s] %s '%s' -> %s" % entry)
	await _s.stop()


func test_the_hq_at_dusk() -> void:
	await _walk("HQ dusk", ["DoorToQuay"], ["SavePoint", "Sleep"])


func test_the_quay_at_night() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_d.set_invulnerable(true)
	await _walk("quay night", ["DoorToHq", "DoorToWarehouse", "DoorToHatch"], ["SavePoint", "Bench"])


func test_the_hold_with_the_keepers_down() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_ok(await _d.hanne_tip() and await _d.docks_to_hatch())
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	await _walk("hold, keepers down", ["DoorToQuay", "DoorToHatch"], [])


func test_the_counting_room_with_the_ledger() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_ok(await _d.hanne_tip() and await _d.docks_to_hatch())
	_ok(await _d.free_and_find())
	await _walk("ledger found", ["DoorToQuay", "DoorToHatch"], [])


func test_the_hq_at_dusk_of_night_two() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	_ok(await _d.meet_factor("blackmail"))
	_ok(await _d.warehouse_to_hatch() and await _d.docks_to_hq())
	_ok(await _d.sleep() and await _d.close_report())
	_ok(await _d.wait_until(func() -> bool: return _d.end_card().is_open(), "the end card", 4000))
	_ok(await _d.card_choose(false))
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "control after the card"))
	await _walk("HQ dusk 2", ["DoorToQuay"], ["SavePoint", "Sleep"])


## Uses every offered interactable here except `leaving` (doors: recorded, not used) and `last` (used after the rest).
func _walk(state: String, leaving: Array[String], last: Array[String]) -> void:
	var here := _d.here()
	var done: Dictionary[Interactable, bool] = {}
	var silent := PackedStringArray()
	for pass_senses: bool in [false, true]:
		if pass_senses and not _d.senses().is_active():
			await _d.press(Driver.KEY_SENSES)
			await _d.physics_frames(8)
		var queue: Array[Interactable] = []
		var deferred: Array[Interactable] = []
		for node: Interactable in _offered():
			if done.has(node):
				continue
			if String(node.name) in leaving:
				_results.append([state, _short(node), node.verb, "door, not used here (scenarios 1, 3)"])
				done[node] = true
			elif String(node.name) in last:
				deferred.append(node)
			else:
				queue.append(node)
		queue.append_array(deferred)
		for node: Interactable in queue:
			if not is_instance_valid(node) or _d.here() != here or not _is_offered(node):
				continue
			done[node] = true
			var verb := node.verb
			var path := _short(node)
			var result := await _use(node)
			_results.append([state, path, verb, result])
			if _failed(result):
				silent.append("%s (%s)" % [_short(node), result])
				continue
			# F8: the second use. Still offered: it must do something again. Not offered: no longer the target.
			await _d.physics_frames(4)
			if not is_instance_valid(node) or _d.here() != here:
				continue
			if _is_offered(node):
				var again_verb := node.verb
				var again := await _use(node)
				_results.append([state, path + " (again)", again_verb, again])
				if _failed(again):
					silent.append("%s again (%s)" % [_short(node), again])
			elif await _still_the_target(node):
				var stale := "STALE: no longer offered, but still the target with the prompt '%s'" % _d.prompt().get_text()
				_results.append([state, path + " (after)", verb, stale])
				silent.append("%s (%s)" % [_short(node), stale])
		if pass_senses and _d.senses().is_active():
			await _d.press(Driver.KEY_SENSES)
	assert_array(Array(silent)).override_failure_message("[%s] offered but nothing happened: %s" % [state, silent]) \
			.is_empty()


## The interactables offered here now: present (shown, every PresenceCondition), enabled.
func _offered() -> Array[Interactable]:
	var found: Array[Interactable] = []
	var location: Location = SceneRouter.current_location()
	for node: Node in location.find_children("*", "Interactable", true, false):
		if _is_offered(node as Interactable):
			found.append(node as Interactable)
	return found


func _is_offered(node: Interactable) -> bool:
	if node == null or not node.can_interact() or not node.is_visible_in_tree():
		return false
	var at: Node = node
	while at != null and not at is Location:
		for child: Node in at.get_children():
			if child is PresenceCondition and not (child as PresenceCondition).is_present():
				return false
		at = at.get_parent()
	return true


## Walks up to `node` until it is the target, checks the prompt, presses interact and reads what followed.
func _use(node: Interactable) -> String:
	if not await _approach(node):
		return "UNREACHABLE: never the target (target '%s')" % _d.target_name()
	await _d.physics_frames(2)
	var prompt := _d.prompt().get_text()
	if not _d.prompt().visible or not prompt.contains(node.verb):
		return "NOTHING: the prompt shows '%s' (visible %s), not '%s'" % [prompt, _d.prompt().visible, node.verb]
	_events.clear()
	await _d.press(KEY_E)
	await _d.wait_until(func() -> bool: return not _events.is_empty(), "a result", 1500)
	_d.error = ""
	if _events.is_empty():
		return "NOTHING after '%s'" % prompt
	await _d.physics_frames(2)
	var result := ", ".join(_events.keys().map(func(k: String) -> String: return "%s %s" % [k, _events[k]]))
	var promised: Array[String] = _promised(node)
	if not promised.is_empty() and not promised.any(func(kind: String) -> bool: return _events.has(kind)):
		result = "WRONG: expected %s, got %s" % [" or ".join(promised), result]
	elif _d.prompt().visible and not _events.has("transition"):
		result = "PROMPT: '%s' still shown over %s" % [_d.prompt().get_text(), result]
	await _close()
	return result


## The results `node`'s kind promises (event kinds of _events); empty: not checked (doors are recorded, not used).
static func _promised(node: Interactable) -> Array[String]:
	if node is Inspectable:
		# M14 §4C G5: a document object opens its paper page (DocumentReader); anything else, the inspect notice.
		if not (node as Inspectable).document_item().is_empty():
			return ["document"]
		return ["notice"]
	if node is NpcHook:
		return ["conversation"]
	if node is FacilitySlot:
		return ["screen", "notice"]
	if node is SavePoint or node is OperationsBoardStation or node is RosterStation or node is MapTable:
		return ["screen"]
	if node is HqBed:
		return ["screen", "transition"]
	return []


static func _failed(result: String) -> bool:
	for prefix: String in ["NOTHING", "UNREACHABLE", "WRONG", "PROMPT", "STALE"]:
		if result.begins_with(prefix):
			return true
	return false


## Standing where it was used from (each side, as _approach does), is `node` still picked as the target?
func _still_the_target(node: Interactable) -> bool:
	for side: Vector2i in SIDES:
		_d.player().place_at(node.global_position - Vector2(side) * 10.0, side)
		await _d.physics_frames(3)
		if _d.interactor().target == node:
			return true
	return false


## Closes whatever opened, as a player would.
func _close() -> void:
	await _d.physics_frames(2)
	if _d.notice().is_open():
		await _d.read_notice()
	if _d.box().is_open():
		for i: int in 40:
			if not _d.box().is_open():
				break
			if _d.box().is_line_complete() and not _d.box().get_response_texts().is_empty():
				await _d.choose(_d.box().get_response_texts().size() - 1)
			else:
				await _d.press_and_settle(KEY_E)
	for i: int in 4:
		if _d.player().is_input_enabled() and not get_tree().paused:
			break
		await _d.press(KEY_ESCAPE)
		await _d.physics_frames(4)
	await _d.wait_settled()
	await _d.physics_frames(4)
	_d.error = ""


func _approach(node: Interactable) -> bool:
	for side: Vector2i in SIDES:
		_d.player().place_at(node.global_position - Vector2(side) * 20.0, side)
		await _d.physics_frames(2)
		var code: Key = Driver.DIRECTION_KEYS[side]
		_d.key(code, true)
		var reached: bool = false
		for i: int in 30:
			if _d.interactor().target == node:
				reached = true
				break
			await get_tree().physics_frame
		_d.key(code, false)
		await _d.physics_frames(2)
		if reached or _d.interactor().target == node:
			return true
	return false


func _short(node: Node) -> String:
	var location: Location = SceneRouter.current_location()
	return String(location.get_path_to(node)) if location != null and location.is_ancestor_of(node) else String(node.name)


func _on_inspect(lines: PackedStringArray) -> void:
	_events["notice"] = "(%d pages: '%s')" % [lines.size(), lines[0].left(50) if not lines.is_empty() else ""]


func _on_dialogue(character_id: StringName) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_events["conversation"] = "(%s: '%s')" % [character_id, _d.box().get_text().left(50)]


func _on_menu(menu_id: StringName) -> void:
	_events["screen"] = String(menu_id)
	if menu_id == DocumentReader.MENU_ID:
		var reader := _d.main.get_node_or_null(^"UI/DocumentReader") as DocumentReader
		_events["document"] = String(reader.get_item_id()) if reader != null else "?"



func _on_transition() -> void:
	_events["transition"] = "from %s" % _d.here()


func _on_toast(key: StringName) -> void:
	_events["toast"] = String(key)


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
