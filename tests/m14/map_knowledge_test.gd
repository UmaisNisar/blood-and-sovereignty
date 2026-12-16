extends GdUnitTestSuite
## MapKnowledge (M14 plan E8; GDD §12.4.8, Q-51): who holds a district follows Adrian's intelligence tier on that
## family (unknown names no family; limited with a rumour reads "Rumoured"; reliable or excellent, or his own
## sighting, reads "Confirmed"); places appear only once known or visited (`flag_visited_<location>`); mission
## lines follow the active quest's open objectives and the planned operation; navigation steps to the nearest
## target in the pressed direction. Pure: fakes only.

const Fakes := preload("res://tests/m14/fixtures/map_fakes.gd")

var _flags: Dictionary[StringName, bool] = {}
var _tiers: Dictionary[StringName, StringName] = {}
var _map: MapKnowledge


func before_test() -> void:
	_flags = {}
	_tiers = {}
	_map = MapKnowledge.new(Fakes.data(), func(flag: StringName) -> bool: return _flags.get(flag, false),
			func(family: StringName) -> StringName: return _tiers.get(family, Politics.LIMITED),
			func(family: StringName) -> String: return {Politics.SABLE: "House Sable",
					Politics.MORVANE: "House Morvane"}.get(family, String(family)))


func test_unknown_names_no_family() -> void:
	var east: MapDistrictData = _map.data.find_district(&"dist_east")
	assert_str(_map.holder_state(east)).is_equal(MapKnowledge.UNKNOWN)
	assert_str(_map.shown_family(east)).is_empty()
	assert_str(_map.holder_line(east)).is_equal("Unknown: no one can say who holds it.")
	assert_bool("Morvane" in _map.holder_line(east)).is_false()


func test_a_rumour_at_limited_intelligence_reads_rumoured() -> void:
	var east: MapDistrictData = _map.data.find_district(&"dist_east")
	_flags[&"flag_heard_east"] = true
	assert_str(_map.holder_state(east)).is_equal(MapKnowledge.RUMOURED)
	assert_str(_map.holder_line(east)).is_equal("Rumoured: House Morvane holds it.")
	var west: MapDistrictData = _map.data.find_district(&"dist_west")
	assert_str(_map.holder_line(west)).is_equal("Rumoured: House Sable holds it.")


func test_reliable_or_excellent_intelligence_confirms_even_without_a_rumour() -> void:
	var east: MapDistrictData = _map.data.find_district(&"dist_east")
	for tier: StringName in [Politics.RELIABLE, Politics.EXCELLENT]:
		_tiers[Politics.MORVANE] = tier
		assert_str(_map.holder_state(east)).is_equal(MapKnowledge.CONFIRMED)
		assert_str(_map.holder_line(east)).is_equal("Confirmed: House Morvane holds it.")
	_tiers[Politics.MORVANE] = Politics.LIMITED
	assert_str(_map.holder_state(east)).is_equal(MapKnowledge.UNKNOWN)


func test_seeing_it_himself_confirms_at_limited_intelligence() -> void:
	var west: MapDistrictData = _map.data.find_district(&"dist_west")
	_flags[&"flag_seen_west"] = true
	assert_str(_map.holder_state(west)).is_equal(MapKnowledge.CONFIRMED)


func test_contested_ground_has_its_own_wording_and_no_family_means_unknown() -> void:
	var west: MapDistrictData = _map.data.find_district(&"dist_west")
	west.contested = true
	assert_str(_map.holder_line(west)).is_equal(
			"Rumoured: contested ground. House Sable has a hand in its institutions.")
	west.family = &""
	assert_str(_map.holder_state(west)).is_equal(MapKnowledge.UNKNOWN)


func test_discovered_places_appear_only_after_their_flag() -> void:
	assert_array(_ids(_map.known_places())).is_equal([&"place_home", &"place_church"])
	_flags[&"flag_shed"] = true
	assert_array(_ids(_map.known_places())).is_equal([&"place_home", &"place_church", &"place_shed"])
	var warehouse: MapPlaceData = _map.data.find_place(&"place_warehouse")
	assert_bool(_map.is_visited(warehouse)).is_false()
	_flags[MapKnowledge.visited_flag(&"loc_warehouse")] = true
	assert_str(MapKnowledge.visited_flag(&"loc_warehouse")).is_equal("flag_visited_loc_warehouse")
	assert_bool(_map.is_visited(warehouse)).is_true()
	assert_array(_ids(_map.known_places(&"dist_west"))).is_equal([&"place_home", &"place_warehouse"])
	assert_bool(_map.targets().has(&"place_warehouse")).is_true()


