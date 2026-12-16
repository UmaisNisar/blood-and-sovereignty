extends GdUnitTestSuite
## The M14 journal (plan E2, E3; R1, R3, R12, R13, R20): four tabs chosen with left and right; Objectives shows the
## active quest's purpose, its next step and tonight's planned operation with where it is (or what to do now);
## Notes lists every held document and shows its full text, again whenever the journal opens; Pocket lists the held
## evidence and keys with what each is, why it matters and where it was found; Map hosts agent M's map control (or
## a placeholder) and hands it the arrows on `interact` until `cancel`. A box that never changes; no digits.
## M14 §4B F7 (agent J): each tab now has its own layout (tests/m14/journal_tabs_test.gd), so the panes are fixed
## per tab rather than shared; the mission sheet puts the next step and the objectives before the context; the
## Pocket's card labels its fields; a note's page drops the kind word (every note is a document).
## Fake Quests and NightCycle (the M7 and M9 fixtures); a fake map scene.

const JOURNAL_SCENE := "res://ui/journal/journal.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const FAKE_MAP := "res://tests/m14/fixtures/guide_fake_map.tscn"
const DOC_REPORT := &"item_test_report"
const DOC_UNREAD := &"item_test_unread"
const DIGIT := "[0-9%]"

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _quests: FakeQuests
var _cycle: Fakes.FakeNightCycle


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	GameState.reset()
	_quests = FakeQuests.new()
	_quests.registry = Fixtures.quests()
	_cycle = Fakes.FakeNightCycle.new()
	_cycle.phase = NightPhase.NIGHT
	_cycle.operation_registry.operations = Fakes.demo_operations()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_layer.add_child(_cycle)


func after_test() -> void:
	_layer.free()
	_quests.free()
	get_tree().paused = false
	GameState.reset()


func _items() -> ItemRegistry:
	var registry := Fixtures.items()
	registry.items[0].purpose = "It opens the chandler's back room."
	registry.items[0].found_at = "Under the crane on the quay"
	var report := Fixtures.item(DOC_REPORT, "The contact's report", ItemData.Kind.DOCUMENT, "A short report.")
	report.body = "First line of the report.\nPress {interact} at the hatch.\n" + "More of it. ".repeat(80) \
			+ "\nThe last line."
	report.purpose = "Where the people are held."
	var unread := Fixtures.item(DOC_UNREAD, "A page never found", ItemData.Kind.DOCUMENT, "Not held.")
	unread.body = "Nobody reads this."
	registry.items.append_array([report, unread])
	return registry


