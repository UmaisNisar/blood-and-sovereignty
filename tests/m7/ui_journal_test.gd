extends GdUnitTestSuite
## The journal (M7 plan D8): `journal` opens it only when the player is free; it pauses and unpauses the tree;
## `journal`, `cancel` and `pause` close it with the M6 same-frame guards; quests in sections (active,
## completed, failed, each in registry order); the chosen quest's objectives with their done state and the
## optional mark; the items held; refreshing on `changed`; a box that never changes; and no numbers or approach
## names in any label. Uses a fake Quests and fixture registries; the last tests read the real autoloads.
## M14 (plan E2): the box is 600×320 with four tabs; the quests are the Objectives tab, whose details add the next
## step; the items held moved to the Pocket tab (tests/m14/guide_journal_test.gd covers the new tabs).
## M14 §4B F7 (agent J): the details are a mission sheet (title, status, next step, the main objectives, then the
## optional ones under an "Optional" heading instead of an "(optional)" suffix, then the purpose); each tab has its
## own fixed layout, so the box test checks each tab against itself.

const JOURNAL_SCENE := "res://ui/journal/journal.tscn"
const MAIN_SCENE := "res://core/main/main.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const BOX_SIZE := Vector2(600, 320)
const DIGITS := ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "%"]

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _quests: FakeQuests
var _transitioning: bool = false
var _opened: Array[StringName] = []
var _closed: Array[StringName] = []
var _saved_registry: QuestRegistry = null
var _used_real_quests: bool = false


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	GameState.reset()
	_transitioning = false
	_opened.clear()
	_closed.clear()
	EventBus.menu_opened.connect(_on_opened)
	EventBus.menu_closed.connect(_on_closed)
	_quests = FakeQuests.new()
	_quests.registry = Fixtures.quests()
	_layer = CanvasLayer.new()
	_layer.layer = 10
	get_tree().root.add_child(_layer)


func after_test() -> void:
	EventBus.menu_opened.disconnect(_on_opened)
	EventBus.menu_closed.disconnect(_on_closed)
	_layer.free()
	_quests.free()
	get_tree().paused = false
	GameState.reset()
	if _used_real_quests:
		Quests.registry = _saved_registry
		Quests.reset()
		_used_real_quests = false


func _on_opened(menu_id: StringName) -> void:
	_opened.append(menu_id)


func _on_closed(menu_id: StringName) -> void:
	_closed.append(menu_id)