func test_the_mission_marker_follows_the_active_objectives_and_the_plan() -> void:
	var quests := Fakes.FakeQuests.new()
	quests.registry.quests.append(Fakes.quest())
	var registry := OperationRegistry.new()
	registry.operations.append(Fakes.operation())
	var cycle := Fakes.FakeQuests.new()  # no planned_operation(): no plan
	var data: MapData = _map.data
	assert_bool(MapKnowledge.missions_from(data, quests, quests.registry, cycle, registry).is_empty()).is_true()
	quests.statuses[&"quest_test"] = QuestStatus.ACTIVE
	_map.missions = MapKnowledge.missions_from(data, quests, quests.registry, cycle, registry)
	assert_array(Array(_map.mission_lines(&"place_warehouse"))).is_equal(["Mission: Free them."])
	assert_array(Array(_map.mission_lines(&"place_home"))).is_equal(["Mission: Report home."])
	# A mission destination is known while the mission points there, even before Adrian has been.
	assert_bool(_map.is_place_known(data.find_place(&"place_warehouse"))).is_true()
	var destinations: Array[StringName] = []
	for place: MapPlaceData in _map.mission_places(&"dist_west"):
		destinations.append(place.id)
	assert_array(destinations).is_equal([&"place_home", &"place_warehouse"])
	# One line per place: the first open objective there; the next one shows once it is done.
	var second := ObjectiveData.new()
	second.id = &"obj_ledger"
	second.description = "Find the ledger."
	quests.registry.quests[0].objectives.append(second)
	data.objective_places[MapData.objective_key(&"quest_test", &"obj_ledger")] = &"place_warehouse"
	_map.missions = MapKnowledge.missions_from(data, quests, quests.registry, cycle, registry)
	assert_array(Array(_map.mission_lines(&"place_warehouse"))).is_equal(["Mission: Free them."])
	quests.done["quest_test:obj_free"] = true
	_map.missions = MapKnowledge.missions_from(data, quests, quests.registry, cycle, registry)
	assert_array(Array(_map.mission_lines(&"place_warehouse"))).is_equal(["Mission: Find the ledger."])
	quests.done["quest_test:obj_ledger"] = true
	_map.missions = MapKnowledge.missions_from(data, quests, quests.registry, cycle, registry)
	assert_array(Array(_map.mission_lines(&"place_warehouse"))).is_empty()
	assert_bool(_map.is_place_known(data.find_place(&"place_warehouse"))).is_false()
	quests.statuses[&"quest_test"] = QuestStatus.COMPLETED
	var planned := PlannedCycle.new()
	planned.planned = &"op_test"
	_map.missions = MapKnowledge.missions_from(data, quests, quests.registry, planned, registry)
	assert_array(Array(_map.mission_lines(&"place_warehouse"))).is_equal(["Tonight's operation: The raid"])
	assert_array(Array(_map.mission_lines(&"place_home"))).is_empty()
	quests.free()
	cycle.free()
	planned.free()


## M14 review: an optional errand at home (read the intel on the desk) ahead of the mission doesn't hide its ring;
## a required one at home (go home) still means no ring.
func test_an_optional_home_objective_is_skipped_for_the_ring() -> void:
	var quests := Fakes.FakeQuests.new()
	var quest: QuestData = Fakes.quest()
	var errand := ObjectiveData.new()
	errand.id = &"obj_intel"
	errand.description = "Read the intel."
	errand.optional = true
	quest.objectives.insert(0, errand)
	quests.registry.quests.append(quest)
	quests.statuses[&"quest_test"] = QuestStatus.ACTIVE
	var data: MapData = _map.data
	data.objective_places[MapData.objective_key(&"quest_test", &"obj_intel")] = &"place_home"
	var registry := OperationRegistry.new()
	var planned := PlannedCycle.new()
	assert_str(MapKnowledge.destination_from(data, quests, quests.registry, planned, registry)) \
			.override_failure_message("an optional errand at home hid the mission's ring").is_equal(&"place_warehouse")
	data.objective_places.erase(MapData.objective_key(&"quest_test", &"obj_intel"))
	quests.free()
	planned.free()


## One destination ring (F6): the planned operation's place first, else the first open objective (quest order) the map
## points somewhere; never home (it has its own mark); nothing without an active quest or plan.
func test_the_destination_is_the_plan_else_the_next_mapped_objective_never_home() -> void:
	var quests := Fakes.FakeQuests.new()
	quests.registry.quests.append(Fakes.quest())
	var registry := OperationRegistry.new()
	registry.operations.append(Fakes.operation())
	var planned := PlannedCycle.new()
	var data: MapData = _map.data
	assert_str(MapKnowledge.destination_from(data, quests, quests.registry, planned, registry)).is_empty()
	quests.statuses[&"quest_test"] = QuestStatus.ACTIVE
	assert_str(MapKnowledge.destination_from(data, quests, quests.registry, planned, registry)) 			.is_equal(&"place_warehouse")  # obj_free, the first open one
	quests.done["quest_test:obj_free"] = true
	assert_str(MapKnowledge.destination_from(data, quests, quests.registry, planned, registry)) 			.is_empty()  # obj_report sends him home: no ring
	planned.planned = &"op_test"
	assert_str(MapKnowledge.destination_from(data, quests, quests.registry, planned, registry)) 			.is_equal(&"place_warehouse")  # the plan wins
	quests.free()
	planned.free()


func test_step_moves_to_the_nearest_target_that_way_or_stays() -> void:
	var points: Dictionary[StringName, Vector2] = {&"a": Vector2(0, 0), &"b": Vector2(50, 5), &"c": Vector2(20, 60),
			&"d": Vector2(200, 0)}
	assert_str(MapKnowledge.step(points, &"a", Vector2.RIGHT)).is_equal(&"b")
	assert_str(MapKnowledge.step(points, &"a", Vector2.DOWN)).is_equal(&"c")
	assert_str(MapKnowledge.step(points, &"a", Vector2.LEFT)).is_equal(&"a")
	assert_str(MapKnowledge.step(points, &"b", Vector2.RIGHT)).is_equal(&"d")
	assert_str(MapKnowledge.step(points, &"missing", Vector2.RIGHT)).is_equal(&"missing")


func _ids(places: Array[MapPlaceData]) -> Array[StringName]:
	var found: Array[StringName] = []
	for place: MapPlaceData in places:
		found.append(place.id)
	return found


class PlannedCycle:
	extends Node
	var planned: StringName = &""

	func planned_operation() -> StringName:
		return planned
