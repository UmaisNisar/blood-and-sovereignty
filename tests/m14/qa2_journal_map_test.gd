extends GdUnitTestSuite
## QA M14 Addendum 2 (plan §4B F6, F7, F10): the journal and the map in the real game from the title, with real
## content (the packet read, the board planned, the tally slip picked up on the quay).
## - Every journal tab opens and is navigable by keyboard (J, A/D, W/S, E, Esc) and by gamepad events (Back,
##   d-pad, left stick, A, B): each tab shows its own content, up/down move the choice, accept enters and back
##   leaves the reading pane (or the map), the key hint follows the device.
## - Notes: an unread note carries the new mark until it has been on show and the player moved on, then its
##   `flag_read_<item>` is set (and only for registered flags).
## - Text overflow (F10, tests/m14/fixtures/ui_overflow.gd) on every journal tab (list and reading pane), the map
##   screen on every target, the HUD on the quay, a townsperson's dialogue and the bench's save menu.
## - The map from the chart table: d-pad and left-stick events move the selection, a mouse click selects the place
##   under it, Page Down / Page Up and the right stick scroll the info column (when it is taller than its view),
##   one mission ring only; the journal's Map tab takes the d-pad after A and gives it back on B.
## Saves: user://test_saves/m14_qa/qa2_journal; settings: user://test_settings/m14_qa/qa2_journal.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const UiOverflow := preload("res://tests/m14/fixtures/ui_overflow.gd")
const SAVE_DIR := "user://test_saves/m14_qa/qa2_journal"
const SETTINGS := "user://test_settings/m14_qa/qa2_journal.cfg"
const PAD_BACK := JOY_BUTTON_BACK
const PAD_A := JOY_BUTTON_A
const PAD_B := JOY_BUTTON_B

var _s: Session = null
var _d: Driver = null
var _overflow: PackedStringArray = []


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_overflow.clear()
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	await _d.inspect("InspectTallySlip")
	await _d.drain_cards(15000)
	_check("HUD on the quay", _d.main.get_node(^"UI") as CanvasLayer)
	# A townsperson's line, checked while it shows.
	var fishwife := _d.node("Fishwife") as Npc
	if fishwife != null and await _d.approach_npc(fishwife):
		await _d.press(Driver.KEY_INTERACT)
		await _d.wait_until(func() -> bool: return _d.box().visible, "the fishwife's line", 3000)
		await _d.frames(30)
		_check("dialogue (fishwife)", _d.box())
		await _d.finish_conversation()
	# The bench's save menu.
	if await _d.reach(Driver.DOCKS_BENCH, &"SavePoint"):
		await _d.press(KEY_E)
		if await _d.wait_until(_d.save_menu().is_open, "the bench's save menu"):
			await _d.frames(4)
			_check("save menu", _d.save_menu())
			await _d.close_save_menu()
	_ok(await _d.docks_to_hq())


func after_test() -> void:
	await _s.stop()


func test_every_journal_tab_by_keyboard_and_gamepad_with_read_marks_and_no_overflow() -> void:
	# Keyboard.
	var seen_keys := await _walk_tabs(false)
	_ok(await _d.journal_close())
	# Gamepad (Back opens it).
	await _d.pad_tap_button(PAD_BACK)
	_ok(await _d.wait_until(_d.journal().is_open, "Back to open the journal", 2000))
	var seen_pad := await _walk_tabs(true)
	await _d.pad_tap_button(PAD_BACK)
	_ok(await _d.wait_until(func() -> bool: return not _d.journal().is_open(), "Back to close the journal", 2000))
	print("QA2 journal by keys: %s" % [seen_keys])
	print("QA2 journal by pad: %s" % [seen_pad])
	print("QA2 overflow problems: %s" % [_overflow])
	assert_array(seen_keys.keys()).contains_exactly(Journal.TABS)
	assert_array(seen_pad.keys()).contains_exactly(Journal.TABS)
	assert_array(Array(_overflow)).is_empty()