func _journal(map_path: String = "res://tests/m14/fixtures/no_such_map.tscn") -> Journal:
	var journal := (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
	journal.quests = _quests
	journal.item_registry = _items()
	journal.night_cycle = _cycle
	journal.location_registry = Fakes.locations()
	journal.transition_check = func() -> bool: return false
	_layer.add_child(journal)
	journal.get_map_host().scene_path = map_path
	return journal


# --- Tabs ------------------------------------------------------------------------------------------------

func test_it_opens_on_objectives_and_left_and_right_walk_the_four_tabs_without_wrapping() -> void:
	var journal := _journal()
	await _keys.press_later(Journal.ACTION)
	assert_str(String(journal.get_tab())).is_equal("objectives")
	var seen: Array[StringName] = [journal.get_tab()]
	for i: int in 5:
		await _keys.press_later(&"move_right")
		seen.append(journal.get_tab())
	assert_array(seen).is_equal([&"objectives", &"notes", &"pocket", &"abilities", &"map", &"map"])
	await _keys.press_later(&"move_left")
	assert_str(String(journal.get_tab())).is_equal("abilities")
	assert_str(journal.get_hint()).contains("Tabs")
	await _keys.press_later(&"move_left")
	assert_str(journal.get_hint()).not_contains("Read")  # addendum 3 (G5): no "Read" that shows the same text
	journal.close()
	journal.open()
	assert_str(String(journal.get_tab())).is_equal("objectives")


func test_the_box_never_moves_each_tab_keeps_its_panes_and_no_label_has_a_digit() -> void:
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	for id: StringName in [Fixtures.ITEM_KEY, Fixtures.ITEM_LETTER, DOC_REPORT]:
		GameState.add_item(id)
	_cycle.planned = &"op_t_seal"
	var journal := _journal()
	journal.open()
	await _keys.next_frame()
	var box := journal.get_node(^"Box") as Control
	assert_vector(box.size).is_equal(Journal.BOX_SIZE)
	assert_vector(box.get_global_rect().get_center()).is_equal(Vector2(320, 180))
	var rects: Dictionary[StringName, Array] = {}
	for visit: int in 2:
		for tab: StringName in Journal.TABS:
			journal.set_tab(tab)
			for i: int in 3:
				await _keys.next_frame()
			if visit == 0:
				rects[tab] = _rects(journal)
			assert_array(_rects(journal)).override_failure_message(String(tab)).is_equal(rects[tab])
			assert_vector((journal.get_node(^"Box") as Control).get_global_rect().get_center()) \
					.is_equal(Vector2(320, 180))
		if visit == 0:
			GameState.add_item(Fixtures.ITEM_GLOVE)
	for tab: StringName in Journal.TABS:
		journal.set_tab(tab)
		await _keys.next_frame()
		for label: Node in journal.find_children("*", "Label", true, false):
			var text: String = (label as Label).text
			# The ability page's Blood costs are resource numbers (G2's page, its own tests); everything else is words.
			if (label as Label).is_visible_in_tree() and not journal.get_abilities_host().is_ancestor_of(label):
				assert_bool(RegEx.create_from_string(DIGIT).search(text) == null) \
						.override_failure_message("'%s' on %s" % [text, tab]).is_true()


# --- Objectives ------------------------------------------------------------------------------------------

func test_objectives_show_the_purpose_the_next_step_and_tonights_operation_with_its_place() -> void:
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	_quests.set_status(Fixtures.Q_RIVER, QuestStatus.COMPLETED)
	_quests.set_done(Fixtures.Q_LANTERN, [&"obj_ask"])
	_cycle.planned = &"op_t_seal"
	var journal := _journal()
	journal.open()
	var details := Array(journal.get_detail_texts())
	assert_array(details.slice(0, 3)).is_equal(["The Lantern Keeper", "Active", "Next: Follow the lamplighter"])
	assert_array(details.slice(-3)).is_equal(["Find out who lights the lamps on the old bridge.",
			"Tonight: The broken seal, The street", "Find out who broke the seal on the letter."])
	assert_array(details).contains(["[x] Ask the watchman", "[-] Follow the lamplighter"])
	assert_array(Array(journal.get_quest_texts())).contains(["Active", "Completed", "Below the River"])
	# A finished quest has no next step and no tonight block.
	for i: int in 2:
		await _keys.press_later(&"move_down")
	assert_array(Array(journal.get_detail_texts())).not_contains(["Tonight: The broken seal, The street"])
	assert_bool(Array(journal.get_detail_texts()).any(func(t: String) -> bool: return t.begins_with("Next:"))) \
			.is_false()


func test_with_no_quest_it_shows_tonights_operation_or_what_to_do_now() -> void:
	_cycle.planned = &"op_t_guard"
	var journal := _journal()
	journal.open()
	assert_array(Array(journal.get_detail_texts())).is_equal(["Tonight: A quiet guard, The corridor",
			"Get past the guard in the corridor, or deal with him."])
	journal.close()
	_cycle.planned = &""
	_cycle.phase = NightPhase.DUSK
	_cycle.offered = Fakes.demo_operations()
	journal.open()
	assert_array(Array(journal.get_detail_texts())).is_equal([GuidanceSteps.PLAN_AT_BOARD])


func test_objectives_follow_the_plan_while_open() -> void:
	var journal := _journal()
	journal.open()
	assert_array(Array(journal.get_detail_texts())).is_equal(["Nothing to do yet."])
	_cycle.planned = &"op_t_seal"
	_cycle.plan_changed.emit()
	assert_str(journal.get_detail_texts()[0]).is_equal("Tonight: The broken seal, The street")


# --- Notes and Pocket ------------------------------------------------------------------------------------

func test_pocket_lists_held_evidence_and_keys_with_what_why_and_where() -> void:
	for id: StringName in [Fixtures.ITEM_GLOVE, Fixtures.ITEM_KEY, DOC_REPORT]:
		GameState.add_item(id)
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.POCKET)
	assert_array(journal.get_listed()).is_equal([Fixtures.ITEM_KEY, Fixtures.ITEM_GLOVE])
	assert_array(Array(journal.get_detail_texts())).is_equal(["Brass key", "Key", "What it is",
			"Cold, heavy, and too clean for its age.", "Why it matters", "It opens the chandler's back room.",
			"Where found", "Under the crane on the quay"])
	await _keys.press_later(&"move_down")
	assert_array(Array(journal.get_detail_texts())).is_equal(["Torn glove", "Evidence", "What it is",
			"Kid leather, stained at the cuff."])


