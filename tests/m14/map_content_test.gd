extends GdUnitTestSuite
## The authored map, content/world/gravenholm_map.tres (M14 plan E8): the five `[PROPOSED]` districts of Narrative
## Bible §1, each with a family from Politics.FAMILIES and a closed boundary inside the map; every anchor and place
## inside its own district; unique ids; every flag it reads registered (the visited flags of
## its locations too); every objective it points at exists in the quest registry; no digit in any authored
## text (Q-51); and every district and known place reachable with the four directions, at the slice's start and
## with everything known.

const LOCATIONS_PATH := "res://content/locations/location_registry.tres"
const DISTRICTS: Array[StringName] = [&"dist_old_town", &"dist_heights", &"dist_lowtown", &"dist_garrison",
		&"dist_scholars_hill"]

var _data: MapData


func before_test() -> void:
	_data = load(MapData.PATH) as MapData


func test_the_five_districts_on_the_mask_with_a_family_each() -> void:
	assert_object(_data).is_not_null()
	assert_object(_data.illustration).is_not_null()
	assert_object(_data.mask).is_not_null()
	var ids: Array[StringName] = []
	var mask: Image = _data.mask.get_image()
	for district: MapDistrictData in _data.districts:
		ids.append(district.id)
		assert_bool(district.family in Politics.FAMILIES).override_failure_message(String(district.id)).is_true()
		# Its name's anchor (and keyboard stop) sits on its own colour of the mask.
		assert_object(mask.get_pixelv(Vector2i(district.anchor))).override_failure_message(String(district.id)) 				.is_equal(district.mask_colour)
	assert_array(ids).contains_exactly_in_any_order(DISTRICTS)
	assert_object(_data.size).is_equal(GravenholmMap.VIEW_SIZE)  # shown whole at 1:1 (lead, M14)
	assert_object(Vector2i(_data.illustration.get_size())).is_equal(_data.size)
	assert_object(Vector2i(_data.mask.get_size())).is_equal(_data.size)


func test_places_sit_in_their_district_with_unique_ids() -> void:
	var seen: Dictionary[StringName, bool] = {}
	var mask: Image = _data.mask.get_image()
	for place: MapPlaceData in _data.places:
		assert_bool(seen.has(place.id)).override_failure_message("duplicate %s" % place.id).is_false()
		seen[place.id] = true
		var district: MapDistrictData = _data.find_district(place.district)
		assert_object(district).override_failure_message("%s: no district %s" % [place.id, place.district]) 				.is_not_null()
		assert_object(mask.get_pixelv(Vector2i(place.position))).override_failure_message("%s is outside %s" % [
				place.id, place.district]).is_equal(district.mask_colour)
		# A place the plate doesn't single out has a footprint, so the map can ink it once visited.
		assert_bool(place.drawn or place.footprint.has_area()).override_failure_message(String(place.id)).is_true()
		if place.footprint.has_area():
			assert_bool(place.footprint.grow(1).has_point(place.position)).override_failure_message(String(place.id)) 					.is_true()
	var homes: int = 0
	for place: MapPlaceData in _data.places:
		homes += 1 if place.home else 0
	assert_int(homes).is_equal(1)


func test_every_flag_location_and_objective_it_reads_exists() -> void:
	var flags := load(IdRegistry.FLAGS_PATH) as IdRegistry
	var locations := load(LOCATIONS_PATH) as LocationRegistry
	var read: Array[StringName] = []
	for district: MapDistrictData in _data.districts:
		read.append_array([district.rumour_flag, district.confirm_flag])
	for place: MapPlaceData in _data.places:
		read.append(place.known_flag)
		if not place.location_id.is_empty():
			assert_bool(locations.scenes.has(place.location_id)).override_failure_message(String(place.location_id)) \
					.is_true()
			# The GuidanceDirector sets a visited flag only when it is registered, so an unregistered one never shows.
			read.append(MapKnowledge.visited_flag(place.location_id))
	for flag: StringName in read:
		if not flag.is_empty():
			assert_bool(flags.has(flag)).override_failure_message("unregistered flag %s" % flag).is_true()
	var quests := load(QuestRegistry.PATH) as QuestRegistry
	for key: StringName in _data.objective_places:
		var parts: PackedStringArray = String(key).split(":")
		var quest: QuestData = quests.find(StringName(parts[0]))
		assert_object(quest).override_failure_message(String(key)).is_not_null()
		assert_object(quest.find_objective(StringName(parts[1]))).override_failure_message(String(key)).is_not_null()
		assert_object(_data.find_place(_data.objective_places[key])).is_not_null()


func test_no_digit_in_any_authored_text() -> void:
	var digits := RegEx.create_from_string("[0-9]")
	var texts := PackedStringArray()
	for district: MapDistrictData in _data.districts:
		texts.append_array([district.display_name, district.description])
	for place: MapPlaceData in _data.places:
		texts.append_array([place.display_name, place.description])
	for text: String in texts:
		assert_bool(text.is_empty()).is_false()
		assert_object(digits.search(text)).override_failure_message(text).is_null()


func test_every_target_is_reachable_with_the_four_directions() -> void:
	var start := {&"flag_slice_active": true}
	var everything := {&"flag_slice_active": true, &"flag_visited_loc_slice_docks": true,
			&"flag_visited_loc_slice_warehouse": true, &"flag_visited_loc_demo_hq": true}
	for flags: Dictionary in [{}, start, everything]:
		var knowledge := MapKnowledge.new(_data, func(flag: StringName) -> bool: return flags.get(flag, false))
		var points: Dictionary[StringName, Vector2] = knowledge.targets()
		var reached: Dictionary[StringName, bool] = {DISTRICTS[0]: true}
		var queue: Array[StringName] = [DISTRICTS[0]]
		while not queue.is_empty():
			var at: StringName = queue.pop_front()
			for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				var next: StringName = MapKnowledge.step(points, at, direction)
				if not reached.has(next):
					reached[next] = true
					queue.append(next)
		for id: StringName in points:
			assert_bool(reached.has(id)).override_failure_message("%s can't be reached (%s)" % [id, flags]).is_true()