func _journal() -> Journal:
	var journal := (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
	journal.quests = _quests
	journal.item_registry = Fixtures.items()
	journal.transition_check = func() -> bool: return _transitioning
	_layer.add_child(journal)
	return journal


## Lantern and seal active, river completed, ash failed, unstarted inactive.
func _set_mixed_state() -> void:
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	_quests.set_status(Fixtures.Q_SEAL, QuestStatus.ACTIVE)
	_quests.set_status(Fixtures.Q_RIVER, QuestStatus.COMPLETED)
	_quests.set_status(Fixtures.Q_ASH, QuestStatus.FAILED)
	_quests.set_done(Fixtures.Q_LANTERN, [&"obj_ask"])
	_quests.set_done(Fixtures.Q_RIVER, [&"obj_map"])
	_quests.set_approach(Fixtures.Q_LANTERN, Fixtures.APPROACH_IDS[0])


func _press_journal() -> void:
	await _keys.press_later(Journal.ACTION)


# --- Opening, pausing, closing ----------------------------------------------------------------------------

func test_journal_opens_it_pauses_the_tree_and_sends_the_menu_signal() -> void:
	var journal := _journal()
	assert_bool(journal.visible).is_false()
	assert_int(journal.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	await _press_journal()
	assert_bool(journal.is_open()).is_true()
	assert_bool(journal.visible).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_array(_opened).is_equal([&"journal"])


func test_journal_cancel_and_pause_each_close_it_and_unpause_once() -> void:
	var journal := _journal()
	for closer: StringName in [Journal.ACTION, &"cancel", &"pause"]:
		await _press_journal()
		assert_bool(journal.is_open()).override_failure_message("did not open before " + closer).is_true()
		await _keys.press_later(closer)
		assert_bool(journal.is_open()).override_failure_message(String(closer) + " did not close it").is_false()
		assert_bool(get_tree().paused).is_false()
	assert_array(_opened).is_equal([&"journal", &"journal", &"journal"])
	assert_array(_closed).is_equal([&"journal", &"journal", &"journal"])


func test_the_opening_press_and_a_second_press_in_the_same_frame_do_not_close_it() -> void:
	var journal := _journal()
	await _keys.next_frame()
	_keys.press(Journal.ACTION)
	_keys.press(Journal.ACTION)
	assert_bool(journal.is_open()).is_true()
	await _press_journal()
	assert_bool(journal.is_open()).is_false()


func test_it_leaves_an_already_paused_tree_paused() -> void:
	var journal := _journal()
	get_tree().paused = true
	journal.open()
	journal.close()
	assert_bool(get_tree().paused).is_true()


func test_it_does_not_open_while_a_dialogue_an_inspect_or_another_menu_is_up_or_during_a_transition() -> void:
	var journal := _journal()
	for blocker: String in ["dialogue", "inspect", "pause", "save", "load", "debug", "transition"]:
		_raise(blocker)
		assert_bool(journal.can_open()).override_failure_message("opens during " + blocker).is_false()
		await _press_journal()
		assert_bool(journal.is_open()).override_failure_message("opened during " + blocker).is_false()
		_lower(blocker)
		await _keys.next_frame()
		assert_bool(journal.can_open()).override_failure_message("still refused after " + blocker).is_true()
	assert_array(_opened.filter(func(id: StringName) -> bool: return id == &"journal")).is_empty()


func test_it_does_not_open_in_the_frame_a_blocker_closed() -> void:
	var journal := _journal()
	_raise("pause")
	await _keys.next_frame()
	_lower("pause")
	_keys.press(Journal.ACTION)
	assert_bool(journal.is_open()).is_false()
	await _press_journal()
	assert_bool(journal.is_open()).is_true()


func test_closing_it_blocks_the_pause_menu_for_that_frame_through_the_bus() -> void:
	var journal := _journal()
	var pause := (load("res://ui/menus/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	pause.transition_check = func() -> bool: return false
	_layer.add_child(pause)
	await _press_journal()
	assert_bool(pause.can_open()).is_false()
	await _keys.press_later(&"pause")  # Esc is pause and cancel: closes the journal, opens nothing
	assert_bool(journal.is_open()).is_false()
	assert_bool(pause.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_freeing_it_while_open_closes_it() -> void:
	var journal := _journal()
	journal.open()
	journal.free()
	assert_array(_closed).is_equal([&"journal"])
	assert_bool(get_tree().paused).is_false()


# --- What it shows ---------------------------------------------------------------------------------------

func test_quests_are_listed_active_then_completed_then_failed_in_registry_order() -> void:
	_set_mixed_state()
	var journal := _journal()
	journal.open()
	assert_array(journal.get_listed()).is_equal([Fixtures.Q_LANTERN, Fixtures.Q_SEAL, Fixtures.Q_RIVER,
			Fixtures.Q_ASH])
	assert_array(Array(journal.get_quest_texts())).is_equal(["Active", ">", "The Lantern Keeper", "A Broken Seal",
			"Completed", "Below the River", "Failed", "Ash and Ink"])


func test_the_first_quest_is_chosen_and_its_objectives_show_their_done_state_and_optional_mark() -> void:
	_set_mixed_state()
	var journal := _journal()
	journal.open()
	assert_str(String(journal.get_selected())).is_equal(String(Fixtures.Q_LANTERN))
	var details := Array(journal.get_detail_texts())
	assert_array(details).is_equal(["The Lantern Keeper", "Active", "Next: Follow the lamplighter", "Objectives",
			"[x] Ask the watchman", "[-] Follow the lamplighter", "Optional", "[-] Leave a gift at the shrine",
			"Find out who lights the lamps on the old bridge."])


func test_down_chooses_the_next_quest_and_shows_its_status_in_words() -> void:
	_set_mixed_state()
	var journal := _journal()
	await _press_journal()
	for i: int in 2:
		await _keys.press_later(&"move_down")
	assert_str(String(journal.get_selected())).is_equal(String(Fixtures.Q_RIVER))
	assert_array(Array(journal.get_detail_texts()).slice(0, 2)).is_equal(["Below the River", "Completed"])
	assert_array(Array(journal.get_detail_texts())).contains(["[x] Map the cellars"])
	for i: int in 3:
		await _keys.press_later(&"move_down")
	assert_str(String(journal.get_selected())).is_equal(String(Fixtures.Q_ASH))
	assert_str(journal.get_detail_texts()[1]).is_equal("Failed")
	await _keys.press_later(&"move_up")
	assert_str(String(journal.get_selected())).is_equal(String(Fixtures.Q_RIVER))


func test_before_a_route_is_recorded_every_open_objective_is_an_option_then_only_the_route_taken() -> void:
	var registry := QuestRegistry.new()
	registry.quests = [Fixtures.forked_quest()]
	_quests.registry = registry
	_quests.set_status(Fixtures.Q_FORK, QuestStatus.ACTIVE)
	var journal := _journal()
	journal.open()
	# Active, no route recorded: both routes' open objectives are the player's options.
	assert_array(_objective_lines(journal)).is_equal(["[-] Find the courier", "[-] Charm the clerk",
			"[-] Force the cabinet", "[-] Settle the matter", "[-] Light a candle"])
	_quests.set_approach(Fixtures.Q_FORK, Fixtures.APPROACH_IDS[0])
	_quests.set_done(Fixtures.Q_FORK, [&"obj_find"])
	_quests.notify()
	assert_array(_objective_lines(journal)).is_equal(["[x] Find the courier", "[-] Charm the clerk",
			"[-] Settle the matter", "[-] Light a candle"])
	# Progress on the other route stays visible (the player made it), still without naming a route.
	_quests.set_done(Fixtures.Q_FORK, [&"obj_find", &"obj_force"])
	_quests.notify()
	assert_array(_objective_lines(journal)).is_equal(["[x] Find the courier", "[-] Charm the clerk",
			"[x] Force the cabinet", "[-] Settle the matter", "[-] Light a candle"])


func test_a_quest_completed_by_one_route_never_lists_the_other_routes_open_objective() -> void:
	var registry := QuestRegistry.new()
	registry.quests = [Fixtures.forked_quest()]
	_quests.registry = registry
	_quests.set_status(Fixtures.Q_FORK, QuestStatus.COMPLETED)
	_quests.set_approach(Fixtures.Q_FORK, Fixtures.APPROACH_IDS[1])
	_quests.set_done(Fixtures.Q_FORK, [&"obj_find", &"obj_force", &"obj_settle"])
	var journal := _journal()
	journal.open()
	assert_array(_objective_lines(journal)).is_equal(["[x] Find the courier", "[x] Force the cabinet",
			"[x] Settle the matter", "[-] Light a candle"])


func test_a_failed_quest_with_no_route_recorded_lists_only_common_and_done_objectives() -> void:
	var registry := QuestRegistry.new()
	registry.quests = [Fixtures.forked_quest()]
	_quests.registry = registry
	_quests.set_status(Fixtures.Q_FORK, QuestStatus.FAILED)
	_quests.set_done(Fixtures.Q_FORK, [&"obj_charm"])
	var journal := _journal()
	journal.open()
	assert_array(_objective_lines(journal)).is_equal(["[-] Find the courier", "[x] Charm the clerk",
			"[-] Settle the matter", "[-] Light a candle"])


func test_the_not_done_mark_has_a_visible_glyph_between_its_brackets() -> void:
	assert_str(JournalView.NOT_DONE.strip_edges()).is_equal("[-]")
	assert_str(JournalView.DONE.strip_edges()).is_equal("[x]")


func test_items_held_are_listed_by_name_and_description_in_registry_order() -> void:
	_set_mixed_state()
	GameState.add_item(Fixtures.ITEM_GLOVE)
	GameState.add_item(Fixtures.ITEM_KEY)
	GameState.add_item(&"item_test_not_registered")
	var journal := _journal()
	journal.open()
	assert_array(Array(journal.get_detail_texts())).not_contains(["Brass key"])  # M14: the Pocket's
	journal.set_tab(Journal.POCKET)
	assert_array(journal.get_listed()).is_equal([Fixtures.ITEM_KEY, Fixtures.ITEM_GLOVE])
	assert_array(Array(journal.get_quest_texts())).is_equal([">", "Brass key", "Torn glove"])
	assert_array(Array(journal.get_detail_texts())).contains(["Brass key", "Cold, heavy, and too clean for its age."])


func test_with_nothing_to_show_it_says_so_in_words() -> void:
	var journal := _journal()
	journal.open()
	assert_array(journal.get_listed()).is_empty()
	assert_array(Array(journal.get_quest_texts())).is_equal(["Nothing yet."])
	assert_array(Array(journal.get_detail_texts())).is_equal(["Nothing to do yet."])
	journal.set_tab(Journal.POCKET)
	assert_array(Array(journal.get_quest_texts())).is_equal(["Nothing held."])


func test_it_refreshes_on_quests_changed_and_game_state_changed_while_open() -> void:
	_set_mixed_state()
	var journal := _journal()
	journal.open()
	_quests.set_done(Fixtures.Q_LANTERN, [&"obj_ask", &"obj_follow"])
	_quests.set_status(Fixtures.Q_UNSTARTED, QuestStatus.ACTIVE)
	_quests.notify()
	assert_array(journal.get_listed()).contains([Fixtures.Q_UNSTARTED])
	assert_array(Array(journal.get_detail_texts())).contains(["[x] Follow the lamplighter"])
	assert_str(String(journal.get_selected())).is_equal(String(Fixtures.Q_LANTERN))
	journal.set_tab(Journal.POCKET)
	GameState.add_item(Fixtures.ITEM_LETTER)
	assert_array(Array(journal.get_detail_texts())).contains(["Resealed letter"])


func test_it_ignores_changes_while_closed_and_reads_them_when_it_opens() -> void:
	var journal := _journal()
	journal.open()
	journal.close()
	_set_mixed_state()
	_quests.notify()
	assert_array(journal.get_listed()).is_empty()
	journal.open()
	assert_int(journal.get_listed().size()).is_equal(4)


func test_interact_moves_into_the_details_where_up_and_down_scroll_and_back_out() -> void:
	_set_mixed_state()
	_quests.registry.find(Fixtures.Q_LANTERN).summary = "A long summary that needs scrolling. ".repeat(30)
	var journal := _journal()
	await _press_journal()
	# M14 addendum 3 (G5): the key offers what it does: this sheet is longer than its page, so "Scroll", never "Read"
	# (known once the sheet's layout settles, at the end of the frame it opened in).
	await _keys.wait_until(func() -> bool: return journal.get_hint().ends_with("[E] Scroll  [Esc] Close"))
	assert_str(journal.get_hint()).ends_with("[E] Scroll  [Esc] Close")
	await _keys.press_later(&"interact")
	assert_bool(journal.is_in_details()).is_true()
	assert_str(journal.get_hint()).ends_with("[E] List  [Esc] Back")
	var scroll := journal.get_node(^"Box/DetailScroll") as ScrollContainer
	await _keys.wait_until(func() -> bool: return scroll.get_v_scroll_bar().max_value > scroll.size.y)
	await _keys.press_later(&"move_down")
	assert_int(scroll.scroll_vertical).is_equal(MenuStyle.ROW_PITCH)
	assert_str(String(journal.get_selected())).is_equal(String(Fixtures.Q_LANTERN))  # the list didn't move
	await _keys.press_later(&"interact")
	assert_bool(journal.is_in_details()).is_false()
	await _keys.press_later(&"move_down")
	assert_str(String(journal.get_selected())).is_equal(String(Fixtures.Q_SEAL))
	assert_int(scroll.scroll_vertical).is_equal(0)


func test_the_box_never_changes_whatever_it_shows() -> void:
	var journal := _journal()
	journal.open()
	await _keys.next_frame()
	var rects: Dictionary[StringName, Array] = {}
	for tab: StringName in Journal.TABS:
		journal.set_tab(tab)
		await _keys.next_frame()
		rects[tab] = _rects(journal)
	journal.set_tab(Journal.OBJECTIVES)
	assert_vector((journal.get_node(^"Box") as Control).size).is_equal(BOX_SIZE)
	assert_vector((journal.get_node(^"Box") as Control).get_global_rect().get_center()).is_equal(Vector2(320, 180))
	# Long content: many quests, a long summary, every item.
	var registry := Fixtures.quests()
	for i: int in 30:
		var objectives: Array[ObjectiveData] = [Fixtures.objective(&"obj_long", "A very long objective ".repeat(6))]
		registry.quests.append(Fixtures.quest(StringName("quest_test_extra_%s" % char(65 + i)),
				"An extra quest with a title far too long for its row", "Summary ".repeat(80), objectives))
	_quests.registry = registry
	for quest: QuestData in registry.quests:
		_quests.set_status(quest.id, QuestStatus.ACTIVE)
	for id: StringName in [Fixtures.ITEM_KEY, Fixtures.ITEM_LETTER, Fixtures.ITEM_GLOVE]:
		GameState.add_item(id)
	_quests.notify()
	for tab: StringName in Journal.TABS:  # M14: every tab keeps the box and its own panes
		journal.set_tab(tab)
		await _keys.next_frame()
		assert_array(_rects(journal)).override_failure_message(String(tab)).is_equal(rects[tab])
	journal.set_tab(Journal.OBJECTIVES)
	for i: int in 3:
		await _keys.next_frame()
	assert_array(_rects(journal)).is_equal(rects[Journal.OBJECTIVES])
	for i: int in 40:
		await _keys.press_later(&"move_down")
	await _keys.next_frame()
	assert_array(_rects(journal)).is_equal(rects[Journal.OBJECTIVES])


func test_no_label_shows_a_number_a_percentage_or_an_approach() -> void:
	_set_mixed_state()
	for id: StringName in [Fixtures.ITEM_KEY, Fixtures.ITEM_LETTER, Fixtures.ITEM_GLOVE]:
		GameState.add_item(id)
	var journal := _journal()
	await _press_journal()
	for quest_id: StringName in journal.get_listed():
		for side: StringName in [&"move_down", &"interact", &"interact"]:
			for label: Node in journal.find_children("*", "Label", true, false):
				var text: String = (label as Label).text
				for digit: String in DIGITS:
					assert_bool(text.contains(digit)).override_failure_message("'%s' has '%s'" % [text, digit]).is_false()
				for approach_id: StringName in Fixtures.APPROACH_IDS:
					assert_bool(text.contains(String(approach_id))).override_failure_message(text).is_false()
			await _keys.press_later(side)


# --- With the real autoloads -----------------------------------------------------------------------------

func test_it_reads_the_real_quests_autoload_and_follows_its_changes() -> void:
	_use_real_quests(Fixtures.quests())
	var journal := (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
	journal.item_registry = Fixtures.items()
	journal.transition_check = func() -> bool: return false
	_layer.add_child(journal)
	journal.open()
	assert_array(Array(journal.get_quest_texts())).is_equal(["Nothing yet."])
	_apply([_effect(StoryEffectData.Type.START_QUEST, Fixtures.Q_SEAL)])
	_apply([_effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, Fixtures.Q_SEAL, &"obj_find"),
			_effect(StoryEffectData.Type.GIVE_ITEM, Fixtures.ITEM_LETTER)])
	assert_array(journal.get_listed()).is_equal([Fixtures.Q_SEAL])
	var details := Array(journal.get_detail_texts())
	assert_array(details).contains(["[x] Find the letter", "[-] Confront the courier"])
	journal.set_tab(Journal.POCKET)
	assert_array(journal.get_listed()).is_equal([Fixtures.ITEM_LETTER])
	journal.close()


func test_the_real_registries_load_when_nothing_is_injected() -> void:
	_use_real_quests(null)
	var journal := (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
	journal.transition_check = func() -> bool: return false
	_layer.add_child(journal)
	journal.open()
	journal.set_tab(Journal.POCKET)
	assert_array(Array(journal.get_quest_texts())).is_equal(["Nothing held."])
	journal.close()


# --- Helpers --------------------------------------------------------------------------------------------

## The objective lines of the details pane, in order.
func _objective_lines(journal: Journal) -> Array[String]:
	var lines: Array[String] = []
	for text: String in journal.get_detail_texts():
		if text.begins_with(JournalView.DONE) or text.begins_with(JournalView.NOT_DONE):
			lines.append(text)
	return lines


func _rects(journal: Journal) -> Array:
	var rects: Array = []
	for path: NodePath in [^"Box", ^"Box/Title", ^"Box/Hint", ^"Box/QuestScroll", ^"Box/DetailScroll"]:
		rects.append((journal.get_node(path) as Control).get_global_rect())
	return rects


func _use_real_quests(registry: QuestRegistry) -> void:
	_saved_registry = Quests.registry
	_used_real_quests = true
	Quests.registry = registry
	Quests.reset()


func _apply(effects: Array[StoryEffectData]) -> void:
	GameState.apply_effects(effects, &"test")


func _effect(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	effect.value = value
	return effect


func _raise(blocker: String) -> void:
	match blocker:
		"dialogue":
			EventBus.dialogue_started.emit(&"char_test")
		"inspect":
			EventBus.inspect_requested.emit(PackedStringArray(["One."]))
		"transition":
			_transitioning = true
		_:
			EventBus.menu_opened.emit(StringName(blocker))


func _lower(blocker: String) -> void:
	match blocker:
		"dialogue":
			EventBus.dialogue_ended.emit(&"char_test")
		"inspect":
			EventBus.inspect_closed.emit()
		"transition":
			_transitioning = false
		_:
			EventBus.menu_closed.emit(StringName(blocker))