func test_notes_list_held_documents_and_show_the_whole_text_with_keys_filled() -> void:
	GameState.add_item(DOC_REPORT)
	GameState.add_item(Fixtures.ITEM_KEY)
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.NOTES)
	assert_array(journal.get_listed()).is_equal([DOC_REPORT])
	var details := Array(journal.get_detail_texts())
	assert_str(details[0]).is_equal("The contact's report")
	assert_int(details.size()).is_equal(2)  # no kind word: every note is a document; no place for this one
	assert_str(details[1]).starts_with("First line of the report.\nPress [E] at the hatch.")
	var page := journal.get_document_page()  # addendum 3: the whole text, a page at a time
	assert_str(page.get_page_text(page.page_count() - 1)).ends_with("The last line.")


func test_a_document_can_be_read_again_to_its_end_whenever_the_journal_opens() -> void:
	GameState.add_item(DOC_REPORT)
	var journal := _journal()
	for visit: int in 2:
		await _keys.press_later(Journal.ACTION)
		for i: int in 2:
			await _keys.press_later(&"move_right")
		assert_str(String(journal.get_tab())).is_equal("pocket")
		await _keys.press_later(&"move_left")
		assert_str(String(journal.get_selected())).is_equal(String(DOC_REPORT))
		# Addendum 3 (G5): on show at once; `interact` turns its pages to the last, with no step in between.
		var page := journal.get_document_page()
		assert_int(page.get_page()).is_equal(0)
		assert_int(page.page_count()).is_greater(1)
		for i: int in page.page_count() - 1:
			assert_str(journal.get_hint()).contains("Next page")
			await _keys.press_later(&"interact")
		assert_bool(page.is_last_page()).is_true()
		assert_str(page.get_page_text(page.get_page())).ends_with("The last line.")
		assert_str(journal.get_hint()).contains("First page")
		assert_bool(journal.is_in_details()).is_false()
		assert_bool(journal.is_open()).is_true()
		await _keys.press_later(Journal.ACTION)
		assert_bool(journal.is_open()).is_false()


func test_empty_notes_and_pocket_say_so_in_words() -> void:
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.NOTES)
	assert_array(Array(journal.get_quest_texts())).is_equal(["Nothing read yet."])
	journal.set_tab(Journal.POCKET)
	assert_array(Array(journal.get_quest_texts())).is_equal(["Nothing held."])


func test_items_held_later_appear_while_it_is_open() -> void:
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.POCKET)
	GameState.add_item(Fixtures.ITEM_LETTER)
	assert_array(journal.get_listed()).is_equal([Fixtures.ITEM_LETTER])


# --- Map -------------------------------------------------------------------------------------------------

func test_the_map_tab_shows_a_placeholder_until_the_map_scene_exists() -> void:
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.MAP)
	assert_object(journal.get_map_host().get_page()).is_null()
	assert_array(Array(journal.get_map_texts())).is_equal(["The map of Gravenholm is not drawn yet."])
	assert_bool((journal.get_node(^"Box/QuestScroll") as Control).visible).is_false()


