extends GdUnitTestSuite
## M14 plan §4D H9 (agent V): the map reads as a whole functioning town with Lowtown as one district of five: the
## great square as its heart, cafés, residential streets, a hospital, a tavern and the harbour market, with the
## existing reveal rules (Q-51): Lowtown's quay places only once Adrian has been to the quay.

const TOWN: Dictionary[StringName, StringName] = {
	&"place_market": &"dist_old_town", &"place_cafes": &"dist_old_town", &"place_old_lanes": &"dist_old_town",
	&"place_cathedral": &"dist_old_town", &"place_council": &"dist_heights", &"place_university": &"dist_scholars_hill",
	&"place_hospital": &"dist_scholars_hill", &"place_fish_market": &"dist_lowtown",
	&"place_terraces": &"dist_lowtown", &"place_anchor": &"dist_lowtown", &"place_barracks": &"dist_garrison",
}

var _data: MapData


func before_test() -> void:
	_data = load(MapData.PATH) as MapData


func test_the_town_has_its_heart_and_its_everyday_places() -> void:
	for id: StringName in TOWN:
		var place: MapPlaceData = _data.find_place(id)
		assert_object(place).override_failure_message(String(id)).is_not_null()
		assert_str(String(place.district)).override_failure_message(String(id)).is_equal(String(TOWN[id]))
	assert_str(_data.find_place(&"place_market").display_name).is_equal("The great square")
	var lowtown: int = 0
	for place: MapPlaceData in _data.places:
		lowtown += 1 if place.district == &"dist_lowtown" else 0
	assert_int(lowtown).is_less(_data.places.size() / 2)


func test_the_quay_places_are_known_only_once_adrian_has_been_there() -> void:
	var flags: Dictionary = {&"flag_slice_active": true}
	var knowledge := MapKnowledge.new(_data, func(flag: StringName) -> bool: return flags.get(flag, false))
	for id: StringName in [&"place_anchor", &"place_mission"]:
		assert_bool(knowledge.is_place_known(_data.find_place(id))).override_failure_message(String(id)).is_false()
	assert_bool(knowledge.is_place_known(_data.find_place(&"place_terraces"))).is_true()
	assert_bool(knowledge.is_place_known(_data.find_place(&"place_market"))).is_true()
	flags[&"flag_visited_loc_slice_docks"] = true
	for id: StringName in [&"place_anchor", &"place_mission"]:
		assert_bool(knowledge.is_place_known(_data.find_place(id))).override_failure_message(String(id)).is_true()
	var before: Dictionary = {}
	var nothing := MapKnowledge.new(_data, func(flag: StringName) -> bool: return before.get(flag, false))
	assert_bool(nothing.is_place_known(_data.find_place(&"place_terraces"))).is_false()
