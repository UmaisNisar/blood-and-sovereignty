extends GdUnitTestSuite
## F3 (M14 §4G): the map's new categories, its filters and their navigation, and Q-51 with all of them.
## - **Leads** (QuestData.LEAD): their own tag, never the mission ring; the place comes from the map's table or the
##   objective's `map_place`; a lead's place is known only while the lead is open.
## - **Your people** (Roster.informant_district): an eye by the district's name and a line in its info.
## - **Safehouses** (Headquarters.safehouses): the place known, its own mark and line.
## - **District changes** (Factions.district_holder, district_note): the new holder only as Adrian knows it.
## - **Filters:** each category hides its own marks and places; home, the pin and the selection stay; the legend is
##   reached with Down, moved along with Left and Right, toggled with `interact` (not the family reports), left with Up;
##   a click on an entry toggles it.
## Fakes for every autoload it reads (the M14 map fakes plus a Roster, Headquarters and Factions with the contract).

const SCREEN_SCENE := "res://ui/map/map_screen.tscn"
const Fakes := preload("res://tests/m14/fixtures/map_fakes.gd")
const FactionFakes := preload("res://tests/m11/fixtures/ui_factions_fakes.gd")
const M10Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const M9Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const MARA := &"recruit_t_mara"


## The M10 Roster stand-in plus the §4G informant contract.
class InformantRoster:
	extends M10Fakes.FakeRoster
	var listening: Dictionary[StringName, StringName] = {}

	func informant_district(id: StringName) -> StringName:
		return listening.get(id, &"")


## The M9 Headquarters stand-in plus the §4G safehouse contract.
class SafehouseHq:
	extends M9Fakes.FakeHeadquarters
	var held: Array[StringName] = []

	func safehouses() -> Array[StringName]:
		return held


## The M11 Factions stand-in plus the §4G district contract.
class ChangingFactions:
	extends FactionFakes.FakeFactions
	var holders: Dictionary[StringName, StringName] = {}
	var notes: Dictionary[StringName, String] = {}

	func district_holder(district: StringName) -> StringName:
		return holders.get(district, &"")

	func district_note(district: StringName) -> String:
		return notes.get(district, "")


class FakeLocation:
	extends Node
	var location_id: StringName = &"loc_fake"


## SceneRouter's surface the map reads: current_location(), which may name a freed location.
class FakeRouter:
	extends Node
	var location: Variant = null

	func current_location() -> Variant:
		return location


var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _state: Fakes.FakeState
var _quests: Fakes.FakeQuests
var _factions: ChangingFactions
var _cycle: M10Fakes.FakeCycle
var _roster: InformantRoster
var _hq: SafehouseHq
var _screen: MapScreen
var _map: GravenholmMap


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()
	MapFilters.reset()


func before_test() -> void:
	MapFilters.reset()
	_state = Fakes.FakeState.new()
	_quests = Fakes.FakeQuests.new()
	_quests.registry.quests.append(Fakes.quest())
	_quests.registry.quests.append(_lead())
	_quests.statuses[&"quest_test"] = QuestStatus.ACTIVE
	_factions = ChangingFactions.new()
	_factions.names = {Politics.SABLE: "House Sable", Politics.MORVANE: "House Morvane",
			Politics.DRAVEN: "House Draven"}
	_cycle = M10Fakes.FakeCycle.new()
	_roster = InformantRoster.new()
	_roster.put(M10Fakes.recruit(MARA), "Mara", RecruitState.RECRUITED)
	_hq = SafehouseHq.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_state, _quests, _factions, _cycle, _roster, _hq]:
		_layer.add_child(node)
	_screen = (load(SCREEN_SCENE) as PackedScene).instantiate() as MapScreen
	_screen.night_cycle = _cycle
	_layer.add_child(_screen)
	_map = _screen.get_map()
	_map.data = Fakes.data()
	_inject(_map)


func after_test() -> void:
	_layer.free()
	MapFilters.reset()


# --- Leads -----------------------------------------------------------------------------------------------------

