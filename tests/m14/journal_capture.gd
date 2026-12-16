extends Node
## Captures the journal's tabs for review (M14 §4B F7, agent J; addendum 3 G1 and G5, agent J2: the notebook's
## sections, a long note and its next page, the map with Adrian's pin, and a document read in the world): run only through tools/qa/hidden_run.py (hidden
## desktop, Dummy audio). Isolated: saves under user://test_saves/m14_journal_capture, settings at
## user://test_settings/m14_journal_capture.cfg, both set before Main exists. Boots Main on the quay with the slice
## flag, starts the operation and gives Adrian the slice's documents and evidence, then shows each tab (and a note
## open for reading) and saves a PNG of each to `--out=<absolute dir>` with the `--tag=<prefix>`. Prints
## CAPTURE_DONE. Until the slice's `flag_read_<item_id>` flags are registered (agent W's registry), the journal is
## given a copy of the real flag registry with them added, so the Notes show new and read entries (the notebook
## marked read).

const MAIN_SCENE := "res://core/main/main.tscn"
const ITEMS: Array[StringName] = [&"item_slice_notebook", &"item_slice_contact_note", &"item_slice_tally_slip",
		&"item_slice_ledger", &"item_slice_ledger_entry", &"item_slice_casebook_page"]

var _out: String = "res://reports/m14/journal"
var _tag: String = "shot"
var _main: Node


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--tag="):
			_tag = arg.trim_prefix("--tag=")
	SaveManager.save_dir = "user://test_saves/m14_journal_capture"
	Audio.settings_path = "user://test_settings/m14_journal_capture.cfg"
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	GameState.reset()
	GameState.set_flag(&"flag_slice_active")
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_main.set(&"start_location", &"loc_slice_docks")
	_main.set(&"start_spawn", &"rest")
	add_child(_main)
	await SceneRouter.transition_finished
	GameState.apply_consequence(&"csq_slice_op_start", &"capture")
	for id: StringName in ITEMS:
		GameState.add_item(id)
	await _frames(20)
	var journal := _main.get_node(^"UI/Journal") as Journal
	var flags := (load(IdRegistry.FLAGS_PATH) as IdRegistry).duplicate() as IdRegistry
	for id: StringName in ITEMS:
		if not flags.ids.has(JournalItemsView.read_flag(id)):
			flags.ids.append(JournalItemsView.read_flag(id))
	journal.flag_registry = flags
	GameState.set_flag(JournalItemsView.read_flag(&"item_slice_notebook"))
	journal.open()
	for tab: StringName in Journal.TABS:  # each section (addendum 3, G5), settled after its page turn
		journal.set_tab(tab)
		await _settle(journal)
		await _shot("%s_%s" % [Journal.TABS.find(tab) + 1, tab])
	journal.set_tab(Journal.NOTES)  # a new note (the ledger's copied page), and a long one turned to its next page
	await _settle(journal)
	for i: int in journal.get_listed().size():
		if journal.get_document_page().page_count() > 1:
			break
		journal.call(&"_on_action", &"move_down")
	await _frames(6)
	await _shot("6_notes_long_note")
	journal.call(&"_on_action", &"interact")
	await get_tree().create_timer(0.3).timeout  # the page's fade-in
	await _shot("7_notes_next_page")
	journal.set_tab(Journal.MAP)  # where Adrian is (G1): the pin on the quay; then another district chosen
	await _settle(journal)
	var map: Control = journal.get_map_host().get_page()
	map.call(&"select", &"dist_old_town")
	await _frames(4)
	await _shot("8_map_other_selection")
	journal.close()
	await _frames(4)
	var reader := _main.get_node(^"UI/DocumentReader") as DocumentReader  # reading a document in the world
	reader.open_item(&"item_slice_notebook")
	await _frames(6)
	await _shot("9_world_document")
	reader.get_page().next_page()
	await get_tree().create_timer(0.3).timeout
	await _shot("10_world_document_page_2")
	reader.close()
	print("CAPTURE_DONE")
	get_tree().quit(0)


## Until the page turn and the fade have finished (they run on time, and a hidden run draws frames fast).
func _settle(journal: Journal) -> void:
	await _frames(2)
	while journal.get_frame().is_turning() or (journal.get_node(^"Box/QuestScroll") as CanvasItem).modulate.a < 1.0:
		await get_tree().process_frame
	await _frames(4)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(_out.path_join("%s_%s.png" % [_tag, shot_name]))
	print("CAPTURE %s %s %dx%d" % [shot_name, error_string(image.save_png(path)), image.get_width(), image.get_height()])