func test_notes_new_marks_turn_read_only_after_being_on_show() -> void:
	var flags := load("res://content/story/flag_registry.tres") as IdRegistry
	# M14 review (G5): the desk conversation now marks the letter read, so this test unreads it to watch the Notes rule.
	GameState.clear_flag(JournalItemsView.read_flag(&"item_slice_contact_note"))
	await _d.press(Driver.KEY_JOURNAL)
	_ok(await _d.wait_until(_d.journal().is_open, "the journal", 2000))
	var unread_at_open: Array = []
	for id: StringName in [&"item_slice_contact_note"]:
		if JournalItemsView.is_unread(id, flags):
			unread_at_open.append(id)
	_ok(await _d.journal_tab(Journal.NOTES))
	var notes := _d.journal().get_listed()
	var on_show: StringName = _d.journal().get_selected()
	var new_while_on_show: bool = JournalItemsView.is_unread(on_show, flags)
	await _d.press(KEY_D)  # straight on to Pocket: passing through is not reading
	var new_after_glance: bool = JournalItemsView.is_unread(on_show, flags)
	await _d.press(KEY_A)  # back to Notes, kept on show for the journal's read_after_seconds
	var since: int = Time.get_ticks_msec()
	await _d.wait_until(func() -> bool:
		return Time.get_ticks_msec() - since > int(_d.journal().read_after_seconds * 1000.0) + 150, "reading time", 4000)
	await _d.press(KEY_D)
	var new_after_reading: bool = JournalItemsView.is_unread(on_show, flags)
	var unregistered: Array = notes.filter(func(id: StringName) -> bool:
		return not flags.ids.has(JournalItemsView.read_flag(id)))
	print("QA2 notes %s; new at open %s; %s new while on show %s, after a glance %s, after %.1f s on show %s; flag set %s; unregistered %s"
			% [notes, unread_at_open, on_show, new_while_on_show, new_after_glance, _d.journal().read_after_seconds,
			new_after_reading, GameState.has_flag(JournalItemsView.read_flag(on_show)), unregistered])
	_ok(await _d.journal_close())
	assert_array(notes).contains([&"item_slice_contact_note"])
	assert_bool(new_while_on_show).override_failure_message("the note was read before being on show").is_true()
	assert_bool(new_after_glance).override_failure_message("a glance marked it read").is_true()
	assert_bool(new_after_reading).override_failure_message("still new after being on show and moving on").is_false()
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(on_show))).is_true()