func test_a_lead_has_its_own_tag_never_the_ring_and_only_while_it_is_open() -> void:
	_screen.open()
	assert_bool(_map.get_knowledge().targets().has(&"place_shed")).is_false()  # not heard of yet (Q-51)
	assert_array(_marks(MapMarks.LEADS)).is_empty()
	_quests.statuses[&"quest_lead"] = QuestStatus.ACTIVE
	_map.refresh()
	var knowledge: MapKnowledge = _map.get_knowledge()
	# Its place comes from the objective's own map_place (the map's table has no entry for it).
	assert_array(_marks(MapMarks.LEADS).map(func(mark: Array) -> StringName: return mark[2])).is_equal([&"place_shed"])
	assert_str(String(_place_kinds()[&"place_shed"])).is_equal(String(MapKnowledge.RUMOURED))  # only heard of
	assert_str(String(knowledge.destination)).is_equal("place_warehouse")  # the mission keeps the ring
	assert_bool(knowledge.missions.has(&"place_shed")).is_false()
	_map.select(&"place_shed")
	assert_bool("Lead: Look behind the shed." in _map.get_info_lines()).is_true()
	_map.select(&"dist_east")
	assert_bool("A lead points here." in _map.get_info_lines()).is_true()
	# With no story quest open, the lead still never takes the ring.
	_quests.statuses[&"quest_test"] = QuestStatus.COMPLETED
	_map.refresh()
	assert_str(String(_map.get_knowledge().destination)).is_empty()
	assert_array(_marks(MapMarks.DESTINATION)).is_empty()
	# Done, the tag goes and the shed is unknown again.
	_quests.done["quest_lead:obj_look"] = true
	_map.refresh()
	assert_array(_marks(MapMarks.LEADS)).is_empty()
	assert_bool(_map.get_knowledge().targets().has(&"place_shed")).is_false()


## QA S4: a lead with several objectives has one tag, at its first open objective's place; the next follows.
func test_a_lead_has_one_tag_at_its_first_open_objective() -> void:
	var lead: QuestData = _quests.registry.quests[1]
	var next := ObjectiveData.new()
	next.id = &"obj_ask"
	next.description = "Ask at the church."
	next.map_place = &"place_church"
	lead.objectives.append(next)
	_quests.statuses[&"quest_lead"] = QuestStatus.ACTIVE
	_screen.open()
	assert_array(_marks(MapMarks.LEADS).map(func(mark: Array) -> StringName: return mark[2])).is_equal([&"place_shed"])
	_quests.done["quest_lead:obj_look"] = true
	_map.refresh()
	assert_array(_marks(MapMarks.LEADS).map(func(mark: Array) -> StringName: return mark[2])) \
			.is_equal([&"place_church"])


## QA S2: a location SceneRouter still names but that was already freed (a scene change between tests) counts as
## none, never an error.
func test_a_freed_location_counts_as_nowhere() -> void:
	var router := FakeRouter.new()
	var location := FakeLocation.new()
	router.location = location
	_map.location_source = Callable()
	assert_str(String(MapSources.current_location(_map, router))).is_equal("loc_fake")
	location.free()
	assert_str(String(MapSources.current_location(_map, router))).is_empty()
	router.free()


func test_a_mission_objective_can_carry_its_own_place() -> void:
	var quest: QuestData = _quests.registry.quests[0]
	_map.data.objective_places.erase(MapData.objective_key(&"quest_test", &"obj_free"))
	quest.objectives[0].map_place = &"place_church"
	_screen.open()
	assert_str(String(_map.get_knowledge().destination)).is_equal("place_church")
	assert_bool("Mission: Free them." in _map.get_knowledge().mission_lines(&"place_church")).is_true()


func test_the_lead_tag_sits_off_the_places_marker() -> void:
	var place: MapPlaceData = _map.data.find_place(&"place_shed")
	var marker := Rect2(MapMarks.centre(place) - Vector2(3, 3), Vector2(7, 7))
	var origin: Vector2 = MapMarks.lead_origin(place)
	for y: int in MapMarks.LEAD_TAG.size():
		for x: int in MapMarks.LEAD_TAG[y].length():
			if MapMarks.LEAD_TAG[y][x] != ".":
				assert_bool(marker.has_point(origin + Vector2(x, y) + Vector2(0.5, 0.5))).is_false()
	# Its own shape and colours: not a diamond, a ring, a seal or the pin.
	assert_int(MapMarks.LEAD_TAG.size()).is_not_equal(MapMarks.MARKERS[MapKnowledge.CONFIRMED].size())


# --- Your people and safehouses -----------------------------------------------------------------------------------

func test_an_informant_puts_an_eye_by_the_districts_name_and_a_line_in_its_info() -> void:
	_screen.open()
	assert_array(_marks(MapMarks.PEOPLE)).is_empty()
	_roster.listening[MARA] = &"dist_east"
	_roster.put(M10Fakes.recruit(&"recruit_t_lost"), "Lost", RecruitState.RECRUITED)
	_roster.listening[&"recruit_t_lost"] = &"dist_nowhere"  # not a district on the map: ignored
	_map.refresh()
	assert_array(_marks(MapMarks.PEOPLE).map(func(mark: Array) -> StringName: return mark[2])).is_equal([&"dist_east"])
	_map.select(&"dist_east")
	assert_bool("Mara listens here for you." in _map.get_info_lines()).is_true()
	_map.select(&"dist_west")
	assert_bool(Array(_map.get_info_lines()).any(func(line: String) -> bool: return "listens" in line)).is_false()


