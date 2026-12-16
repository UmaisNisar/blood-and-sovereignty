extends GdUnitTestSuite
## The journal as Adrian's field notebook (M14 §4B F7, F10; agent J): each tab has its own layout, fixed while it
## shows; the current tab is Role.PRIMARY with the crimson underline and the others Role.OPTIONAL; the page has no
## border; Objectives is a mission sheet (status and progress marks, the next step on a crimson rule, main then
## optional objectives, then the context) beside a slim quest ledger; Pocket shows a kind icon on each tile and a
## card with labelled fields; long content on every tab wraps or scrolls and is never cut off on the 640×360
## canvas. Fake Quests and NightCycle (the M7 and M9 fixtures).

const JOURNAL_SCENE := "res://ui/journal/journal.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const AbilityFakes := preload("res://tests/m14/fixtures/abilitybar_fakes.gd")
const Overflow := preload("res://tests/m14/journal_overflow.gd")
const CANVAS := Rect2(0, 0, 640, 360)
const DOC := &"item_test_long_note"

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _quests: FakeQuests
var _cycle: Fakes.FakeNightCycle


func before() -> void:
	_keys.install()
	AbilityFakes.install_actions()


func after() -> void:
	_keys.restore()
	AbilityFakes.remove_actions()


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


func _journal(items: ItemRegistry = Fixtures.items()) -> Journal:
	var journal := (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
	journal.quests = _quests
	journal.item_registry = items
	journal.night_cycle = _cycle
	journal.location_registry = Fakes.locations()
	journal.flag_registry = IdRegistry.new()
	journal.transition_check = func() -> bool: return false
	_layer.add_child(journal)
	journal.get_map_host().scene_path = "res://tests/m14/fixtures/no_such_map.tscn"
	return journal


# --- Layout ---------------------------------------------------------------------------------------------

func test_each_tab_has_its_own_layout_fixed_while_it_shows_and_the_page_has_no_border() -> void:
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	GameState.add_item(Fixtures.ITEM_KEY)
	GameState.add_item(DOC)
	var journal := _journal(_long_items())
	journal.open()
	# Addendum 3 (G5): the notebook itself is drawn (NotebookFrame); no bordered panel round it.
	assert_bool(journal.get_node(^"Box") is Panel).is_false()
	assert_object(journal.get_node_or_null(^"Box/CornerTopLeft")).is_null()
	var seen: Dictionary[StringName, Array] = {}
	for tab: StringName in [Journal.OBJECTIVES, Journal.NOTES, Journal.POCKET]:
		journal.set_tab(tab)
		await _keys.next_frame()
		seen[tab] = _panes(journal)
	assert_array(seen[Journal.OBJECTIVES]).is_not_equal(seen[Journal.NOTES])
	assert_array(seen[Journal.NOTES]).is_not_equal(seen[Journal.POCKET])
	assert_array(seen[Journal.OBJECTIVES]).is_not_equal(seen[Journal.POCKET])
	# Objectives (addendum 3): the case sheet on the notebook's left page, the ledger on the right page.
	var sheet: Rect2 = seen[Journal.OBJECTIVES][1]
	var ledger: Rect2 = seen[Journal.OBJECTIVES][0]
	var box_origin: Vector2 = (journal.get_node(^"Box") as Control).get_global_rect().position
	assert_bool(Rect2(JournalLayout.LEFT_PAGE.position + box_origin, JournalLayout.LEFT_PAGE.size).encloses(sheet)) \
			.is_true()
	assert_bool(Rect2(JournalLayout.RIGHT_PAGE.position + box_origin, JournalLayout.RIGHT_PAGE.size) \
			.encloses(ledger)).is_true()
	# Notes: the note itself is pinned over the right page on the document page, only on Notes.
	journal.set_tab(Journal.NOTES)
	assert_bool((journal.get_node(^"Box/Document") as CanvasItem).visible).is_true()
	journal.set_tab(Journal.POCKET)
	assert_bool((journal.get_node(^"Box/Document") as CanvasItem).visible).is_false()
	# Content changes, scrolling and a second visit move nothing.
	GameState.add_item(Fixtures.ITEM_GLOVE)
	_quests.set_status(Fixtures.Q_SEAL, QuestStatus.ACTIVE)
	_quests.notify()
	for tab: StringName in [Journal.OBJECTIVES, Journal.NOTES, Journal.POCKET]:
		journal.set_tab(tab)
		for i: int in 3:
			await _keys.press_later(&"move_down")
		assert_array(_panes(journal)).override_failure_message(String(tab)).is_equal(seen[tab])
	assert_vector((journal.get_node(^"Box") as Control).get_global_rect().get_center()).is_equal(Vector2(320, 180))


func test_the_current_tab_is_primary_and_underlined_the_others_optional() -> void:
	var journal := _journal()
	journal.open()
	for tab: StringName in Journal.TABS:
		journal.set_tab(tab)
		for other: StringName in Journal.TABS:
			var label := journal.get_node("Box/Tab_" + String(other)) as Label
			var role: PixelUi.Role = PixelUi.Role.PRIMARY if other == tab else PixelUi.Role.OPTIONAL
			assert_that(label.get_theme_color(&"font_color")).override_failure_message(other) \
					.is_equal(PaperInk.role_color(role))
		var underline := journal.get_node(^"Box/TabUnderline") as Control
		var current := journal.get_node("Box/Tab_" + String(tab)) as Control
		assert_float(underline.get_global_rect().get_center().x).is_equal_approx(
				current.get_global_rect().get_center().x, 1.0)


# --- Objectives -----------------------------------------------------------------------------------------

func test_objectives_is_a_mission_sheet_next_step_then_main_then_optional_then_context() -> void:
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	_quests.set_done(Fixtures.Q_LANTERN, [&"obj_ask"])
	_cycle.planned = &"op_t_seal"
	var journal := _journal()
	journal.open()
	assert_array(Array(journal.get_detail_texts())).is_equal(["The Lantern Keeper", "Active",
			"Next: Follow the lamplighter", "Objectives", "[x] Ask the watchman", "[-] Follow the lamplighter",
			"Optional", "[-] Leave a gift at the shrine", "Find out who lights the lamps on the old bridge.",
			"Tonight: The broken seal, The street", "Find out who broke the seal on the letter."])
	var sheet := journal.get_node(^"Box/DetailScroll/List") as Control
	assert_that(_label(sheet, "The Lantern Keeper").get_theme_font_size(&"font_size")).is_equal(PixelUi.FONT_TITLE)
	var next := _label(sheet, "Next: Follow the lamplighter")
	assert_that(next.get_theme_color(&"font_color")).is_equal(PaperInk.role_color(PixelUi.Role.STORY))
	var rule := next.get_parent().get_child(0) as ColorRect
	assert_that(rule.color).is_equal(JournalView.ACCENT)
	assert_that(_label(sheet, "[x] Ask the watchman").get_theme_color(&"font_color")) \
			.is_equal(PaperInk.role_color(PixelUi.Role.COMPLETED))
	assert_that(_label(sheet, "[-] Leave a gift at the shrine").get_theme_color(&"font_color")) \
			.is_equal(PaperInk.role_color(PixelUi.Role.OPTIONAL))
	# Progress: one ink box per main objective, filled in Moss when done, hollow when not; the optional one has none.
	var marks: Array[Array] = []
	for node: Node in sheet.find_children("Progress*", "Panel", true, false):
		var box := (node as Panel).get_theme_stylebox(&"panel") as StyleBoxFlat
		marks.append([box.draw_center, box.border_color])
	assert_array(marks).is_equal([[true, PaperInk.role_color(PixelUi.Role.COMPLETED)],
			[false, PaperInk.role_color(PixelUi.Role.UNAVAILABLE)]])


func test_the_ledger_lists_quests_by_status_and_up_down_choose_the_sheet() -> void:
	_quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	_quests.set_status(Fixtures.Q_ASH, QuestStatus.FAILED)
	var journal := (_journal())
	await _keys.press_later(Journal.ACTION)
	assert_array(Array(journal.get_quest_texts())).is_equal(["Active", ">", "The Lantern Keeper", "Failed",
			"Ash and Ink"])
	await _keys.press_later(&"move_down")
	assert_str(String(journal.get_selected())).is_equal(String(Fixtures.Q_ASH))
	var sheet := journal.get_node(^"Box/DetailScroll/List") as Control
	assert_that(_label(sheet, "Failed").get_theme_color(&"font_color")).is_equal(PaperInk.role_color(PixelUi.Role.WARNING))
	assert_bool(Array(journal.get_detail_texts()).any(func(t: String) -> bool: return t.begins_with("Next:"))) \
			.is_false()


# --- Pocket ---------------------------------------------------------------------------------------------

func test_pocket_tiles_carry_a_kind_icon_and_the_card_labels_what_why_and_where() -> void:
	var items := Fixtures.items()
	items.items[0].purpose = "It opens the chandler's back room."
	items.items[0].found_at = "Under the crane on the quay"
	for id: StringName in [Fixtures.ITEM_KEY, Fixtures.ITEM_GLOVE]:
		GameState.add_item(id)
	var journal := _journal(items)
	journal.open()
	journal.set_tab(Journal.POCKET)
	var icons: Array[ItemData.Kind] = []
	for node: Node in journal.get_node(^"Box/QuestScroll/List").find_children("Icon", "JournalIcon", true, false):
		icons.append((node as JournalIcon).kind)
	assert_array(icons).is_equal([ItemData.Kind.KEY, ItemData.Kind.EVIDENCE])
	var card := journal.get_node(^"Box/DetailScroll/List") as Control
	assert_int((card.find_children("Icon", "JournalIcon", true, false)[0] as JournalIcon).pixel).is_equal(2)
	assert_that(_label(card, "It opens the chandler's back room.").get_theme_color(&"font_color")) \
			.is_equal(PaperInk.role_color(PixelUi.Role.STORY))
	await _keys.press_later(&"move_down")
	# The glove has no purpose and no place: those fields are left out, not shown empty.
	assert_array(Array(journal.get_detail_texts())).is_equal(["Torn glove", "Evidence", "What it is",
			"Kid leather, stained at the cuff."])


# --- F10: long content on the 640×360 canvas ----------------------------------------------------------------

func test_long_content_on_every_tab_wraps_or_scrolls_and_is_never_cut_off() -> void:
	var registry := Fixtures.quests()
	var long_objectives: Array[ObjectiveData] = [
		Fixtures.objective(&"obj_a", "Follow the very long and winding instruction ".repeat(5)),
		Fixtures.objective(&"obj_b", "An optional errand with a great many words in it ".repeat(4), true)]
	registry.quests.append(Fixtures.quest(&"quest_test_long", "A quest whose title is far too long for one line "
			+ "of the ledger or the sheet", "Background ".repeat(90), long_objectives))
	_quests.registry = registry
	for quest: QuestData in registry.quests:
		_quests.set_status(quest.id, QuestStatus.ACTIVE)
	_cycle.planned = &"op_t_seal"
	for item: ItemData in _long_items().items:
		GameState.add_item(item.id)
	var abilities: Array[AbilityFakes.FakeAbility] = AbilityFakes.three()
	for fake: AbilityFakes.FakeAbility in abilities:
		fake.status.summary = "A summary much longer than any real one, to see it wrap rather than vanish. ".repeat(2)
		fake.status.cooldown_total = 12.5
		fake.status.unavailable_reason = AbilityStatus.REASON_COOLDOWN
		_layer.add_child(fake)
	var journal := _journal(_long_items())
	journal.open()
	for tab: StringName in Journal.TABS:
		journal.set_tab(tab)
		var listed: int = maxi(journal.get_listed().size(), 1)
		for i: int in listed:
			for frame: int in 2:
				await _keys.next_frame()
			var box := (journal.get_node(^"Box") as Control).get_global_rect()
			var found: PackedStringArray = Overflow.problems(journal, box)
			assert_array(Array(found)).override_failure_message("%s, row %d: %s" % [tab, i, found]).is_empty()
			assert_bool(CANVAS.encloses(box)).is_true()
			if JournalLayout.LIST_RECTS.has(tab):  # the panes keep their places: nothing pushed them wider
				assert_vector((journal.get_node(^"Box/QuestScroll") as Control).size).is_equal(JournalLayout.LIST_RECTS[tab].size)
				assert_vector((journal.get_node(^"Box/DetailScroll") as Control).size) 						.is_equal(JournalLayout.DETAIL_RECTS[tab].size)
			await _keys.press_later(&"move_down")
	# The long note can be read to its end (addendum 3: it has pages, each fitting its sheet, nothing clipped).
	journal.set_tab(Journal.NOTES)
	while journal.get_selected() != DOC:
		await _keys.press_later(&"move_down")
	var page := journal.get_document_page()
	assert_int(page.page_count()).is_greater(1)
	for i: int in page.page_count() - 1:
		await _keys.press_later(&"interact")
		await _keys.next_frame()
		var found: PackedStringArray = Overflow.problems(page, page.get_global_rect())
		assert_array(Array(found)).override_failure_message("page %d: %s" % [page.get_page(), found]).is_empty()
	assert_bool(page.is_last_page()).is_true()


# --- Helpers --------------------------------------------------------------------------------------------

## The fixture items plus a long key, a long piece of evidence and a long note.
func _long_items() -> ItemRegistry:
	var registry := Fixtures.items()
	var key := registry.items[0]
	key.display_name = "A brass key with a name long enough to need a second line"
	key.purpose = "Why it matters, at length. ".repeat(12)
	key.found_at = "Somewhere with a long description of where it was found, past one line"
	key.description = "Cold. ".repeat(60)
	var note := Fixtures.item(DOC, "A letter whose title runs far past the width of the index", ItemData.Kind.DOCUMENT,
			"Short.")
	note.body = "A long line of the letter, written small. ".repeat(60)
	note.found_at = "On the desk at the HQ, under a candlestick, beside the ledger"
	registry.items.append(note)
	return registry


## Where each pane is, and an empty rect for a pane the tab doesn't show (addendum 3: Notes show the document page
## where Pocket shows its reading pane).
func _panes(journal: Journal) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for path: NodePath in [^"Box/QuestScroll", ^"Box/DetailScroll", ^"Box/Document", ^"Box/Title", ^"Box/Hint"]:
		var pane := journal.get_node(path) as Control
		rects.append(pane.get_global_rect() if pane.visible else Rect2())
	return rects


func _label(root: Node, text: String) -> Label:
	for node: Node in root.find_children("*", "Label", true, false):
		if (node as Label).text == text:
			return node as Label
	assert_bool(false).override_failure_message("no label '%s'" % text).is_true()
	return null
