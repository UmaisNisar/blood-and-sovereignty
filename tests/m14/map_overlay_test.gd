extends GdUnitTestSuite
## The map's knowledge layer and marks with the real plate and mask (M14 addendum 2, F6; §4E): every district has its
## own pixels, its name's anchor and its places on them, and a boundary with its neighbours; an **unknown** holder
## leaks nothing (no colour anywhere in the district, only the quiet boundary dots); **confirmed** draws a faint band of
## the house's dark just inside the edge and nothing deeper (no wash, no hatch) and never on water; **rumoured** breaks
## the band; **contested** confirmed ground alternates the two tones; the **mission ring** and its pennant never cover
## the place they mark.

var _data: MapData
var _overlay: MapOverlay
var _boundary: Dictionary[Vector2i, bool] = {}


func before_test() -> void:
	_data = load(MapData.PATH) as MapData
	_overlay = MapOverlay.from_data(_data)


func test_every_district_has_its_pixels_its_anchor_its_places_and_a_boundary() -> void:
	assert_object(_overlay).is_not_null()
	assert_object(_overlay.size).is_equal(_data.size)
	for which: int in _data.districts.size():
		var district: MapDistrictData = _data.districts[which]
		assert_int(_overlay.ring_pixels(which, 1).size()).override_failure_message(String(district.id)) \
				.is_greater(100)
		assert_str(_overlay.district_at(_data, Vector2i(district.anchor))).is_equal(district.id)
	for place: MapPlaceData in _data.places:
		assert_str(_overlay.district_at(_data, Vector2i(place.position))).override_failure_message(String(place.id)) \
				.is_equal(place.district)
		if place.footprint.has_area():
			assert_str(_overlay.district_at(_data, Vector2i(place.footprint.get_center()))) \
					.override_failure_message(String(place.id)).is_equal(place.district)
	assert_int(_overlay.boundary.size()).is_greater(200)
	assert_str(_overlay.district_at(_data, Vector2i(380, 215))).is_empty()  # the sea
	assert_str(_overlay.district_at(_data, Vector2i(180, 175))).is_empty()  # the harbour


