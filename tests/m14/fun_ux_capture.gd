extends Node
## Screenshots of F3's roster dossiers and the map's new categories and filters (M14 §4G; QA aid, not game code) at
## 640×360, with the real content and art but fake game state: no Main, no save, no settings file, no autoload
## changed. Run it only through the hidden runner (hidden desktop, silent):
##
##   py -I -X utf8 tools/qa/hidden_run.py --timeout 120 -- --path . --scene res://tests/m14/fun_ux_capture.tscn -- --capture=<absolute dir>
##
## Roster: Ida's dossier; the district chooser; Ida listening in Lowtown; the demo recruit as a candidate (no likeness);
## a stand-in recruit for the quay contact (fake: the contact is not a recruit in the content) to show the letter.
## Map: every new category on the real map (a fake lead to the fish market, Ida's eye in Lowtown, the Anchor as a
## safehouse, Old Town changed hands to Sable at dawn); the legend's Territory entry focused; Places and Territory
## hidden; the journal's context. Each at 1× and 3× (nearest). Prints `CAPTURE <path>` per shot, `CHECK <what>
## ok=<bool>`, then `CAPTURE_DONE`. Exit 0 done, 1 a check failed, 2 bad arguments.

const ROSTER_SCENE := "res://ui/hq/roster_panel.tscn"
const MAP_SCREEN := "res://ui/map/map_screen.tscn"
const MAP_SCENE := "res://ui/map/gravenholm_map.tscn"
const RosterFakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const M9Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const MapFakes := preload("res://tests/m14/fixtures/map_fakes.gd")
const FactionFakes := preload("res://tests/m11/fixtures/ui_factions_fakes.gd")
const IDA := &"recruit_slice_ida"
const DEMO := &"recruit_demo_recruit"
const CONTACT := &"recruit_capture_contact"
const ZOOM := 3


class CaptureRoster:
	extends RosterFakes.FakeRoster
	var listening: Dictionary[StringName, StringName] = {}
	var statuses: Dictionary[StringName, String] = {}

	func informant_district(id: StringName) -> StringName:
		return listening.get(id, &"")

	func informant_problem(_id: StringName, district: StringName) -> String:
		return "" if district in [&"dist_lowtown", &"dist_old_town"] else "Adrian has no way into that district yet."

	func assign_informant(id: StringName, district: StringName) -> Error:
		listening[id] = district
		changed.emit()
		return OK

	func informant_status(id: StringName) -> String:
		return statuses.get(id, "")


class CaptureHq:
	extends M9Fakes.FakeHeadquarters
	var held: Array[StringName] = []

	func safehouses() -> Array[StringName]:
		return held


class CaptureFactions:
	extends FactionFakes.FakeFactions
	var holders: Dictionary[StringName, StringName] = {}
	var notes: Dictionary[StringName, String] = {}

	func district_holder(district: StringName) -> StringName:
		return holders.get(district, &"")

	func district_note(district: StringName) -> String:
		return notes.get(district, "")


