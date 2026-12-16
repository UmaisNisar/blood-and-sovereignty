extends GdUnitTestSuite
## Where Adrian is on the map (M14 addendum 3, G1; agent J2): a blue-ink pin on his current location's place when he
## knows that place, else on his district (never on, or naming, a place he hasn't discovered); the map opens with it
## selected and the info column says "You are here."; it follows SceneRouter.location_changed; and it is drawn apart
## from the mission ring, the places, the territory and the selection. In the notebook the map is on paper.

const MAP_SCENE := "res://ui/map/gravenholm_map.tscn"
const Fakes := preload("res://tests/m14/fixtures/map_fakes.gd")
const FactionFakes := preload("res://tests/m11/fixtures/ui_factions_fakes.gd")
const M10Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")

var _layer: CanvasLayer
var _state: Fakes.FakeState
var _quests: Fakes.FakeQuests
var _factions: FactionFakes.FakeFactions
var _cycle: M10Fakes.FakeCycle
var _map: GravenholmMap
var _here: StringName = &""


func before_test() -> void:
	_state = Fakes.FakeState.new()
	_quests = Fakes.FakeQuests.new()
	_quests.registry.quests.append(Fakes.quest())
	_factions = FactionFakes.FakeFactions.new()
	_factions.names = {Politics.SABLE: "House Sable", Politics.MORVANE: "House Morvane"}
	_cycle = M10Fakes.FakeCycle.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_state, _quests, _factions, _cycle]:
		_layer.add_child(node)
	_map = (load(MAP_SCENE) as PackedScene).instantiate() as GravenholmMap
	_map.data = Fakes.data()
	_map.game_state = _state
	_map.factions = _factions
	_map.quests = _quests
	_map.night_cycle = _cycle
	_map.quest_registry = _quests.registry
	_map.operation_registry = OperationRegistry.new()
	_map.location_source = func() -> StringName: return _here
	_layer.add_child(_map)


func after_test() -> void:
	_layer.free()


func test_the_pin_stands_on_his_place_and_the_map_opens_on_it() -> void:
	_here = &"loc_home"
	_map.open_for(GravenholmMap.CONTEXT_JOURNAL)
	var knowledge := _map.get_knowledge()
	assert_str(String(knowledge.here_place)).is_equal("place_home")
	assert_str(String(knowledge.here_district)).is_equal("dist_west")
	assert_str(String(_map.get_selected())).is_equal("place_home")
	assert_array(Array(_map.get_info_lines())).contains(["You are here."])
	var canvas := _map.get_map_canvas()
	var box: Rect2 = MapCanvas.footprint(_map.data.find_place(&"place_home"))
	var tip: Vector2 = canvas.here_point()
	assert_float(tip.x).is_equal(floorf(box.get_center().x))
	assert_bool(tip.y < box.position.y).is_true()  # above the place, never over it
	for pixel: Vector2 in canvas.here_pixels()[1]:
		assert_bool(box.has_point(pixel + Vector2(0.5, 0.5))).override_failure_message(str(pixel)).is_false()
	# Choosing another target, the info stops saying it; choosing his district says he is in it.
	_map.select(&"place_church")
	assert_array(Array(_map.get_info_lines())).not_contains(["You are here."])
	_map.select(&"dist_west")
	assert_array(Array(_map.get_info_lines())).contains(["You are in this district."])


func test_a_place_he_has_not_discovered_shows_only_his_district() -> void:
	_here = &"loc_warehouse"  # known only once visited (flag_visited_loc_warehouse), and no mission sends him there
	_map.open_for(GravenholmMap.CONTEXT_JOURNAL)
	var knowledge := _map.get_knowledge()
	assert_str(String(knowledge.here_place)).is_empty()
	assert_str(String(knowledge.here_district)).is_equal("dist_west")
	assert_bool(knowledge.targets().has(&"place_warehouse")).is_false()
	assert_str(String(_map.get_selected())).is_equal("dist_west")
	var lines: PackedStringArray = _map.get_info_lines()
	assert_array(Array(lines)).contains(["You are here."])
	for line: String in lines:
		assert_str(line.to_lower()).not_contains("warehouse")
	var canvas := _map.get_map_canvas()
	var warehouse: Rect2 = MapCanvas.footprint(_map.data.find_place(&"place_warehouse")).grow(4)
	for pixel: Vector2 in canvas.here_pixels()[1]:
		assert_bool(warehouse.has_point(pixel)).override_failure_message("the pin gives the place away").is_false()
	var anchor: Vector2 = _map.data.find_district(&"dist_west").anchor
	assert_float(absf(canvas.here_point().x - anchor.x)).is_less_equal(1.0)
	# Once he has been there, the place is known and the pin moves onto it.
	_state.flags[&"flag_visited_loc_warehouse"] = true
	_map.open_for(GravenholmMap.CONTEXT_JOURNAL)
	assert_str(String(_map.get_knowledge().here_place)).is_equal("place_warehouse")