func test_an_unknown_holder_leaks_no_colour() -> void:
	var states: Array[StringName] = []
	for district: MapDistrictData in _data.districts:
		states.append(MapKnowledge.UNKNOWN)
	var image: Image = _overlay.image(states, _palettes(), _contested())
	var allowed: Array[Color] = [Color(MapOverlay.INK, MapOverlay.BOUNDARY_ALPHA), Color.TRANSPARENT]
	var seen: Dictionary[Color, bool] = {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			seen[image.get_pixel(x, y)] = true
	for colour: Color in seen:
		assert_bool(allowed.any(func(each: Color) -> bool: return _same(each, colour))) \
				.override_failure_message("unknown shows %s" % colour.to_html()).is_true()


func test_confirmed_draws_a_faint_band_and_no_wash_and_rumoured_breaks_it() -> void:
	var lowtown: int = _index(&"dist_lowtown")
	var states: Array[StringName] = []
	for district: MapDistrictData in _data.districts:
		states.append(MapKnowledge.UNKNOWN)
	var sable: Array = MapCanvas.FAMILY_COLOURS[Politics.SABLE]
	states[lowtown] = MapKnowledge.CONFIRMED
	var confirmed: Image = _overlay.image(states, _palettes(), _contested())
	states[lowtown] = MapKnowledge.RUMOURED
	var rumoured: Image = _overlay.image(states, _palettes(), _contested())
	var counts: Dictionary[String, int] = {"band": 0, "deep": 0, "wet": 0, "broken": 0, "dashes": 0, "edge": 0}
	for i: int in _overlay.index.size():
		if _overlay.index[i] != lowtown + 1:
			continue
		var at := Vector2i(i % _overlay.size.x, floori(i / float(_overlay.size.x)))
		if _on_boundary(at):
			continue
		var depth: int = _overlay.ring[i]
		var one: Color = confirmed.get_pixelv(at)
		var other: Color = rumoured.get_pixelv(at)
		if _overlay.water[i] == 1:
			counts["wet"] += 1 if one.a > 0.0 or other.a > 0.0 else 0
			continue
		if depth >= MapOverlay.BAND_FROM and depth <= MapOverlay.BAND_TO:
			counts["band"] += 1 if _same(one, Color(sable[0], MapOverlay.BAND_ALPHA)) else 0
			counts["broken"] += 1 if other.a == 0.0 else 0
			counts["dashes"] += 1 if _same(other, Color(sable[0], MapOverlay.RUMOURED_BAND_ALPHA)) else 0
		elif depth == 1:
			counts["edge"] += 1 if one.a > 0.0 or other.a > 0.0 else 0
		else:
			counts["deep"] += 1 if one.a > 0.0 or other.a > 0.0 else 0
	assert_int(counts["wet"]).override_failure_message("water banded").is_zero()
	assert_int(counts["deep"]).override_failure_message("a wash or hatch inside the district").is_zero()
	assert_int(counts["edge"]).override_failure_message("the band covers the edge").is_zero()
	assert_int(counts["band"]).is_greater(500)
	assert_int(counts["broken"]).is_greater(100)  # gaps in the rumoured band
	assert_int(counts["dashes"]).is_greater(100)
	assert_float(MapOverlay.BAND_ALPHA).is_less_equal(0.5)  # faint
	assert_float(MapOverlay.RUMOURED_BAND_ALPHA).is_less(MapOverlay.BAND_ALPHA)


func test_the_mission_ring_never_covers_its_place() -> void:
	for place: MapPlaceData in _data.places:
		var box: Rect2 = MapCanvas.footprint(place)
		var marks: Array[PackedVector2Array] = MapMarks.mission_ring(box)
		assert_int(marks[1].size()).is_greater(12)
		for layer: PackedVector2Array in marks:
			for pixel: Vector2 in layer:
				assert_bool(box.has_point(pixel + Vector2(0.5, 0.5))) \
						.override_failure_message("%s: the ring covers %s" % [place.id, pixel]).is_false()
		var pennant := Rect2(MapMarks.pennant_origin(box), Vector2(4, MapMarks.PENNANT.size()))
		assert_bool(pennant.intersects(box)).override_failure_message("%s: the pennant covers it" % place.id) \
				.is_false()


## Old Town is contested: confirmed, its band alternates Veyr's plum and gold along both of its rings.
func test_contested_ground_alternates_the_two_tones() -> void:
	var old_town: int = _index(&"dist_old_town")
	var states: Array[StringName] = []
	for district: MapDistrictData in _data.districts:
		states.append(MapKnowledge.CONFIRMED)
	var image: Image = _overlay.image(states, _palettes(), _contested())
	var veyr: Array = MapCanvas.FAMILY_COLOURS[Politics.VEYR]
	var tones: Dictionary[int, Dictionary] = {1: {}, 2: {}}
	for i: int in _overlay.index.size():
		var depth: int = _overlay.ring[i]
		var at := Vector2i(i % _overlay.size.x, floori(i / float(_overlay.size.x)))
		if _overlay.index[i] != old_town + 1 or depth < MapOverlay.BAND_FROM or depth > MapOverlay.BAND_TO 				or _overlay.water[i] == 1 or _on_boundary(at):
			continue
		var colour: Color = image.get_pixelv(at)
		for tone: int in 2:
			if _same(colour, Color(veyr[tone], MapOverlay.BAND_ALPHA)):
				tones[depth - MapOverlay.BAND_FROM + 1][tone] = true
	assert_int(tones[1].size()).is_equal(2)
	assert_int(tones[2].size()).is_equal(2)


func _palettes() -> Array[Array]:
	var found: Array[Array] = []
	for district: MapDistrictData in _data.districts:
		found.append(MapCanvas.FAMILY_COLOURS[district.family])
	return found


func _contested() -> Array[bool]:
	var found: Array[bool] = []
	for district: MapDistrictData in _data.districts:
		found.append(district.contested)
	return found


func _index(id: StringName) -> int:
	for which: int in _data.districts.size():
		if _data.districts[which].id == id:
			return which
	return -1


func _on_boundary(at: Vector2i) -> bool:
	if _boundary.is_empty():
		for pixel: Vector2 in _overlay.boundary:
			_boundary[Vector2i(pixel)] = true
	return _boundary.has(at)


## Equal as an RGBA8 image stores them (a step of rounding either way); every fully transparent pixel is equal.
func _same(a: Color, b: Color) -> bool:
	if a.a8 == 0 or b.a8 == 0:
		return a.a8 == b.a8
	return absi(a.r8 - b.r8) <= 1 and absi(a.g8 - b.g8) <= 1 and absi(a.b8 - b.b8) <= 1 and absi(a.a8 - b.a8) <= 1
