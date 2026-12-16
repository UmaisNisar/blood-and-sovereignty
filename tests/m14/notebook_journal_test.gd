extends GdUnitTestSuite
## Adrian's notebook (M14 addendum 3, G5; agent J2): each section has its own spread on the notebook's pages; Notes show
## the chosen note at once on the document page, with no "Read" step and no key offered that would show the same text
## again; a long note turns its pages; new notes are ringed in red ink and read ones faded; a section change turns a
## page subtly and settles; the gamepad drives it all; and nothing is clipped on the 640×360 canvas (F10).

const JOURNAL_SCENE := "res://ui/journal/journal.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const AbilityFakes := preload("res://tests/m14/fixtures/abilitybar_fakes.gd")
const UiOverflow := preload("res://tests/m14/fixtures/ui_overflow.gd")
const SHORT := &"item_test_nb_short"
const LONG := &"item_test_nb_long"

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _quests: FakeQuests


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	GameState.reset()
	_quests = FakeQuests.new()
	_quests.registry = Fixtures.quests()
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for id: StringName in [SHORT, LONG, Fixtures.ITEM_KEY]:
		GameState.add_item(id)


func after_test() -> void:
	_layer.free()
	_quests.free()
	get_tree().paused = false
	GameState.reset()


func _journal(animate: bool = false) -> Journal:
	var registry := Fixtures.items()
	var short := Fixtures.item(SHORT, "A scrap from the quay", ItemData.Kind.DOCUMENT, "Short.")
	short.body = "Grain sheds again tonight."
	var long := Fixtures.item(LONG, "The contact's letter", ItemData.Kind.DOCUMENT, "Short.")
	long.body = "A long line of the letter, written small and close. ".repeat(40)
	long.found_at = "On my desk at the HQ"
	registry.items.append_array([long, short])  # the letter first, in story order
	var flags := IdRegistry.new()
	flags.ids = [JournalItemsView.read_flag(SHORT), JournalItemsView.read_flag(LONG)]
	var journal := (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
	journal.quests = _quests
	journal.item_registry = registry
	journal.flag_registry = flags
	journal.read_after_seconds = 60.0
	journal.transition_check = func() -> bool: return false
	_layer.add_child(journal)
	journal.get_frame().animate = animate
	journal.get_document_page().animate = animate
	return journal


## What shows where, Box coordinates: [visible surface name, rect] for each pane the section shows.
func _spread(journal: Journal) -> Array:
	var found: Array = []
	for path: String in ["QuestScroll", "DetailScroll", "Document", "MapHost", "AbilitiesHost"]:
		var pane := journal.get_node("Box/" + path) as Control
		if pane.visible:
			found.append([path, Rect2(pane.position, pane.size)])
	return found


func test_each_section_has_its_own_spread_on_the_pages() -> void:
	var journal := _journal()
	journal.open()
	var seen: Dictionary[StringName, Array] = {}
	for tab: StringName in Journal.TABS:
		journal.set_tab(tab)
		seen[tab] = _spread(journal)
	assert_array(seen[Journal.OBJECTIVES]).is_equal([["QuestScroll", JournalLayout.RIGHT_TEXT],
			["DetailScroll", JournalLayout.LEFT_TEXT]])  # the case sheet on the left, the ledger on the right
	assert_array(seen[Journal.NOTES]).is_equal([["QuestScroll", JournalLayout.LEFT_TEXT],
			["Document", JournalLayout.DOCUMENT]])  # the index, and the document pinned over the right page
	assert_array(seen[Journal.POCKET]).is_equal([["QuestScroll", JournalLayout.LEFT_TEXT],
			["DetailScroll", JournalLayout.RIGHT_TEXT]])  # the register, and the exhibit label
	assert_array(seen[Journal.ABILITIES]).is_equal([["AbilitiesHost", JournalLayout.SPREAD]])
	assert_array(seen[Journal.MAP]).is_equal([["MapHost", JournalLayout.SPREAD]])
	for i: int in Journal.TABS.size():
		for j: int in range(i + 1, Journal.TABS.size()):
			assert_array(seen[Journal.TABS[i]]).is_not_equal(seen[Journal.TABS[j]])
	# The pages and cover are drawn, not a bordered panel; the box is centred and never moves.
	assert_bool(journal.get_node(^"Box") is Panel).is_false()
	assert_vector((journal.get_node(^"Box") as Control).get_global_rect().get_center()).is_equal(Vector2(320, 180))
	journal.close()


func test_choosing_a_note_shows_it_with_nothing_to_open() -> void:
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.NOTES)
	await _keys.press_later(&"move_down")
	assert_str(String(journal.get_selected())).is_equal(String(SHORT))
	assert_array(Array(journal.get_detail_texts())).is_equal(["A scrap from the quay", "Grain sheds again tonight."])
	var hint: String = journal.get_hint()
	assert_str(hint).not_contains("Read")
	assert_str(hint).not_contains("[E]")  # nothing for the key to do on a one-page note, so it isn't offered
	await _keys.press_later(&"interact")
	assert_bool(journal.is_in_details()).is_false()
	assert_int(journal.get_document_page().get_page()).is_equal(0)
	assert_str(journal.get_hint()).is_equal(hint)
	journal.close()


