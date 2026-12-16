extends GdUnitTestSuite
## Reading (M14 addendum 3, G5; agent J2): one document presentation, the document page, used both when Adrian reads a
## document object in the world (an Inspectable whose document is an ItemData.Kind.DOCUMENT, opened on the
## DocumentReader) and when he reopens it from the journal's Notes. A long text is split into pages that each fit
## (nothing clipped, F10) and nothing is lost; `interact` pages through and puts it down after the last; the key
## line never says "Read"; reading it sets its registered read flag (1 s on show, or turning to its last page); a
## non-document object still goes to the inspect notice.

const READER_SCENE := "res://ui/document/document_reader.tscn"
const JOURNAL_SCENE := "res://ui/journal/journal.tscn"
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const UiOverflow := preload("res://tests/m14/fixtures/ui_overflow.gd")
const LONG := &"item_test_doc_long"
const SHORT := &"item_test_doc_short"

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _items: ItemRegistry
var _flags: IdRegistry
var _menus: Array[String] = []
var _inspected: Array[PackedStringArray] = []
var _actor := Node2D.new()


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()
	_actor.free()


func before_test() -> void:
	GameState.reset()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_items = ItemRegistry.new()
	var long := Fixtures.item(LONG, "The quay contact's long letter", ItemData.Kind.DOCUMENT, "Short.")
	long.found_at = "On my desk"
	long.body = long_body()
	var short := Fixtures.item(SHORT, "A scrap", ItemData.Kind.DOCUMENT, "Short.")
	short.body = "Grain sheds again tonight."
	_items.items.append_array([long, short])
	_flags = IdRegistry.new()
	_flags.ids = [JournalItemsView.read_flag(LONG), JournalItemsView.read_flag(SHORT)]
	_menus.clear()
	_inspected.clear()
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	EventBus.inspect_requested.connect(_on_inspect)


func after_test() -> void:
	EventBus.menu_opened.disconnect(_on_menu_opened)
	EventBus.menu_closed.disconnect(_on_menu_closed)
	EventBus.inspect_requested.disconnect(_on_inspect)
	_layer.free()
	get_tree().paused = false
	GameState.reset()


func _on_menu_opened(id: StringName) -> void:
	_menus.append("opened " + String(id))


func _on_menu_closed(id: StringName) -> void:
	_menus.append("closed " + String(id))


func _on_inspect(lines: PackedStringArray) -> void:
	_inspected.append(lines)


static func long_body() -> String:
	var paragraphs := PackedStringArray()
	for i: int in 9:
		paragraphs.append("Paragraph %s. Sable's warehouse, east end of the quay, the grey gate. They keep people in it \
till a boat comes, and the lamps are lit before the cart arrives at the shed." % char(65 + i))
	return "\n".join(paragraphs)


func _reader() -> DocumentReader:
	var reader := (load(READER_SCENE) as PackedScene).instantiate() as DocumentReader
	reader.item_registry = _items
	reader.flag_registry = _flags
	_layer.add_child(reader)
	reader.get_page().animate = false
	return reader


func _inspectable(document: StringName) -> Inspectable:
	var made := Inspectable.new()
	made.lines = PackedStringArray(["A line for the notice."])
	made.document = document
	_layer.add_child(made)
	return made


func test_a_long_document_is_split_into_pages_that_each_fit_and_lose_nothing() -> void:
	var reader := _reader()
	assert_bool(reader.open_item(LONG)).is_true()
	var page := reader.get_page()
	assert_int(page.page_count()).is_greater(1)
	for i: int in page.page_count():
		page.set_page(i)
		await get_tree().process_frame
		assert_array(Array(UiOverflow.problems(reader))).override_failure_message("page %d" % i).is_empty()
	var joined := PackedStringArray()
	for i: int in page.page_count():
		joined.append(page.get_page_text(i))
	assert_str(" ".join(joined).replace("\n", " ")).is_equal(long_body().replace("\n", " "))
	reader.close()