var _dir: String = ""
var _failed: bool = false
var _layer: CanvasLayer


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_dir = arg.trim_prefix("--capture=")
	if _dir.is_empty() or not _dir.is_absolute_path():
		printerr("fun_ux_capture: needs --capture=<absolute dir>")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	MapFilters.reset()
	_layer = CanvasLayer.new()
	add_child(_layer)
	var back := ColorRect.new()
	back.color = Color("#141B2D")
	back.size = Vector2(640, 360)
	_layer.add_child(back)
	var roster := CaptureRoster.new()
	var registry: RecruitRegistry = load(RecruitRegistry.PATH) as RecruitRegistry
	for recruit: RecruitData in registry.recruits:
		roster.recruit_registry.recruits.append(recruit)
		roster.names[recruit.id] = "Ida" if recruit.id == IDA else "Demo recruit"
		roster.entries[recruit.id] = {"state": RecruitState.RECRUITED if recruit.id == IDA else RecruitState.CANDIDATE,
				"loyalty": 47, "consent": false, "failed": false, "nights": 0, "lost": &""}
	await _roster_shots(roster)
	await _map_shots(roster)
	print("CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


func _roster_shots(roster: CaptureRoster) -> void:
	var cycle := RosterFakes.FakeCycle.new()
	var hq := M9Fakes.FakeHeadquarters.new()
	for node: Node in [roster, cycle, hq]:
		_layer.add_child(node)
	var panel := (load(ROSTER_SCENE) as PackedScene).instantiate() as RosterPanel
	panel.roster = roster
	panel.night_cycle = cycle
	panel.headquarters = hq
	_layer.add_child(panel)
	panel.open()
	panel.select_note(IDA)
	_check(panel.get_dossier().get_portrait() != null, "Ida's dossier has her portrait")
	await _shot("f3_roster_ida.png")
	panel.select_action(RosterPanel.Action.LISTEN)
	panel.choose()
	panel.select_choice(&"dist_lowtown")
	_check(panel.is_choosing_district(), "the district chooser is open")
	await _shot("f3_roster_chooser.png")
	panel.take_choice()
	roster.statuses[IDA] = "Ida sits in on the clerks' talk at the Anchor. Nothing yet worth carrying home."
	roster.changed.emit()
	_check(panel.get_dossier().get_sections()[0] == "Listening for you in the Lowtown Docks.", "Ida listens in Lowtown")
	await _shot("f3_roster_listening.png")
	panel.select_note(DEMO)
	_check(panel.get_dossier().get_portrait() == panel.no_likeness, "no likeness for the demo recruit")
	await _shot("f3_roster_candidate.png")
	var contact := RosterFakes.recruit(CONTACT, RecruitData.Kind.HUMAN, &"broker", false)
	contact.character = &"char_slice_contact"
	roster.put(contact, "The quay contact", RecruitState.RECRUITED)
	panel.refresh()
	panel.select_note(CONTACT)
	_check(panel.get_dossier().get_portrait() == panel.stand_in_portraits[&"char_slice_contact"], "the contact's letter")
	await _shot("f3_roster_contact_stand_in.png")
	roster.entries.erase(CONTACT)
	panel.close()
	panel.queue_free()


func _map_shots(roster: CaptureRoster) -> void:
	var state := MapFakes.FakeState.new()
	state.flags = {&"flag_slice_active": true, &"flag_visited_loc_demo_hq": true, &"flag_visited_loc_slice_docks": true}
	var quests := MapFakes.FakeQuests.new()
	quests.registry = (load(QuestRegistry.PATH) as QuestRegistry).duplicate() as QuestRegistry
	quests.registry.quests = quests.registry.quests.duplicate()
	var lead := QuestData.new()
	lead.id = &"quest_capture_lead"
	lead.kind = QuestData.LEAD
	var objective := ObjectiveData.new()
	objective.id = &"obj_capture_ask"
	objective.description = "Ask at the fish market who buys Sable's late catch."
	objective.map_place = &"place_fish_market"
	lead.objectives.append(objective)
	quests.registry.quests.append(lead)
	quests.statuses[&"quest_slice_factors_books"] = QuestStatus.ACTIVE
	quests.statuses[&"quest_capture_lead"] = QuestStatus.ACTIVE
	var factions := CaptureFactions.new()
	factions.names = {Politics.VEYR: "House Veyr", Politics.DRAVEN: "House Draven",
			Politics.MORVANE: "House Morvane", Politics.SABLE: "House Sable"}
	factions.holders[&"dist_old_town"] = Politics.SABLE
	factions.notes[&"dist_old_town"] = "Sable's carriages wait by the cathedral now."
	var cycle := RosterFakes.FakeCycle.new()
	cycle.planned = &"op_slice_warehouse"
	var hq := CaptureHq.new()
	hq.held = [&"place_anchor"]
	for node: Node in [state, quests, factions, cycle, hq]:
		_layer.add_child(node)
	var inject := func(map: GravenholmMap) -> void:
		map.game_state = state
		map.factions = factions
		map.quests = quests
		map.night_cycle = cycle
		map.roster = roster
		map.headquarters = hq
		map.quest_registry = quests.registry
		map.operation_registry = load(OperationRegistry.PATH) as OperationRegistry
		map.location_source = func() -> StringName: return &"loc_demo_hq"
	var screen := (load(MAP_SCREEN) as PackedScene).instantiate() as MapScreen
	screen.night_cycle = cycle
	_layer.add_child(screen)
	inject.call(screen.get_map())
	screen.open()
	var map: GravenholmMap = screen.get_map()
	map.select(&"dist_lowtown")
	_check(map.get_map_canvas().get_marks().plan().any(func(mark: Array) -> bool: return mark[0] == MapMarks.LEADS),
			"a lead tag is drawn")
	await _shot("f3_map_categories_lowtown.png")
	map.select(&"place_fish_market")
	await _shot("f3_map_lead_selected.png")
	map.select(&"dist_old_town")
	await _shot("f3_map_old_town_changed.png")
	map.set_legend_focus(MapFilters.TERRITORY)
	await _shot("f3_map_legend_territory.png")
	map.toggle_filter(MapFilters.PLACES)
	map.toggle_filter(MapFilters.TERRITORY)
	map.set_legend_focus(MapFilters.PLACES)
	await _shot("f3_map_places_territory_hidden.png")
	MapFilters.reset()
	screen.close()
	screen.queue_free()
	var journal := (load(MAP_SCENE) as PackedScene).instantiate() as GravenholmMap
	journal.position = Vector2(32, 58)
	_layer.add_child(journal)
	inject.call(journal)
	journal.open_for(GravenholmMap.CONTEXT_JOURNAL)
	journal.select(&"dist_lowtown")
	await _shot("f3_map_journal.png")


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