func test_a_long_note_turns_its_pages_and_back_to_the_first() -> void:
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.NOTES)
	assert_str(String(journal.get_selected())).is_equal(String(LONG))  # registry order: the letter comes first
	var page := journal.get_document_page()
	var count: int = page.page_count()
	assert_int(count).is_greater(1)
	assert_str(journal.get_hint()).contains("[E] Next page")
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(LONG))).is_false()
	await _keys.press_later(&"interact")
	assert_int(page.get_page()).is_equal(1)
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(LONG))).is_true()  # turning a page is reading
	assert_int(page.get_page()).override_failure_message("the redraw kept the page").is_equal(1)
	for i: int in count - 2:
		await _keys.press_later(&"interact")
	assert_bool(page.is_last_page()).is_true()
	assert_str(journal.get_hint()).contains("[E] First page")
	await _keys.press_later(&"interact")
	assert_int(page.get_page()).is_equal(0)
	journal.close()


func test_new_notes_are_ringed_in_red_ink_and_read_ones_are_faded() -> void:
	GameState.set_flag(JournalItemsView.read_flag(SHORT))
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.NOTES)
	var rows: Array[Node] = journal.get_node(^"Box/QuestScroll/List").get_children()
	var listed: Array[StringName] = journal.get_listed()
	var new_row: Node = rows[listed.find(LONG)]
	var read_row: Node = rows[listed.find(SHORT)]
	assert_bool((new_row.find_child("NewMark", true, false) as JournalItemsView.NewMarkCell).ringed).is_true()
	assert_object(new_row.find_child("Dot", true, false)).is_not_null()
	assert_bool((read_row.find_child("NewMark", true, false) as JournalItemsView.NewMarkCell).ringed).is_false()
	assert_object(read_row.find_child("Dot", true, false)).is_null()
	await _keys.press_later(&"move_down")  # the chosen row is in the bright PRIMARY ink; compare the other
	assert_that((new_row.get_node(^"Text") as Label).get_theme_color(&"font_color")) \
			.is_equal(PaperInk.role_color(PixelUi.Role.BODY))
	journal.close()
	journal.open()
	journal.set_tab(Journal.NOTES)
	await _keys.press_later(&"move_down")
	var row: Node = journal.get_node(^"Box/QuestScroll/List").get_child(journal.get_listed().find(SHORT))
	assert_that((row.get_node(^"Text") as Label).get_theme_color(&"font_color")).is_not_equal(
			PaperInk.role_color(PixelUi.Role.OPTIONAL))  # chosen: bright
	await _keys.press_later(&"move_up")
	assert_that((row.get_node(^"Text") as Label).get_theme_color(&"font_color")) \
			.is_equal(PaperInk.role_color(PixelUi.Role.OPTIONAL))
	journal.close()


func test_a_section_change_turns_a_page_and_settles() -> void:
	var journal := _journal(true)
	journal.open()
	journal.set_tab(Journal.NOTES)
	var frame := journal.get_frame()
	assert_bool(frame.is_turning()).is_true()
	var list := journal.get_node(^"Box/QuestScroll") as CanvasItem
	assert_float(list.modulate.a).is_less(1.0)
	await _keys.wait_until(func() -> bool: return not frame.is_turning() and list.modulate.a >= 1.0)
	assert_bool(frame.is_turning()).is_false()
	assert_float(list.modulate.a).is_equal(1.0)
	journal.close()


func test_the_gamepad_drives_the_notebook() -> void:
	var journal := _journal()
	journal.open()
	await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_RIGHT, true))
	await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_RIGHT, false))
	assert_str(String(journal.get_tab())).is_equal("notes")
	assert_str(journal.get_hint()).contains("(A) Next page")
	await _keys.send_later(Keys.button(JOY_BUTTON_A, true))
	await _keys.send_later(Keys.button(JOY_BUTTON_A, false))
	assert_int(journal.get_document_page().get_page()).is_equal(1)
	await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_DOWN, true))
	await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_DOWN, false))
	assert_str(String(journal.get_selected())).is_equal(String(SHORT))
	await _keys.send_later(Keys.button(JOY_BUTTON_B, true))
	assert_bool(journal.is_open()).is_false()


func test_nothing_is_clipped_in_any_section_on_the_canvas() -> void:
	var abilities: Array[AbilityFakes.FakeAbility] = AbilityFakes.three()
	for fake: AbilityFakes.FakeAbility in abilities:
		fake.status.cooldown_total = 2.5
		_layer.add_child(fake)
	var journal := _journal()
	journal.open()
	for tab: StringName in Journal.TABS:
		journal.set_tab(tab)
		for frame: int in 2:
			await _keys.next_frame()
		var found: PackedStringArray = UiOverflow.problems(journal)
		assert_array(Array(found)).override_failure_message("%s: %s" % [tab, found]).is_empty()
	journal.set_tab(Journal.NOTES)
	var page := journal.get_document_page()
	for i: int in page.page_count():
		page.set_page(i)
		await _keys.next_frame()
		assert_array(Array(UiOverflow.problems(page))).override_failure_message("page %d" % i).is_empty()
	journal.close()
