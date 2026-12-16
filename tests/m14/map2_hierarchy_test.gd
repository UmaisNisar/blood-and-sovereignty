extends GdUnitTestSuite
## M14 §4E (agent MU): the map's layers over the illustrated plate, with the real map content and fake game state.
## - **Hierarchy:** the marks draw after the district names, in MapMarks.LAYERS order, and Adrian's pin is last.
## - **Boundaries are quiet** (dotted, faint ink) unless their district is selected or hovered (inked solid).
## - **No territory wash:** a band only inside the edge of a district whose holder Adrian knows; nothing for unknown.
## - **Places:** visited or public inked, heard-of (a flag) dotted, home in candle, unknown not drawn at all;
##   landmarks the plate draws unmarked but selectable.
## - **The destination** is ringed, once, and the pin never covers the ring or a marker.
## - **Q-51:** nothing on the layer or among the marks that the knowledge doesn't give.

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
	_here = &""  # the suite instance is shared between tests
	_state = Fakes.FakeState.new()
	_quests = Fakes.FakeQuests.new()
	_quests.registry = load(QuestRegistry.PATH) as QuestRegistry
	_factions = FactionFakes.FakeFactions.new()
	_cycle = M10Fakes.FakeCycle.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_state, _quests, _factions, _cycle]:
		_layer.add_child(node)
	_map = (load(MAP_SCENE) as PackedScene).instantiate() as GravenholmMap
	_map.data = load(MapData.PATH) as MapData
	_map.game_state = _state
	_map.factions = _factions
	_map.quests = _quests
	_map.night_cycle = _cycle
	_map.quest_registry = _quests.registry
	_map.operation_registry = load(OperationRegistry.PATH) as OperationRegistry
	_map.location_source = func() -> StringName: return _here
	_layer.add_child(_map)


func after_test() -> void:
	_layer.free()


## The slice's start at the HQ: home known and visited, tonight's warehouse operation planned (it rings the quay).
func _open_at_the_start() -> void:
	_state.flags = {&"flag_slice_active": true, &"flag_visited_loc_demo_hq": true}
	_cycle.planned = &"op_slice_warehouse"
	_here = &"loc_demo_hq"
	_map.open_for(GravenholmMap.CONTEXT_HQ)
	await get_tree().process_frame  # the names are laid out a frame later
	await get_tree().process_frame


func test_the_marks_draw_over_the_names_in_layer_order_and_the_pin_last() -> void:
	await _open_at_the_start()
	var canvas: MapCanvas = _map.get_map_canvas()
	assert_object(canvas.get_child(canvas.get_child_count() - 1)).is_same(canvas.get_marks())
	var plan: Array[Array] = canvas.get_marks().plan()
	var layers: Array[StringName] = []
	for mark: Array in plan:
		layers.append(mark[0])
	assert_array(layers).contains([MapMarks.PLACES, MapMarks.DESTINATION, MapMarks.SEALS_LAYER, MapMarks.HERE])
	var last: int = -1
	for layer: StringName in layers:
		assert_int(MapMarks.LAYERS.find(layer)).override_failure_message("%s out of order" % layer) \
				.is_greater_equal(last)
		last = MapMarks.LAYERS.find(layer)
	assert_str(String(plan[-1][0])).is_equal(String(MapMarks.HERE))
	assert_str(String(MapMarks.LAYERS[-1])).is_equal(String(MapMarks.HERE))


func test_boundaries_are_quiet_dots_unless_selected_or_hovered() -> void:
	await _open_at_the_start()
	var canvas: MapCanvas = _map.get_map_canvas()
	var image: Image = canvas.get_layer_image()
	var overlay: MapOverlay = canvas.overlay()
	var dotted: int = 0
	for pixel: Vector2 in overlay.boundary:
		var colour: Color = image.get_pixelv(Vector2i(pixel))
		assert_float(colour.a).override_failure_message("a loud boundary at %s" % pixel) \
				.is_less_equal(MapOverlay.BOUNDARY_ALPHA + 0.01)
		dotted += 1 if colour.a > 0.0 else 0
	assert_int(dotted).is_greater(0)
	assert_int(dotted).is_less_equal(ceili(overlay.boundary.size() * 0.6))  # dotted, not a solid line
	_map.select(&"dist_garrison")
	assert_array(canvas.inked_districts()).is_equal([&"dist_garrison"])
	_map.select(&"place_quay")  # a place inks the district it is in
	assert_array(canvas.inked_districts()).is_equal([&"dist_lowtown"])
	canvas.hovered = &"dist_heights"
	assert_array(canvas.inked_districts()).is_equal([&"dist_lowtown", &"dist_heights"])
	canvas.hovered = &""
	assert_array(canvas.inked_districts()).is_equal([&"dist_lowtown"])


