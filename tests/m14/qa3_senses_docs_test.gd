extends GdUnitTestSuite
## QA M14 pass 3 (the owner's acceptance points 3 and 5 of plan §4C), in the real game from the title:
## - 3 (G4, lead decision on QA O1): Enhanced Senses, turned on with Q on the quay, stays on through more than 120 s
##   of play that includes a conversation (Hanne's tip) and two location changes (quay -> HQ -> quay), sampled every
##   physics frame, and its look comes back after each. (The Veil's cooldown and the feed's length are qa_abilities
##   and qa2_feed's.)
## - 5 (G5): the notebook at the HQ, picked up and put down at once on its paper page, stays new; the contact's
##   letter, read through its scene, is read; both states survive a bench save, a restart to the title and Continue,
##   and Notes rings them so. Then, after the load, the notebook read in the world page by page turns read and shows
##   the same pages when reopened from Notes.
## Saves: user://test_saves/m14_qa/qa3_senses_docs; settings: user://test_settings/m14_qa/qa3_senses_docs.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/qa3_senses_docs"
const SETTINGS := "user://test_settings/m14_qa/qa3_senses_docs.cfg"
const OPEN_QUAY := Vector2(300, 200)
const NOTEBOOK := &"item_slice_notebook"
const LETTER := &"item_slice_contact_note"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))


func after_test() -> void:
	await _s.stop()


func test_senses_stays_on_for_120_s_through_a_conversation_and_two_location_changes() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_d.set_invulnerable(true)
	_d.player().place_at(OPEN_QUAY, Vector2i.RIGHT)
	await _d.physics_frames(4)
	await _d.press(Driver.KEY_SENSES)
	_ok(await _d.wait_until(_d.senses().is_active, "Senses on", 1000))
	var start_frame: int = Engine.get_physics_frames()
	var off_frames: Array[int] = []
	var sample := func() -> void:
		if not _d.senses().is_active():
			off_frames.append(Engine.get_physics_frames() - start_frame)
	get_tree().physics_frame.connect(sample)
	await _walk_for(30.0)
	_ok(await _d.hanne_tip())  # a conversation
	var after_talk := await _d.senses_settled(1.0)
	await _walk_for(15.0)
	_ok(await _d.docks_to_hq())  # a location change
	var in_hq := await _d.senses_settled(1.0)
	await _d.physics_frames(300)
	_ok(await _d.hq_to_docks())  # and back
	var back := await _d.senses_settled(1.0)
	_d.player().place_at(OPEN_QUAY, Vector2i.RIGHT)
	while Engine.get_physics_frames() - start_frame < 121 * 60:
		await _walk_for(5.0)
	get_tree().physics_frame.disconnect(sample)
	var played: float = (Engine.get_physics_frames() - start_frame) / 60.0
	print("QA3 senses: %.1f s of play, off in %d frames (first %s); look back after the talk %s, in the HQ %s, on the quay %s"
			% [played, off_frames.size(), off_frames.slice(0, 3), after_talk, in_hq, back])
	assert_float(played).is_greater_equal(120.0)
	assert_array(off_frames).override_failure_message("Senses went off at frames %s" % [off_frames.slice(0, 5)]) \
			.is_empty()
	assert_bool(_d.senses().is_active()).is_true()
	assert_bool(after_talk and in_hq and back).override_failure_message("the look did not come back").is_true()