func test_a_roster_without_the_contract_shows_no_people() -> void:
	_map.roster = M10Fakes.FakeRoster.new()
	_layer.add_child(_map.roster)
	_screen.open()
	assert_array(_marks(MapMarks.PEOPLE)).is_empty()


func test_a_safehouse_is_known_marked_and_named() -> void:
	_hq.held = [&"place_shed", &"place_nowhere"]
	_screen.open()
	var knowledge: MapKnowledge = _map.get_knowledge()
	assert_array(knowledge.safehouses).is_equal([&"place_shed"])
	assert_bool(knowledge.targets().has(&"place_shed")).is_true()
	assert_str(String(_place_kinds()[&"place_shed"])).is_equal(String(MapMarks.SAFEHOUSE))
	_map.select(&"place_shed")
	assert_bool("Your safehouse." in _map.get_info_lines()).is_true()
	# Your people hidden: the shed falls back to its ordinary marker, as a place.
	_map.toggle_filter(MapFilters.PEOPLE)
	assert_str(String(_place_kinds()[&"place_shed"])).is_equal(String(MapKnowledge.RUMOURED))


# --- District changes -------------------------------------------------------------------------------------------

func test_a_new_holder_is_shown_only_as_adrian_knows_it() -> void:
	_state.flags[&"flag_seen_west"] = true  # he saw Sable's hold on the west himself
	_factions.holders[&"dist_west"] = Politics.DRAVEN
	_screen.open()
	var west: MapDistrictData = _map.data.find_district(&"dist_west")
	var knowledge: MapKnowledge = _map.get_knowledge()
	# The authored rumour and his own sighting were of Sable: they say nothing of Draven.
	assert_str(String(knowledge.holder_state(west))).is_equal(String(MapKnowledge.UNKNOWN))
	assert_str(String(knowledge.shown_family(west))).is_empty()
	assert_array(_seal_families()).not_contains([Politics.DRAVEN, Politics.SABLE])
	# The dawn told him of it: rumoured, and its line is in the info.
	_factions.notes[&"dist_west"] = "Draven's men walk the west now."
	_map.refresh()
	_map.select(&"dist_west")
	assert_array(Array(_map.get_info_lines()).slice(1, 3)).is_equal(["Rumoured: House Draven holds it.",
			"Draven's men walk the west now."])
	# Reliable intelligence on Draven: confirmed, with Draven's seal.
	_factions.tiers[Politics.DRAVEN] = Politics.RELIABLE
	_map.refresh()
	assert_str(String(_map.get_knowledge().holder_state(west))).is_equal(String(MapKnowledge.CONFIRMED))
	assert_array(_seal_families()).contains([Politics.DRAVEN])


func test_a_new_holder_holds_contested_ground_outright() -> void:
	_map.data.find_district(&"dist_east").contested = true
	_factions.tiers[Politics.MORVANE] = Politics.EXCELLENT
	_factions.tiers[Politics.SABLE] = Politics.EXCELLENT
	_screen.open()
	_map.select(&"dist_east")
	assert_str(_map.get_info_lines()[1]).is_equal("Confirmed: contested ground. House Morvane has a hand in its institutions.")
	_factions.holders[&"dist_east"] = Politics.SABLE
	_map.refresh()
	assert_str(_map.get_info_lines()[1]).is_equal("Confirmed: House Sable holds it.")


# --- Filters ---------------------------------------------------------------------------------------------------