func test_the_map_by_gamepad_mouse_and_page_keys_with_one_ring_and_no_overflow() -> void:
	_ok(await _d.use("MapTableStation"))
	_ok(await _d.wait_until(func() -> bool: return _d.map_screen().get_map().is_visible_in_tree(), "the map", 2000))
	var map := _d.map_screen().get_map()
	var start: StringName = map.get_selected()
	# D-pad and the left stick.
	var dpad: Array[StringName] = [start]
	for button: JoyButton in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP]:
		await _d.pad_tap_button(button)
		await _d.frames(2)
		dpad.append(map.get_selected())
	var stick: Array[StringName] = [map.get_selected()]
	for axis: Array in [[JOY_AXIS_LEFT_X, 1.0], [JOY_AXIS_LEFT_Y, 1.0], [JOY_AXIS_LEFT_X, -1.0], [JOY_AXIS_LEFT_Y, -1.0]]:
		_d.pad_axis(axis[0] as JoyAxis, axis[1] as float)
		await _d.physics_frames(3)
		_d.pad_axis(axis[0] as JoyAxis, 0.0)
		await _d.physics_frames(6)
		stick.append(map.get_selected())
	print("QA2 map d-pad path %s; stick path %s; hint '%s'" % [dpad, stick, _d.map_screen().get_hint()])
	assert_int(_distinct(dpad)).is_greater_equal(2)
	assert_int(_distinct(stick)).is_greater_equal(2)
	# Every target: the info fits or scrolls, and the screen has no overflow.
	var knowledge := map.get_knowledge()
	var scrolled: Array[String] = []
	for id: StringName in knowledge.targets():
		map.select(id)
		await _d.frames(2)
		_check("map %s" % id, _d.map_screen())
		if map.get_info_height() > map.get_info_view_height() + 0.5:
			var scroll := map.find_child("Scroll", true, false) as ScrollContainer
			var before: int = scroll.scroll_vertical
			await _d.press(KEY_PAGEDOWN)
			var down: int = scroll.scroll_vertical
			_d.pad_axis(JOY_AXIS_RIGHT_Y, -1.0)
			await _d.physics_frames(3)
			_d.pad_axis(JOY_AXIS_RIGHT_Y, 0.0)
			await _d.press(KEY_PAGEUP)
			scrolled.append("%s %d->%d->%d" % [id, before, down, scroll.scroll_vertical])
	print("QA2 map targets %d; info taller than its view: %s" % [knowledge.targets().size(), scrolled])
	# A mouse click on a known place selects it (pushed to the viewport at the place's canvas position).
	var place: MapPlaceData = null
	for each: MapPlaceData in knowledge.known_places():
		if each.id != map.get_selected():
			place = each
	var canvas := map.get_map_canvas()
	var clicked: StringName = &""
	if place != null:
		map.select(knowledge.targets().keys()[0])
		var local: Vector2 = MapCanvas.footprint(place).get_center()
		var at: Vector2 = canvas.get_global_transform_with_canvas() * local
		for pressed: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = pressed
			click.position = at
			click.global_position = at
			get_viewport().push_input(click, true)
			await _d.frames(2)
		clicked = map.get_selected()
	print("QA2 map click on %s -> %s; the one ring (destination) %s; missions listed %d" % [
			place.id if place != null else &"", clicked, knowledge.destination, knowledge.missions.size()])
	# The ring: one place at most, never home (the warehouse is not known yet, so it rings the quay).
	assert_bool(knowledge.destination in knowledge.targets()).is_true()
	assert_str(String(knowledge.destination)).is_not_equal("place_hq")
	assert_object(place).is_not_null()
	assert_str(String(clicked)).is_equal(String(place.id if place != null else &""))
	await _d.press(KEY_ESCAPE)
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "the map to close", 2000))
	# The journal's Map tab by gamepad: A hands it the d-pad, B takes it back.
	await _d.pad_tap_button(PAD_BACK)
	_ok(await _d.wait_until(_d.journal().is_open, "the journal", 2000))
	for i: int in Journal.TABS.size():
		if _d.journal().get_tab() == Journal.MAP:
			break
		await _d.pad_tap_button(JOY_BUTTON_DPAD_RIGHT)
		await _d.frames(2)
	assert_str(String(_d.journal().get_tab())).is_equal(String(Journal.MAP))
	await _d.pad_tap_button(PAD_A)
	_ok(await _d.wait_until(_d.journal().is_map_focused, "the map to take the pad", 2000))
	var host := _d.journal().get_map_host()
	var jmap := host.find_children("*", "GravenholmMap", true, false)[0] as GravenholmMap
	var before: StringName = jmap.get_selected()
	var moved: Array[StringName] = []
	for button: JoyButton in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]:
		await _d.pad_tap_button(button)
		await _d.frames(2)
		moved.append(jmap.get_selected())
	var tab_after_moves: StringName = _d.journal().get_tab()
	_check("journal map", _d.journal())
	await _d.pad_tap_button(PAD_B)
	await _d.frames(2)
	var focused_after_b: bool = _d.journal().is_map_focused()
	print("QA2 journal map by pad: from %s through %s, tab %s, focused after B %s" % [before, moved, tab_after_moves,
			focused_after_b])
	assert_bool(moved.any(func(id: StringName) -> bool: return id != before)).is_true()
	assert_str(String(tab_after_moves)).is_equal(String(Journal.MAP))
	assert_bool(focused_after_b).is_false()
	assert_bool(_d.journal().is_open()).is_true()
	_ok(await _d.journal_close())
	print("QA2 overflow problems: %s" % [_overflow])
	assert_array(Array(_overflow)).is_empty()