func test_a_read_document_and_a_new_note_keep_their_state_through_a_save_and_continue() -> void:
	# The notebook: opened on the paper page and put down at once (before its reading time): still new.
	_ok(await _d.use("Notebook"))
	var reader := _d.main.get_node(^"UI/DocumentReader") as DocumentReader
	assert_bool(reader.is_open()).override_failure_message("the notebook did not open on the paper page").is_true()
	await _d.press(KEY_ESCAPE)
	_ok(await _d.wait_until(func() -> bool: return not reader.is_open(), "the notebook put down", 2000))
	_ok(await _d.read_packet())  # the contact's letter, read through its scene (csq_slice_intel_read)
	var before := _read_states()
	print("QA3 before the save: %s" % [before])
	assert_dict(before).is_equal({"notebook_read": false, "letter_read": true})
	# Save at the quay bench, back to the title, Continue.
	_ok(await _d.plan_warehouse() and await _d.hq_to_docks())
	_ok(await _d.reach(Driver.DOCKS_BENCH, &"SavePoint"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.save_menu().is_open, "the bench's save menu"))
	_ok(await _d.save_to_slot(2))
	_ok(await _d.close_save_menu())
	var title: TitleScreen = await _s.restart_to_title()
	await _d.frames(2)
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(LETTER))).is_false()  # a fresh title holds nothing
	_ok(await _d.continue_game(title))
	await _d.physics_frames(10)
	var after := _read_states()
	print("QA3 after Continue: %s" % [after])
	assert_dict(after).is_equal(before)
	# Notes rings them so, at once (before the shown note's own reading time can mark it).
	_ok(await _d.journal_tab(Journal.NOTES))
	var listed := _d.journal().get_listed()
	var rings := _rings()
	print("QA3 Notes after Continue: %s, ringed %s" % [listed, rings])
	assert_bool(NOTEBOOK in listed and LETTER in listed).is_true()
	assert_bool(rings.get(NOTEBOOK, false)).override_failure_message("the new notebook shows as read").is_true()
	assert_bool(rings.get(LETTER, true)).override_failure_message("the read letter shows as new").is_false()
	_ok(await _d.journal_close())
	# Read in the world now, page by page: read, and the same pages when reopened from Notes.
	_ok(await _d.docks_to_hq())
	var world_pages := await _d.inspect("Notebook")
	assert_int(world_pages.size()).is_greater(0)
	assert_bool(GameState.has_flag(JournalItemsView.read_flag(NOTEBOOK))).is_true()
	_ok(await _d.journal_tab(Journal.NOTES))
	_ok(await _d.journal_select(NOTEBOOK))
	assert_bool(_rings().get(NOTEBOOK, true)).is_false()
	var page := _d.journal().get_document_page()
	var notes_pages := PackedStringArray()
	for i: int in page.page_count():
		notes_pages.append(page.get_page_text(i))
	print("QA3 notebook: %d pages in the world, %d in Notes" % [world_pages.size(), notes_pages.size()])
	assert_array(Array(notes_pages)).is_equal(Array(world_pages))
	_ok(await _d.journal_close())


func _read_states() -> Dictionary:
	return {"notebook_read": GameState.has_flag(JournalItemsView.read_flag(NOTEBOOK)),
			"letter_read": GameState.has_flag(JournalItemsView.read_flag(LETTER))}


## Walks back and forth on the open quay for `seconds` of play.
func _walk_for(seconds: float) -> void:
	var until: int = Engine.get_physics_frames() + int(seconds * 60.0)
	var leg: int = 0
	while Engine.get_physics_frames() < until:
		if leg % 6 == 0 and _d.here() == Driver.DOCKS:
			_d.player().place_at(OPEN_QUAY, Vector2i.RIGHT)
		var code: Key = KEY_D if leg % 2 == 0 else KEY_A
		_d.key(code, true)
		await _d.physics_frames(40)
		_d.key(code, false)
		await _d.physics_frames(20)
		leg += 1


## Each listed note's red-ink ring in Notes now: id -> ringed (new).
func _rings() -> Dictionary:
	var found: Dictionary = {}
	var rows: Array[Node] = _d.journal().get_node(^"Box/QuestScroll/List").get_children()
	var listed := _d.journal().get_listed()
	for i: int in mini(rows.size(), listed.size()):
		var mark := rows[i].find_child("NewMark", true, false) as JournalItemsView.NewMarkCell
		found[listed[i]] = mark != null and mark.ringed
	return found


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
