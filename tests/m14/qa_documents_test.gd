extends GdUnitTestSuite
## QA M14, scenario 7 (owner criteria 7 and 8: documents revisited, items reviewed), in the real game from the title.
## Read the notebook and the contact's letter at the HQ, pick up the tally slip on the quay, find the ledger in the
## pay desk (with Clara's page and the copied entry); after each, the pick-up toast ("Picked up: <name>", why it
## matters, where to see it again). Then the journal: Notes lists every document read and shows it in full again
## (key tokens filled with real key names, none left as written); Pocket shows each item's name, what it is, why it
## matters and where it was found; the read objects say "Read again".
## Saves: user://test_saves/m14_qa/documents; settings: user://test_settings/m14_qa/documents.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/documents"
const SETTINGS := "user://test_settings/m14_qa/documents.cfg"
const DOCUMENTS: Array[StringName] = [&"item_slice_notebook", &"item_slice_contact_note", &"item_slice_casebook_page",
		&"item_slice_ledger_entry"]
const POCKET_ITEMS: Array[StringName] = [&"item_slice_tally_slip", &"item_slice_ledger"]

var _s: Session = null
var _d: Driver = null
var _items: ItemRegistry = null


func before_test() -> void:
	_items = load(ItemRegistry.PATH) as ItemRegistry
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_d.watch_cards()


func after_test() -> void:
	await _s.stop()


func test_documents_and_items_are_kept_and_can_be_reviewed() -> void:
	# The HQ: the notebook (a notice), the letter (a conversation).
	var notebook := await _d.inspect("Notebook")
	assert_int(notebook.size()).is_greater(1)
	_ok(await _d.read_packet())
	_ok(await _d.drain_cards(120000))  # M14 G10: notices queue one at a time, each its reading time
	assert_str((_d.node("Notebook") as Interactable).verb).is_equal("Read again")
	assert_str((_d.node("ContactPacket") as Interactable).verb).is_equal("Read again")
	# The quay: the tally slip.
	_ok(await _d.plan_warehouse() and await _d.hq_to_docks())
	var slip := await _d.inspect("InspectTallySlip")
	assert_bool(slip.is_empty()).is_false()
	_ok(await _d.drain_cards(120000))  # M14 G10: notices queue one at a time, each its reading time
	# The warehouse: the ledger, Clara's page, the copied entry.
	_ok(await _d.hanne_tip() and await _d.docks_to_hatch())
	_ok(await _d.free_and_find())
	_ok(await _d.drain_cards(150000))
	for entry: Array in _d.toasts_shown:
		print("QA_M14 toast %s in %s: %s" % entry)
	for id: StringName in DOCUMENTS + POCKET_ITEMS:
		var item := _items.find(id)
		var toast := _toast_for(id)
		assert_array(toast).override_failure_message("no toast for %s" % id).is_not_empty()
		var text := "\n".join(toast)
		assert_str(text).contains("Picked up: " + item.display_name)
		assert_str(text).contains(item.purpose)
		assert_str(text).contains("Journal › " + ("Notes" if id in DOCUMENTS else "Pocket"))
		assert_bool(text.contains("{")).override_failure_message("a token left in the toast: " + text).is_false()
	# Notes: every document, in full, tokens filled.
	_ok(await _d.journal_tab(Journal.NOTES))
	print("QA_M14 Notes lists %s" % [_d.journal().get_listed()])
	assert_array(_d.journal().get_listed()).contains_exactly_in_any_order(DOCUMENTS)
	for id: StringName in DOCUMENTS:
		_ok(await _d.journal_select(id))
		var shown := "\n".join(_d.journal().get_detail_texts())
		print("QA_M14 Notes › %s: %s" % [id, shown.left(240).replace("\n", " | ")])
		var item := _items.find(id)
		var body_start := (item.body if not item.body.is_empty() else item.description).strip_edges().left(30)
		assert_bool(body_start.contains("{") or shown.contains(body_start.get_slice("{", 0))) \
				.override_failure_message("%s does not show its text" % id).is_true()
		assert_bool(shown.contains("{")).override_failure_message("%s: a token left as written" % id).is_false()
	# The notebook names real keys.
	_ok(await _d.journal_select(&"item_slice_notebook"))
	var page := _d.journal().get_document_page()  # addendum 3 (G5): the notebook has pages; read them all
	var notebook_pages := PackedStringArray()
	for i: int in page.page_count():
		notebook_pages.append(page.get_page_text(i))
	var notebook_text := "\n".join(notebook_pages)
	for action: StringName in [&"attack", &"dash", &"feed", &"senses"]:  # Bolt, Grasp and Frenzy went in M14 §4C
		var binding := InputGlyphs.binding_text(action, InputGlyphs.Device.KEYBOARD)
		assert_str(notebook_text).override_failure_message("%s (%s) not in the notebook" % [action, binding]) \
				.contains(binding)
	# Pocket: name, what, why, where.
	_ok(await _d.journal_tab(Journal.POCKET))
	print("QA_M14 Pocket lists %s" % [_d.journal().get_listed()])
	assert_array(_d.journal().get_listed()).contains_exactly_in_any_order(POCKET_ITEMS)
	for id: StringName in POCKET_ITEMS:
		_ok(await _d.journal_select(id))
		var shown := "\n".join(_d.journal().get_detail_texts())
		print("QA_M14 Pocket › %s: %s" % [id, shown.replace("\n", " | ")])
		var item := _items.find(id)
		for part: String in [item.display_name, item.purpose, item.found_at]:
			assert_str(shown).contains(part)
	_ok(await _d.journal_close())


func _toast_for(id: StringName) -> PackedStringArray:
	for entry: Array in _d.toasts_shown:
		if entry[0] == id:
			return entry[2]
	return PackedStringArray()


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