func test_the_map_tab_hosts_the_map_opens_it_for_the_journal_and_hands_it_the_arrows() -> void:
	var journal := _journal(FAKE_MAP)
	await _keys.press_later(Journal.ACTION)
	for i: int in 4:
		await _keys.press_later(&"move_right")
	var map: Control = journal.get_map_host().get_page()
	assert_object(map).is_not_null()
	assert_array(map.get(&"calls")).is_equal(["open_for journal"])
	assert_vector(map.position).is_equal(Vector2(20, 27))  # its own 544×224, centred on the spread, whole pixels
	await _keys.press_later(&"interact")
	assert_bool(journal.is_map_focused()).is_true()
	await _keys.press_later(&"move_left")  # the map's, not a tab change
	await _keys.press_later(&"move_down")
	assert_str(String(journal.get_tab())).is_equal("map")
	assert_array(map.get(&"calls")).is_equal(["open_for journal", "handle move_left", "handle move_down"])
	await _keys.press_later(&"cancel")
	assert_bool(journal.is_map_focused()).is_false()
	assert_bool(journal.is_open()).is_true()
	await _keys.press_later(&"move_left")
	assert_str(String(journal.get_tab())).is_equal("abilities")


func test_the_abilities_tab_hosts_the_ability_page_or_a_placeholder() -> void:
	var journal := _journal()
	journal.get_abilities_host().scene_path = "res://tests/m14/fixtures/no_such_page.tscn"
	journal.open()
	journal.set_tab(Journal.ABILITIES)
	assert_array(Array(journal.get_abilities_texts())).is_equal(["The ability page is not ready yet."])
	assert_bool(journal.get_map_host().visible).is_false()
	journal.close()
	var hosted := _journal(FAKE_MAP)
	hosted.get_abilities_host().scene_path = FAKE_MAP
	hosted.open()
	hosted.set_tab(Journal.ABILITIES)
	var page: Control = hosted.get_abilities_host().get_page()
	assert_array(page.get(&"calls")).is_equal(["open_for journal"])
	assert_bool(hosted.get_abilities_host().visible).is_true()
	assert_bool(hosted.get_map_host().visible).is_false()


func test_the_real_map_and_ability_page_fit_their_tabs_and_the_map_takes_the_arrows() -> void:
	var journal := _journal(JournalPageHost.MAP_SCENE)
	journal.open()
	for tab: StringName in [Journal.ABILITIES, Journal.MAP]:
		journal.set_tab(tab)
		var host: JournalPageHost = journal.get_abilities_host() if tab == Journal.ABILITIES else journal.get_map_host()
		var page: Control = host.get_page()
		assert_object(page).override_failure_message("no page on " + tab).is_not_null()
		await _keys.next_frame()
		assert_bool(host.get_global_rect().encloses(page.get_global_rect())).override_failure_message(tab).is_true()
		var texts := Array(journal.get_map_texts() if tab == Journal.MAP else journal.get_abilities_texts())
		assert_array(texts).not_contains(["The map of Gravenholm is not drawn yet.", "The ability page is not ready yet."])
	var map: Control = journal.get_map_host().get_page()
	assert_bool(journal.get_map_host().is_interactive()).is_true()
	await _keys.press_later(&"interact")
	assert_bool(journal.is_page_focused()).is_true()
	assert_str(journal.get_hint()).contains("Back")
	var before: Variant = map.call(&"get_selected")
	var moved: bool = false
	for action: StringName in [&"move_right", &"move_down", &"move_left", &"move_up"]:
		await _keys.press_later(action)
		moved = moved or map.call(&"get_selected") != before
	assert_bool(moved).override_failure_message("no arrow moved the map's selection").is_true()
	assert_str(String(journal.get_tab())).is_equal("map")
	await _keys.press_later(&"cancel")
	assert_bool(journal.is_page_focused()).is_false()


func _rects(journal: Journal) -> Array:
	var rects: Array = []
	for path: NodePath in [^"Box", ^"Box/Title", ^"Box/Hint", ^"Box/QuestScroll", ^"Box/DetailScroll", ^"Box/MapHost",
			^"Box/AbilitiesHost"]:
		rects.append((journal.get_node(path) as Control).get_global_rect())
	return rects