func test_a_location_with_no_place_uses_its_district_and_an_unknown_one_shows_no_pin() -> void:
	_map.data.location_districts[&"loc_back_yard"] = &"dist_east"
	_here = &"loc_back_yard"
	_map.open_for(GravenholmMap.CONTEXT_HQ)
	assert_str(String(_map.get_knowledge().here())).is_equal("dist_east")
	assert_str(String(_map.get_selected())).is_equal("dist_east")
	_here = &"loc_nowhere_on_the_map"
	_map.open_for(GravenholmMap.CONTEXT_HQ)
	assert_str(String(_map.get_knowledge().here())).is_empty()
	assert_array(Array(_map.get_map_canvas().here_pixels()[1])).is_empty()
	assert_array(Array(_map.get_info_lines())).not_contains(["You are here."])


func test_it_follows_a_location_change_while_shown() -> void:
	_here = &"loc_home"
	_map.open_for(GravenholmMap.CONTEXT_JOURNAL)
	var before: Vector2 = _map.get_map_canvas().here_point()
	_state.flags[&"flag_visited_loc_warehouse"] = true
	_here = &"loc_warehouse"
	SceneRouter.location_changed.emit(&"loc_warehouse")
	assert_str(String(_map.get_knowledge().here_place)).is_equal("place_warehouse")
	assert_vector(_map.get_map_canvas().here_point()).is_not_equal(before)


## Apart from everything else on the plan: its own colour (Night 5 is used by no family, the ring, the places or the
## selection), its own shape, and never over the mission ring when he stands at the destination.
func test_the_pin_is_drawn_apart_from_the_ring_the_places_the_territory_and_the_selection() -> void:
	var others: Array[Color] = [MapCanvas.INK, MapCanvas.NIGHT_1, MapCanvas.BONE_3, MapCanvas.CRIMSON_4,
			MapCanvas.CANDLE_3, MapCanvas.STONE_3, MapCanvas.PARCHMENT]
	for colours: Array in MapCanvas.FAMILY_COLOURS.values():
		for colour: Color in colours:
			others.append(colour)
	assert_bool(MapCanvas.NIGHT_5 in others).is_false()
	assert_bool("b" in "".join(MapMarks.HERE_PIN)).is_true()
	# He stands at the destination: the pin and the ring share no pixel.
	_quests.statuses[&"quest_test"] = QuestStatus.ACTIVE
	_state.flags[&"flag_visited_loc_warehouse"] = true
	_here = &"loc_warehouse"
	_map.open_for(GravenholmMap.CONTEXT_JOURNAL)
	var knowledge := _map.get_knowledge()
	assert_str(String(knowledge.destination)).is_equal(String(knowledge.here_place))
	var ring: Array[PackedVector2Array] = MapMarks.mission_ring(MapCanvas.footprint(_map.data.find_place(
			knowledge.destination)))
	for pixel: Vector2 in _map.get_map_canvas().here_pixels()[1]:
		assert_bool(pixel in ring[1]).override_failure_message("pin over the ring at %s" % pixel).is_false()


func test_in_the_notebook_the_map_is_on_paper() -> void:
	_here = &"loc_home"
	_map.open_for(GravenholmMap.CONTEXT_JOURNAL)
	var heading := _map.find_child("Info", true, false).find_children("*", "Label", true, false)[0] as Label
	assert_that(heading.get_theme_color(&"font_color")).is_equal(PaperInk.role_color(PixelUi.Role.PRIMARY))
	_map.open_for(GravenholmMap.CONTEXT_HQ)
	heading = _map.find_child("Info", true, false).find_children("*", "Label", true, false)[0] as Label
	assert_that(heading.get_theme_color(&"font_color")).is_equal(PixelUi.role_color(PixelUi.Role.PRIMARY))