func test_reading_a_document_object_opens_its_text_pages_through_and_puts_it_down() -> void:
	var reader := _reader()
	var object := _inspectable(LONG)
	object.interact(_actor)
	assert_bool(reader.is_open()).is_true()
	assert_array(_inspected).is_empty()  # its own text, not the notice's lines
	assert_array(_menus).is_equal(["opened document"])
	assert_bool(get_tree().paused).is_true()
	var texts: PackedStringArray = reader.get_page().get_texts()
	assert_str(texts[0]).is_equal("The quay contact's long letter")
	assert_str(texts[1]).is_equal("Found: On my desk")
	assert_str(texts[2]).starts_with("Paragraph A.")
	assert_str(reader.get_hint()).contains("Next page")
	var count: int = reader.get_page().page_count()
	for i: int in count - 1:
		assert_str(reader.get_hint()).not_contains("Read")
		await _keys.press_later(&"interact")
		assert_int(reader.get_page().get_page()).is_equal(i + 1)
	assert_str(reader.get_hint()).contains("Put down")
	assert_str(reader.get_hint()).not_contains("Next page")
	assert_bool(reader.is_open()).is_true()
	await _keys.press_later(&"interact")
	assert_bool(reader.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_array(_menus).is_equal(["opened document", "closed document"])
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(LONG))).is_true()  # reached its last page


func test_putting_it_down_at_once_leaves_it_new_and_a_second_on_show_reads_it() -> void:
	var reader := _reader()
	reader.read_after_seconds = 60.0
	assert_bool(reader.open_item(SHORT)).is_true()
	assert_str(reader.get_hint()).contains("Put down")
	await _keys.press_later(&"cancel")
	assert_bool(reader.is_open()).is_false()
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(SHORT))).is_false()
	reader.read_after_seconds = 0.0
	reader.open_item(SHORT)
	await _keys.press_later(&"interact")
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(SHORT))).is_true()


func test_an_object_that_is_no_document_still_goes_to_the_inspect_notice() -> void:
	var reader := _reader()
	_inspectable(&"").interact(_actor)
	assert_bool(reader.is_open()).is_false()
	assert_array(_inspected).is_equal([PackedStringArray(["A line for the notice."])])
	var unknown := _inspectable(&"item_test_not_registered")
	unknown.interact(_actor)
	assert_bool(reader.is_open()).is_false()
	assert_int(_inspected.size()).is_equal(2)


## The real content: the HQ notebook's consequence gives a DOCUMENT, so the object is that document.
func test_the_document_comes_from_the_consequence_when_not_set() -> void:
	var object := Inspectable.new()
	object.consequence = &"csq_slice_notebook_read"
	assert_str(String(object.document_item())).is_equal("item_slice_notebook")
	object.consequence = &"csq_slice_tally_slip"  # gives evidence, not a document
	assert_str(String(object.document_item())).is_empty()
	object.free()


## One presentation: the Notes reopen it on the same document page, the same words page for page.
func test_the_notes_reopen_it_on_the_same_page_presentation() -> void:
	var reader := _reader()
	reader.open_item(LONG)
	var in_world: PackedStringArray = reader.get_page().get_texts()
	var world_pages: int = reader.get_page().page_count()
	reader.close()
	GameState.add_item(LONG)
	var quests := FakeQuests.new()
	quests.registry = QuestRegistry.new()
	var journal := (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
	journal.quests = quests
	journal.item_registry = _items
	journal.flag_registry = _flags
	journal.transition_check = func() -> bool: return false
	_layer.add_child(journal)
	journal.open()
	journal.set_tab(Journal.NOTES)
	assert_object(journal.get_document_page()).is_instanceof(DocumentPage)
	assert_array(Array(journal.get_detail_texts())).is_equal(Array(in_world))
	assert_int(journal.get_document_page().page_count()).is_equal(world_pages)
	assert_vector(journal.get_document_page().size).is_equal(reader.get_page().size)
	journal.close()
	quests.free()