func test_a_band_only_for_a_known_holder_and_never_a_wash() -> void:
	await _open_at_the_start()  # Heights, Lowtown, Garrison rumoured; Old Town and Scholars' Hill unknown
	_factions.tiers[Politics.DRAVEN] = Politics.RELIABLE  # the Garrison confirmed
	_map.refresh()
	var canvas: MapCanvas = _map.get_map_canvas()
	var knowledge: MapKnowledge = _map.get_knowledge()
	var image: Image = canvas.get_layer_image()
	var overlay: MapOverlay = canvas.overlay()
	var boundary: Dictionary[Vector2i, bool] = {}
	for pixel: Vector2 in overlay.boundary:
		boundary[Vector2i(pixel)] = true
	var banded: Dictionary[StringName, int] = {}
	for i: int in overlay.index.size():
		var at := Vector2i(i % overlay.size.x, floori(i / float(overlay.size.x)))
		if overlay.index[i] == 0 or boundary.has(at) or image.get_pixelv(at).a == 0.0:
			continue
		var district: MapDistrictData = _map.data.districts[overlay.index[i] - 1]
		assert_int(overlay.ring[i]).override_failure_message("%s coloured deep inside" % district.id) \
				.is_between(MapOverlay.BAND_FROM, MapOverlay.BAND_TO)
		assert_float(image.get_pixelv(at).a).is_less_equal(MapOverlay.BAND_ALPHA + 0.01)
		banded[district.id] = banded.get(district.id, 0) + 1
	for district: MapDistrictData in _map.data.districts:
		var known: bool = knowledge.holder_state(district) != MapKnowledge.UNKNOWN
		assert_bool(banded.get(district.id, 0) > 0).override_failure_message(String(district.id)).is_equal(known)
	assert_str(String(knowledge.holder_state(_map.data.find_district(&"dist_old_town")))) \
			.is_equal(String(MapKnowledge.UNKNOWN))
	assert_str(String(knowledge.holder_state(_map.data.find_district(&"dist_garrison")))) \
			.is_equal(String(MapKnowledge.CONFIRMED))


func test_places_are_inked_dotted_or_absent_as_adrian_knows_them() -> void:
	await _open_at_the_start()
	var kinds: Dictionary = _place_kinds()
	assert_str(String(kinds.get(&"place_hq", &""))).is_equal(String(MapMarks.HOME))
	# Review S4: his own quay, known because the slice is on, is his own street, not hearsay.
	assert_str(String(kinds.get(&"place_quay", &""))).is_equal(String(MapKnowledge.CONFIRMED))
	# Every other known place (lead's rule): no mark when the plate draws it (still selectable); inked when public
	# (no known_flag); dotted when only heard of through a flag. MA decides `drawn`.
	var public: int = 0
	for place: MapPlaceData in _map.get_knowledge().known_places():
		if place.home or _map.get_knowledge().is_visited(place):
			continue
		var seen: bool = place.known_flag.is_empty() or place.known_flag == MapMarks.COMMON_KNOWLEDGE \
				or (String(place.known_flag).begins_with(MapMarks.SEEN_ON_A_VISIT)
					and bool(_state.flags.get(place.known_flag, false)))
		var expected: String = "" if place.drawn else (String(MapKnowledge.CONFIRMED) if seen
				else String(MapKnowledge.RUMOURED))
		public += 1 if expected == String(MapKnowledge.CONFIRMED) else 0
		assert_str(String(kinds.get(place.id, &""))).override_failure_message(String(place.id)).is_equal(expected)
		assert_bool(_map.get_knowledge().targets().has(place.id)).is_true()
	assert_bool(kinds.has(&"place_cathedral")).override_failure_message("a landmark the plate draws").is_false()
	assert_int(public).override_failure_message("no public undrawn place to check").is_greater(0)
	for unknown: StringName in [&"place_anchor", &"place_mission", &"place_watch_box"]:
		assert_bool(kinds.has(unknown)).override_failure_message("%s drawn unknown" % unknown).is_false()
	_state.flags[&"flag_visited_loc_slice_docks"] = true
	_map.refresh()
	kinds = _place_kinds()
	assert_str(String(kinds.get(&"place_quay", &""))).is_equal(String(MapKnowledge.CONFIRMED))  # been there
	# Lead: the quay's tavern was seen on that visit, so it is inked, not "only heard of".
	assert_str(String(kinds.get(&"place_anchor", &""))).is_equal(String(MapKnowledge.CONFIRMED))
	# Distinct marks: inked solid against a dotted ring with no two ink pixels touching.
	assert_array(Array(MapMarks.MARKERS[MapKnowledge.CONFIRMED])).is_not_equal(
			Array(MapMarks.MARKERS[MapKnowledge.RUMOURED]))
	assert_int(_touching_ink(MapMarks.MARKERS[MapKnowledge.RUMOURED])).is_zero()
	assert_int(_touching_ink(MapMarks.MARKERS[MapKnowledge.CONFIRMED])).is_greater(4)


