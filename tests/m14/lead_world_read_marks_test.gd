extends GdUnitTestSuite
## M14 review (G5): documents the slice reads out in a conversation (the contact's letter at the desk; Clara's page and
## the ledger entry where the ledger is found) count as read, so the journal's Notes don't ring them as new.


func before_test() -> void:
	GameState.reset()


func after_test() -> void:
	GameState.reset()


func test_reading_the_letter_at_the_desk_marks_it_read() -> void:
	GameState.apply_consequence(&"csq_slice_intel_read", &"test")
	assert_bool(GameState.has_item(&"item_slice_contact_note")).is_true()
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(&"item_slice_contact_note"))).is_true()


func test_finding_the_ledger_marks_both_pages_read() -> void:
	GameState.apply_consequence(&"csq_slice_ledger_found", &"test")
	for item: StringName in [&"item_slice_casebook_page", &"item_slice_ledger_entry"]:
		assert_bool(GameState.has_flag(JournalItemsView.read_flag(item))).override_failure_message(String(item)).is_true()
