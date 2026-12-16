extends GdUnitTestSuite
## The journal's Notes (M14 §4B F7; agent J; addendum 3 G5, agent J2): new notes are told apart from read ones by a
## red-ink ring and darker ink; a note counts as read once the player has had it on show and moved on, turned one of
## its pages, changed tab or closed the journal (there is no "Read" step any more: a chosen note is on show at once). "Read" is the registered story flag `flag_read_<item_id>` in GameState (it saves with the
## flags: no new save section); an unregistered note is never marked and never shown as new. Every note stays
## re-readable in full either way.

const JOURNAL_SCENE := "res://ui/journal/journal.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const FIRST := &"item_test_note_first"
const SECOND := &"item_test_note_second"
const LOOSE := &"item_test_note_unregistered"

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
	_quests.registry = QuestRegistry.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for id: StringName in [FIRST, SECOND, LOOSE]:
		GameState.add_item(id)


func after_test() -> void:
	_layer.free()
	_quests.free()
	get_tree().paused = false
	GameState.reset()


func _journal() -> Journal:
	var registry := ItemRegistry.new()
	for row: Array in [[FIRST, "The first letter"], [SECOND, "The second letter"], [LOOSE, "A loose page"]]:
		var note := Fixtures.item(row[0], row[1], ItemData.Kind.DOCUMENT, "Short.")
		note.body = "The full text of %s." % row[1]
		registry.items.append(note)
	var flags := IdRegistry.new()
	flags.ids = [JournalItemsView.read_flag(FIRST), JournalItemsView.read_flag(SECOND)]
	var journal := (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
	journal.quests = _quests
	journal.item_registry = registry
	journal.flag_registry = flags
	journal.transition_check = func() -> bool: return false
	journal.read_after_seconds = 0.0  # these tests are about what counts as reading, not how long it takes
	_layer.add_child(journal)
	return journal


func test_new_notes_carry_a_mark_and_bright_text_until_read() -> void:
	var journal := _journal()
	await _keys.press_later(Journal.ACTION)
	await _keys.press_later(&"move_right")
	assert_array(journal.get_listed()).is_equal([FIRST, SECOND, LOOSE])
	assert_array(_marked(journal)).is_equal([FIRST, SECOND])
	assert_that(_text_color(journal, SECOND)).is_equal(PaperInk.role_color(PixelUi.Role.BODY))
	assert_that(_text_color(journal, LOOSE)).is_equal(PaperInk.role_color(PixelUi.Role.OPTIONAL))
	# On show is not yet read; moving on is.
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(FIRST))).is_false()
	await _keys.press_later(&"move_down")
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(FIRST))).is_true()
	assert_array(_marked(journal)).is_equal([SECOND])
	assert_that(_text_color(journal, FIRST)).is_equal(PaperInk.role_color(PixelUi.Role.OPTIONAL))
	assert_str(String(journal.get_selected())).is_equal(String(SECOND))
	# It is on show already; a one-page note has nothing more to open, so `interact` changes nothing.
	assert_array(Array(journal.get_detail_texts())).contains(["The full text of The second letter."])
	await _keys.press_later(&"interact")
	assert_bool(journal.is_in_details()).is_false()
	assert_str(String(journal.get_selected())).is_equal(String(SECOND))
	journal.close()
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(SECOND))).is_true()
	journal.open()
	journal.set_tab(Journal.NOTES)
	assert_array(_marked(journal)).is_empty()


func test_closing_or_changing_tab_reads_the_note_on_show_and_the_unregistered_one_is_never_marked() -> void:
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.NOTES)
	journal.set_tab(Journal.POCKET)
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(FIRST))).is_true()
	journal.set_tab(Journal.NOTES)
	await _keys.press_later(&"move_down")
	assert_str(String(journal.get_selected())).is_equal(String(SECOND))
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(SECOND))).is_false()
	journal.close()
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(SECOND))).is_true()
	journal.open()
	journal.set_tab(Journal.NOTES)
	for i: int in 2:
		await _keys.press_later(&"move_down")
	assert_str(String(journal.get_selected())).is_equal(String(LOOSE))
	journal.close()
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(LOOSE))).is_false()
	journal.open()
	journal.set_tab(Journal.NOTES)
	assert_array(_marked(journal)).is_empty()


func test_passing_through_notes_on_the_way_to_another_tab_does_not_read_the_top_note() -> void:
	var journal := _journal()
	journal.read_after_seconds = 60.0  # M14 review: a glance on the way past is not reading
	journal.open()
	journal.set_tab(Journal.NOTES)
	journal.set_tab(Journal.POCKET)
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(FIRST))) \
			.override_failure_message("passing through Notes read the top note").is_false()
	journal.set_tab(Journal.NOTES)
	journal.close()
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(FIRST))).is_false()
	journal.item_registry.find(FIRST).body = "A long line of the first letter, written small. ".repeat(60)
	journal.open()
	journal.set_tab(Journal.NOTES)
	await _keys.press_later(&"interact")  # turning one of its pages always reads it
	assert_int(journal.get_document_page().get_page()).is_equal(1)
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(FIRST))).is_true()


func test_the_read_marks_are_story_flags_so_a_save_keeps_them_with_no_new_section() -> void:
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.NOTES)
	journal.close()  # the first note was on show: read; the second never was
	var saved: Dictionary = GameState.to_save_data()
	assert_array(saved.keys()).contains_exactly_in_any_order([GameState.KEY_FLAGS, GameState.KEY_COUNTERS,
			GameState.KEY_ITEMS, GameState.KEY_ATTITUDES, GameState.KEY_CHOICES, GameState.KEY_NIGHT])
	assert_array(saved[GameState.KEY_FLAGS]).contains([String(JournalItemsView.read_flag(FIRST))])
	GameState.reset()
	GameState.load_save_data(JSON.parse_string(JSON.stringify(saved)) as Dictionary)
	journal.open()
	journal.set_tab(Journal.NOTES)
	assert_array(_marked(journal)).is_equal([SECOND])


func test_a_read_note_is_still_shown_in_full() -> void:
	GameState.set_flag(JournalItemsView.read_flag(FIRST))
	var journal := _journal()
	journal.open()
	journal.set_tab(Journal.NOTES)
	assert_array(Array(journal.get_detail_texts())).is_equal(["The first letter", "The full text of The first letter."])


## The listed notes that carry the red-ink mark, in order.
func _marked(journal: Journal) -> Array[StringName]:
	var marked: Array[StringName] = []
	var rows: Array[Node] = journal.get_node(^"Box/QuestScroll/List").get_children()
	var listed := journal.get_listed()
	for i: int in rows.size():
		if not rows[i].is_queued_for_deletion() and rows[i].find_child("Dot", true, false) != null:
			marked.append(listed[i])
	return marked


func _text_color(journal: Journal, id: StringName) -> Color:
	var row: Node = journal.get_node(^"Box/QuestScroll/List").get_child(journal.get_listed().find(id))
	return (row.get_node(^"Text") as Label).get_theme_color(&"font_color")