func test_each_filter_hides_only_its_own_marks_and_home_and_the_pin_stay() -> void:
	_quests.statuses[&"quest_lead"] = QuestStatus.ACTIVE
	_roster.listening[MARA] = &"dist_east"
	_hq.held = [&"place_church"]
	_state.flags[&"flag_seen_west"] = true
	_map.location_source = func() -> StringName: return &"loc_home"
	_screen.open()
	var all: Dictionary = _layers()
	for layer: StringName in [MapMarks.PLACES, MapMarks.DESTINATION, MapMarks.LEADS, MapMarks.SEALS_LAYER,
			MapMarks.PEOPLE, MapMarks.HERE]:
		assert_bool(all.has(layer)).override_failure_message("no %s to begin with" % layer).is_true()
	var hides: Dictionary[StringName, StringName] = {MapFilters.MISSIONS: MapMarks.DESTINATION,
			MapFilters.LEADS: MapMarks.LEADS, MapFilters.TERRITORY: MapMarks.SEALS_LAYER,
			MapFilters.PEOPLE: MapMarks.PEOPLE}
	for category: StringName in hides:
		assert_bool(_map.toggle_filter(category)).is_true()
		var now: Dictionary = _layers()
		assert_bool(now.has(hides[category])).override_failure_message("%s still drawn" % category).is_false()
		assert_bool(now.has(MapMarks.HERE)).is_true()
		_map.toggle_filter(category)
		assert_dict(_layers()).is_equal(all)
	# Places: the church (a safehouse) and the plain places go with Places and Your people; home and the
	# mission's warehouse stay (their own categories).
	_map.toggle_filter(MapFilters.PLACES)
	_map.toggle_filter(MapFilters.PEOPLE)
	var kinds: Dictionary = _place_kinds()
	assert_bool(kinds.has(&"place_home")).is_true()
	assert_bool(kinds.has(&"place_church")).is_false()
	assert_bool(_map.targets().has(&"place_church")).is_false()
	assert_bool(_map.targets().has(&"place_warehouse")).is_true()
	assert_bool(_map.toggle_filter(MapFilters.HERE)).is_false()  # never hidden


func test_a_selection_a_filter_hides_moves_to_its_district() -> void:
	_screen.open()
	_map.select(&"place_church")
	_map.toggle_filter(MapFilters.PLACES)
	assert_str(String(_map.get_selected())).is_equal("dist_east")
	_map.select(&"place_church")  # not on the map now: ignored
	assert_str(String(_map.get_selected())).is_equal("dist_east")


func test_down_from_the_lowest_target_reaches_the_legend_and_interact_toggles_there() -> void:
	var reports: Array[bool] = []
	var on_reports := func() -> void: reports.append(true)
	EventBus.politics_requested.connect(on_reports)
	_screen.open()
	await _keys.next_frame()
	_map.select(_lowest())
	var selected: StringName = _map.get_selected()
	await _keys.press_later(&"move_down")
	assert_str(String(_map.get_legend_focus())).is_not_empty()
	assert_str(String(_map.get_selected())).is_equal(String(selected))
	# Along the row to Places, which explains its marks and offers to hide them.
	for i: int in MapFilters.CATEGORIES.size():
		await _keys.press_later(&"move_left")
	assert_str(String(_map.get_legend_focus())).is_equal(String(MapFilters.HERE))
	assert_str(_screen.get_hint()).not_contains("Family reports")
	await _keys.press_later(&"move_right")
	await _keys.press_later(&"move_right")
	await _keys.press_later(&"move_right")
	assert_str(String(_map.get_legend_focus())).is_equal(String(MapFilters.PLACES))
	assert_str(_map.get_info_lines()[0]).is_equal("Places")
	assert_bool("A dotted diamond: a place you have only heard of." in _map.get_info_lines()).is_true()
	assert_str(_screen.get_hint()).contains("[E] Hide")
	await _keys.press_later(&"interact")
	assert_bool(MapFilters.is_shown(MapFilters.PLACES)).is_false()
	assert_array(reports).is_empty()  # the family reports wait
	assert_str(_map.get_info_lines()[-1]).is_equal("Hidden from the map.")
	assert_str(_screen.get_hint()).contains("[E] Show")
	# The gamepad too: A shows them again.
	await _keys.send_later(Keys.button(JOY_BUTTON_A, true))
	await _keys.send_later(Keys.button(JOY_BUTTON_A, false))
	assert_bool(MapFilters.is_shown(MapFilters.PLACES)).is_true()
	# Up: back on the map, where interact opens the reports again.
	await _keys.press_later(&"move_up")
	assert_str(String(_map.get_legend_focus())).is_empty()
	assert_str(_screen.get_hint()).contains("Family reports")
	await _keys.press_later(&"interact")
	EventBus.politics_requested.disconnect(on_reports)
	assert_array(reports).is_equal([true])


func test_a_click_on_a_legend_entry_toggles_it() -> void:
	_screen.open()
	await _keys.next_frame()
	var legend: MapLegend = _map.get_node(^"Legend") as MapLegend
	var where: Vector2 = legend.get_global_transform_with_canvas() * legend.entry_rect(MapFilters.LEADS).get_center()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = where
		click.global_position = where
		legend.get_viewport().push_input(click)
	await _keys.next_frame()
	assert_bool(MapFilters.is_shown(MapFilters.LEADS)).is_false()
	assert_str(String(_map.get_legend_focus())).is_equal(String(MapFilters.LEADS))