## Visits every tab from the first with the device's left/right; on each, down/up and accept/back. Returns
## tab → a summary of what it showed. The journal must be open (opened here by J for the keyboard).
func _walk_tabs(pad: bool) -> Dictionary:
	if not _d.journal().is_open():
		await _d.press(Driver.KEY_JOURNAL)
		_ok(await _d.wait_until(_d.journal().is_open, "the journal", 2000))
	var seen: Dictionary = {}
	for guard: int in Journal.TABS.size():
		await _left(pad)
	assert_str(String(_d.journal().get_tab())).is_equal(String(Journal.OBJECTIVES))
	for index: int in Journal.TABS.size():
		var tab: StringName = _d.journal().get_tab()
		await _d.frames(2)
		var hint: String = _d.journal().get_hint()
		var texts := _texts(tab)
		_check("journal %s (%s)" % [tab, "pad" if pad else "keys"], _d.journal())
		var listed := _d.journal().get_listed()
		var first: StringName = _d.journal().get_selected()
		var card_before: int = _ability_card()
		await _down(pad)
		var after_down: StringName = _d.journal().get_selected()
		var card_after: int = _ability_card()
		await _up(pad)
		var card_back: int = _ability_card()
		await _accept(pad)
		var entered: bool = _d.journal().is_in_details() or _d.journal().is_map_focused()
		if entered:
			_check("journal %s reading pane" % tab, _d.journal())
		if entered:
			await _back(pad)
		var left_pane: bool = not _d.journal().is_in_details() and not _d.journal().is_map_focused()
		var still_open: bool = _d.journal().is_open()
		seen[tab] = "%d lines, listed %d, down %s->%s, card %d->%d->%d, entered %s, back out %s, open %s, hint '%s'" % [
				texts.size(), listed.size(), first, after_down, card_before, card_after, card_back, entered, left_pane, still_open,
				hint]
		assert_int(texts.size()).override_failure_message("%s shows nothing" % tab).is_greater(0)
		assert_bool(still_open).override_failure_message("back closed the journal on %s" % tab).is_true()
		assert_bool(left_pane).override_failure_message("back left %s's pane open" % tab).is_true()
		if listed.size() >= 2:
			assert_str(String(after_down)).override_failure_message("down did nothing on %s" % tab) \
					.is_not_equal(String(first))
		if tab == Journal.ABILITIES:
			assert_int(card_after).override_failure_message("down did not move the ability card").is_not_equal(card_before)
		# Addendum 3 (G5): accept only does something real (the map takes the arrows; a long note turns a page; a
		# long card scrolls), so Notes and Pocket are no longer "entered", and nothing offers a bare "Read".
		if tab == Journal.MAP:
			assert_bool(entered).override_failure_message("accept did not enter %s" % tab).is_true()
		assert_str(hint).override_failure_message("a Read on %s" % tab).not_contains("Read")
		if index < Journal.TABS.size() - 1:
			await _right(pad)
			assert_str(String(_d.journal().get_tab())).is_equal(String(Journal.TABS[index + 1]))
	return seen


func _texts(tab: StringName) -> PackedStringArray:
	match tab:
		Journal.OBJECTIVES:
			return _d.journal().get_quest_texts()
		Journal.ABILITIES:
			return _d.journal().get_abilities_texts()
		Journal.MAP:
			return _d.journal().get_map_texts()
	var texts := _d.journal().get_quest_texts()
	texts.append_array(_d.journal().get_detail_texts())
	return texts


func _ability_card() -> int:
	var page: Control = _d.journal().get_abilities_host().get_page()
	return int(page.call(&"get_selected")) if page != null and page.has_method(&"get_selected") else -1


func _left(pad: bool) -> void:
	await _d.menu_left(pad)


func _right(pad: bool) -> void:
	await _d.menu_right(pad)


func _up(pad: bool) -> void:
	await _d.menu_up(pad)


func _down(pad: bool) -> void:
	await _d.menu_down(pad)


func _accept(pad: bool) -> void:
	await _d.menu_accept(pad)


func _back(pad: bool) -> void:
	await _d.menu_back(pad)


func _check(what: String, root: Node) -> void:
	var control := root as Control
	if control != null:
		for line: String in UiOverflow.problems(control):
			_overflow.append("%s: %s" % [what, line])
		return
	for child: Node in root.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			for line: String in UiOverflow.problems(child as Control):
				_overflow.append("%s: %s" % [what, line])


func _distinct(ids: Array[StringName]) -> int:
	var found: Dictionary = {}
	for id: StringName in ids:
		found[id] = true
	return found.size()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
