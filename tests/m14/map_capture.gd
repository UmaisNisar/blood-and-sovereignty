extends Node
## Screenshots of the M14 map screen (agent M; QA aid, not game code) at 640×360, with the real map content and
## art but fake game state: no Main, no save, no settings file, and no autoload is changed. Run it only through
## the hidden runner (hidden desktop, silent):
##
##   python tools/qa/hidden_run.py --timeout 120 -- --path . --scene res://tests/m14/map_capture.tscn -- --capture=<absolute dir>
##
## Shots (each at 1× and 3×, nearest; F6): the slice's start (Lowtown, the Heights and the Garrison rumoured, Old Town
## and Scholars' Hill unknown and faded, the mission rings, home selected; then Lowtown selected), after the warehouse
## (Sable confirmed, the warehouse and quay inked as visited, Draven reliable; Lowtown, then the unknown hill selected),
## everything excellent with Old Town selected, and the same state in the journal's context. Prints `CAPTURE <path>` per shot and a
## `CHECK <what> ok=<bool>` per check, then `CAPTURE_DONE`. Exit 0 done, 1 a check failed, 2 bad arguments.

const SCREEN_SCENE := "res://ui/map/map_screen.tscn"
const MAP_SCENE := "res://ui/map/gravenholm_map.tscn"
const Fakes := preload("res://tests/m14/fixtures/map_fakes.gd")
const FactionFakes := preload("res://tests/m11/fixtures/ui_factions_fakes.gd")
const M10Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const ZOOM := 3

var _dir: String = ""
var _failed: bool = false
var _state: Fakes.FakeState
var _quests: Fakes.FakeQuests
var _factions: FactionFakes.FakeFactions
var _cycle: M10Fakes.FakeCycle
## Where Adrian is in each shot (§4E: the pin shows).
var _here: StringName = &"loc_demo_hq"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_dir = arg.trim_prefix("--capture=")
	if _dir.is_empty() or not _dir.is_absolute_path():
		printerr("map_capture: needs --capture=<absolute dir>")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color("#141B2D")
	back.size = Vector2(640, 360)
	layer.add_child(back)
	_state = Fakes.FakeState.new()
	_quests = Fakes.FakeQuests.new()
	_quests.registry = load(QuestRegistry.PATH) as QuestRegistry
	_factions = FactionFakes.FakeFactions.new()
	_factions.names = {Politics.VEYR: "House Veyr", Politics.DRAVEN: "House Draven",
			Politics.MORVANE: "House Morvane", Politics.SABLE: "House Sable"}
	_cycle = M10Fakes.FakeCycle.new()
	for node: Node in [_state, _quests, _factions, _cycle]:
		layer.add_child(node)
	var screen := (load(SCREEN_SCENE) as PackedScene).instantiate() as MapScreen
	screen.night_cycle = _cycle
	layer.add_child(screen)
	_inject(screen.get_map())

	_state.flags = {&"flag_slice_active": true, &"flag_visited_loc_demo_hq": true}
	_quests.statuses[&"quest_slice_factors_books"] = QuestStatus.ACTIVE
	_cycle.planned = &"op_slice_warehouse"
	screen.open()
	var knowledge: MapKnowledge = screen.get_map().get_knowledge()  # addendum 3 (G1): on Adrian, else the destination
	_check(screen.get_map().get_selected() == (knowledge.here() if not knowledge.here().is_empty()
			else knowledge.destination), "the slice opens on where Adrian is, else tonight's destination")
	await _shot("m14_map_slice_start.png")
	screen.get_map().select(&"dist_lowtown")
	await _shot("m14_map_slice_start_lowtown.png")
	screen.close()

	_state.flags[&"flag_visited_loc_slice_docks"] = true
	_state.flags[&"flag_visited_loc_slice_warehouse"] = true
	_quests.done["quest_slice_factors_books:obj_slice_read_intel"] = true
	_quests.done["quest_slice_factors_books:obj_slice_free_captives"] = true
	_factions.tiers[Politics.DRAVEN] = Politics.RELIABLE
	_here = &"loc_slice_docks"
	screen.open()
	screen.get_map().select(&"dist_lowtown")
	_check("Confirmed: House Sable holds it." in screen.get_map().get_info_lines(), "Sable confirmed after the warehouse")
	await _shot("m14_map_after_warehouse.png")
	screen.get_map().select(&"dist_scholars_hill")
	_check(screen.get_map().get_info_lines()[1] == "Unknown: no one can say who holds it.", "Morvane unknown")
	await _shot("m14_map_unknown_hill.png")
	screen.close()

	for family: StringName in Politics.FAMILIES:
		_factions.tiers[family] = Politics.EXCELLENT
	_quests.statuses[&"quest_slice_factors_books"] = QuestStatus.COMPLETED
	_cycle.planned = &""
	screen.open()
	screen.get_map().select(&"dist_old_town")
	await _shot("m14_map_all_confirmed.png")
	screen.close()
	screen.queue_free()

	var map := (load(MAP_SCENE) as PackedScene).instantiate() as GravenholmMap
	map.position = Vector2(32, 58)  # as the journal hosts it: centred in its 584×266 area
	layer.add_child(map)
	_inject(map)
	map.open_for(GravenholmMap.CONTEXT_JOURNAL)
	await _shot("m14_map_journal_context.png")
	print("CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


func _inject(map: GravenholmMap) -> void:
	map.game_state = _state
	map.factions = _factions
	map.quests = _quests
	map.night_cycle = _cycle
	map.quest_registry = _quests.registry
	map.operation_registry = load(OperationRegistry.PATH) as OperationRegistry
	map.location_source = func() -> StringName: return _here


func _shot(file_name: String) -> void:
	for i: int in 3:
		await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = _dir.path_join(file_name)
	var ok: bool = image.save_png(path) == OK
	var big: Image = image.duplicate() as Image
	big.resize(image.get_width() * ZOOM, image.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	ok = ok and big.save_png(path.get_basename() + "_3x.png") == OK
	print("CAPTURE %s" % path)
	_check(ok, "saved " + file_name)


func _check(ok: bool, what: String) -> void:
	print("CHECK %s ok=%s" % [what, ok])
	_failed = _failed or not ok