# --- Q-51 with everything on, on the real map ------------------------------------------------------------------

func test_the_real_map_with_every_category_shows_no_digit_and_hides_bands_with_territory() -> void:
	_map.data = load(MapData.PATH) as MapData
	_map.quest_registry = load(QuestRegistry.PATH) as QuestRegistry
	_quests.registry = _map.quest_registry
	_state.flags = {&"flag_slice_active": true, &"flag_visited_loc_demo_hq": true}
	_roster.listening[MARA] = &"dist_lowtown"
	_hq.held = [&"place_anchor"]
	_factions.holders[&"dist_old_town"] = Politics.SABLE
	_factions.notes[&"dist_old_town"] = "Sable's carriages wait by the cathedral now."
	_factions.tiers[Politics.SABLE] = Politics.RELIABLE
	_screen.open()
	await get_tree().process_frame
	var digits := RegEx.create_from_string("[0-9]")
	var targets: Array = _map.targets().keys()
	for id: StringName in targets:
		_map.select(id)
		for text: String in _screen.get_texts():
			assert_object(digits.search(text)).override_failure_message("%s: %s" % [id, text]).is_null()
	for category: StringName in MapFilters.CATEGORIES:
		_map.set_legend_focus(category)
		for text: String in _screen.get_texts():
			assert_object(digits.search(text)).override_failure_message("%s: %s" % [category, text]).is_null()
		assert_float(_map.get_info_height()).override_failure_message(category).is_less_equal(
				_map.get_info_view_height())
	assert_float(_map.get_legend_width()).is_less_equal(GravenholmMap.VIEW_SIZE.x)
	assert_bool(_marks(MapMarks.PEOPLE).any(func(mark: Array) -> bool: return mark[2] == &"dist_lowtown")).is_true()
	assert_bool(_place_kinds().get(&"place_anchor", &"") == MapMarks.SAFEHOUSE).is_true()
	# Territory hidden: the layer keeps only the boundary's ink dots, no band of any house.
	_map.toggle_filter(MapFilters.TERRITORY)
	var image: Image = _map.get_map_canvas().get_layer_image()
	for y: int in image.get_height():
		for x: int in image.get_width():
			var colour: Color = image.get_pixel(x, y)
			if colour.a > 0.0:
				assert_bool(colour.r8 == 46 and colour.g8 == 30 and colour.b8 == 26) \
						.override_failure_message("a band at %d,%d" % [x, y]).is_true()
	assert_array(_marks(MapMarks.SEALS_LAYER)).is_empty()


# --- Helpers ----------------------------------------------------------------------------------------------------

## A lead `quest_lead` whose one objective, "Look behind the shed.", carries its own place (the shed).
func _lead() -> QuestData:
	var made := QuestData.new()
	made.id = &"quest_lead"
	made.kind = QuestData.LEAD
	var objective := ObjectiveData.new()
	objective.id = &"obj_look"
	objective.description = "Look behind the shed."
	objective.map_place = &"place_shed"
	made.objectives.append(objective)
	return made


func _inject(map: GravenholmMap) -> void:
	map.game_state = _state
	map.factions = _factions
	map.quests = _quests
	map.night_cycle = _cycle
	map.roster = _roster
	map.headquarters = _hq
	map.quest_registry = _quests.registry
	var registry := OperationRegistry.new()
	registry.operations.append(Fakes.operation())
	map.operation_registry = registry
	map.location_source = func() -> StringName: return &""


func _marks(layer: StringName) -> Array[Array]:
	return _map.get_map_canvas().get_marks().plan().filter(func(mark: Array) -> bool: return mark[0] == layer)


func _layers() -> Dictionary:
	var found: Dictionary = {}
	for mark: Array in _map.get_map_canvas().get_marks().plan():
		found[mark[0]] = true
	return found


func _place_kinds() -> Dictionary:
	var found: Dictionary = {}
	for mark: Array in _marks(MapMarks.PLACES):
		found[mark[2]] = mark[1]
	return found


func _seal_families() -> Array[StringName]:
	var found: Array[StringName] = []
	for mark: Array in _marks(MapMarks.SEALS_LAYER):
		found.append(_map.get_knowledge().shown_family(_map.data.find_district(mark[2])))
	return found


## The target lowest on the map (largest y): nothing lies below it.
func _lowest() -> StringName:
	var points: Dictionary[StringName, Vector2] = _map.targets()
	var best: StringName = &""
	for id: StringName in points:
		if best.is_empty() or points[id].y > points[best].y:
			best = id
	return best