func test_the_destination_is_ringed_once_and_nothing_covers_it() -> void:
	await _open_at_the_start()
	var knowledge: MapKnowledge = _map.get_knowledge()
	assert_str(String(knowledge.destination)).is_equal("place_quay")
	var rings: Array[Array] = _marks_on(MapMarks.DESTINATION)
	assert_int(rings.size()).is_equal(1)
	assert_str(String(rings[0][2])).is_equal("place_quay")
	# Adrian stands there: the pin goes above the ring; neither touches the place's marker.
	_state.flags[&"flag_visited_loc_slice_docks"] = true
	_here = &"loc_slice_docks"
	_map.refresh()
	var box: Rect2 = MapCanvas.footprint(_map.data.find_place(&"place_quay"))
	var ring: Array[PackedVector2Array] = MapMarks.mission_ring(box)
	var marker := Rect2(MapMarks.centre(_map.data.find_place(&"place_quay")) - Vector2(3, 3), Vector2(7, 7))
	for pixel: Vector2 in ring[1]:
		assert_bool(marker.has_point(pixel + Vector2(0.5, 0.5))).override_failure_message("ring on the marker") \
				.is_false()
	for pixel: Vector2 in _map.get_map_canvas().here_pixels()[1]:
		assert_bool(pixel in ring[1]).override_failure_message("pin on the ring at %s" % pixel).is_false()
		assert_bool(marker.has_point(pixel + Vector2(0.5, 0.5))).override_failure_message("pin on the marker") \
				.is_false()


## Q-51 at nothing known (no flags, limited intelligence): no seal, no band, no place mark that isn't public, no pin;
## then each piece of knowledge adds only its own mark.
func test_the_layer_and_marks_show_nothing_the_knowledge_does_not_give() -> void:
	_map.open_for(GravenholmMap.CONTEXT_JOURNAL)
	await get_tree().process_frame
	var knowledge: MapKnowledge = _map.get_knowledge()
	var image: Image = _map.get_map_canvas().get_layer_image()
	var dots: Dictionary[Vector2i, bool] = {}
	for pixel: Vector2 in _map.get_map_canvas().overlay().boundary:
		dots[Vector2i(pixel)] = true
	for y: int in image.get_height():
		for x: int in image.get_width():
			var colour: Color = image.get_pixel(x, y)
			var district: StringName = _map.get_map_canvas().district_at(Vector2i(x, y))
			if colour.a > 0.0 and not district.is_empty() 					and knowledge.holder_state(_map.data.find_district(district)) == MapKnowledge.UNKNOWN:
				# Only the boundary's ink dots, which are common knowledge.
				assert_bool(dots.has(Vector2i(x, y)) and colour.r8 == 46 and colour.g8 == 30 and colour.b8 == 26) 						.override_failure_message("%s shows %s at %d,%d" % [district, colour.to_html(), x, y]).is_true()
	for mark: Array in _map.get_map_canvas().get_marks().plan():
		match mark[0]:
			MapMarks.PLACES, MapMarks.DESTINATION, MapMarks.SELECTION:
				assert_bool(knowledge.is_place_known(_map.data.find_place(mark[2]))) \
						.override_failure_message("%s marked unknown" % mark[2]).is_true()
			MapMarks.SEALS_LAYER:
				var state: StringName = knowledge.holder_state(_map.data.find_district(mark[2]))
				assert_str(String(state)).is_not_equal(String(MapKnowledge.UNKNOWN))
				assert_str(String(mark[1])).is_equal(String(state))
			MapMarks.HERE:
				fail("a pin with no location")
	assert_bool(_marks_on(MapMarks.SEALS_LAYER).any(func(mark: Array) -> bool:
			return mark[2] == &"dist_scholars_hill")).is_false()
	# Intelligence names Morvane: its seal appears, filled.
	_factions.tiers[Politics.MORVANE] = Politics.EXCELLENT
	_map.refresh()
	var seals: Array[Array] = _marks_on(MapMarks.SEALS_LAYER).filter(func(mark: Array) -> bool:
			return mark[2] == &"dist_scholars_hill")
	assert_int(seals.size()).is_equal(1)
	assert_str(String(seals[0][1])).is_equal(String(MapKnowledge.CONFIRMED))


## The pin's blue (Night 5) is its own: the plate never uses it, so the pin can't be lost in the town or mistaken.
func test_the_pins_colour_is_not_on_the_plate() -> void:
	var plate: Image = (load(MapData.PATH) as MapData).illustration.get_image()
	plate.convert(Image.FORMAT_RGBA8)
	var found: int = 0
	for y: int in plate.get_height():
		for x: int in plate.get_width():
			var colour: Color = plate.get_pixel(x, y)
			found += 1 if colour.a > 0.0 and colour.to_html(false) == MapCanvas.NIGHT_5.to_html(false) else 0
	assert_int(found).override_failure_message("the plate uses the pin's Night 5 in %d pixels" % found).is_zero()


func _place_kinds() -> Dictionary:
	var found: Dictionary = {}
	for mark: Array in _marks_on(MapMarks.PLACES):
		found[mark[2]] = mark[1]
	return found


func _marks_on(layer: StringName) -> Array[Array]:
	return _map.get_map_canvas().get_marks().plan().filter(func(mark: Array) -> bool: return mark[0] == layer)


## Ink pixels with an ink 4-neighbour in a pattern.
func _touching_ink(rows: PackedStringArray) -> int:
	var found: int = 0
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] != "k":
				continue
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var other := Vector2i(x, y) + step
				if other.y < rows.size() and other.x < rows[other.y].length() and rows[other.y][other.x] == "k":
					found += 1
	return found
