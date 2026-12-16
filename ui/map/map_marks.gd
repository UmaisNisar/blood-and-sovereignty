class_name MapMarks
extends Control
## The Gravenholm map's marks (M14 §4E; split out of MapCanvas): a child of the canvas, kept after the district
## names so it draws over them. Bottom to top (LAYERS), the owner's hierarchy above the plate and the names:
## - **places** Adrian knows that the plate doesn't single out, as a small 7×7 diamond on a Bone 3 backing at the
##   centre of the building (place_kind): inked solid once he has been there or when it is public
##   (MapKnowledge.CONFIRMED), a dotted diamond while he has only heard of it (RUMOURED), home in candle colour. A
##   place he doesn't know has no mark at all; a landmark the plate draws has none either (the plate is its mark);
## - **the destination** (MapKnowledge.destination, never home): a thin crimson ring round the building on a
##   parchment halo, and a small pennant on it, so the building stays visible;
## - **family seals** beside a district's name: filled when its holder is confirmed, hollow when rumoured, none
##   while unknown (Q-51);
## - **the selection** of a place: ink corner brackets on a parchment halo (a district's selection is its inked
##   edge, drawn by MapCanvas under the names);
## - **where Adrian is** (G1): a blue-ink map pin with a pale centre on a parchment halo, its tip on the top of his
##   place's footprint (above the ring when it is the destination), else just above his district's name. Its colour
##   (Night 5, used by nothing else) and shape keep it apart from everything else. Drawn last.
## M14 §4G (F3) adds three marks, each its own shape so none reads as another:
## - **leads:** a dark tag with a gold question mark (the guards' "?" language), its tail on the place's top right;
## - **safehouses:** a small lit house in place of the place's diamond;
## - **your people:** an eye to the right of a district's name where an informant listens (the seal is on the left).
## Each layer follows the MapFilters category the player has on (a hidden category draws nothing, and a place shown
## only by a hidden category isn't drawn); home, the selection and the pin are never filtered.
## `plan()` is what it draws, as data, so tests can read the hierarchy without a renderer. Whole pixels throughout.

## A place known through this kind of flag was seen on a visit, so it is inked, not dotted (lead, M14 §4E).
const SEEN_ON_A_VISIT := "flag_visited_"
## Review S4: a place known only because the slice is on (his own quay, the canal terraces) is his own streets, not
## hearsay, so it is inked too. "Dotted" stays for places known through a story flag that is hearsay.
const COMMON_KNOWLEDGE := &"flag_slice_active"
const PLACES := &"places"
const DESTINATION := &"destination"
const SEALS_LAYER := &"seals"
const SELECTION := &"selection"
const HERE := &"here"
const LEADS := &"leads"
const PEOPLE := &"people"
## Bottom to top. The pin is last: nothing covers it.
const LAYERS: Array[StringName] = [PLACES, DESTINATION, LEADS, SEALS_LAYER, PEOPLE, SELECTION, HERE]
const HOME := &"home"
const SAFEHOUSE := &"safehouse"
## A lead's tag: "w" a Bone 3 rim, "n" Night 2, "g" Candle 4 (the question mark); its tail tip is LEAD_TIP.
const LEAD_TAG: PackedStringArray = [".wwwwwww.", "wnnnnnnnw", "wnngggnnw", "wngnnngnw", "wnnnnngnw", "wnnnngnnw",
		"wnnngnnnw", "wnnnnnnnw", "wnnngnnnw", "wnnnnnnnw", "wnnwwwww.", "wnw......", "ww......."]
const LEAD_TIP := Vector2(0, 12)
## A safehouse: a square ink-framed badge on Bone 3 with a lit house in candle, centred on the place (a badge, not a
## diamond, so "yours" reads apart from "a place"; framed so it never sinks into the plate's own houses).
const SAFEHOUSE_MARK: PackedStringArray = [".wwwwwww.", "wkkkkkkkw", "wkwwcwwkw", "wkwcccwkw", "wkccccckw",
		"wkwcwcwkw", "wkwcwcwkw", "wkkkkkkkw", ".wwwwwww."]
const SAFEHOUSE_HALF := 4
## An informant's eye: "k" ink, "w" Bone 3; drawn on a Bone 3 halo.
const EYE: PackedStringArray = ["..kkkkk..", ".kwwkwwk.", "kwwkkkwwk", ".kwwkwwk.", "..kkkkk.."]
## Place markers, centred on the building: "k" ink, "c" candle, "w" the Bone 3 backing; "." the plate shows.
const MARKERS: Dictionary[StringName, PackedStringArray] = {
	MapKnowledge.CONFIRMED: ["...w...", "..wkw..", ".wkkkw.", "wkkkkkw", ".wkkkw.", "..wkw..", "...w..."],
	MapKnowledge.RUMOURED: ["...k...", "..w.w..", ".k...k.", "w.....w", ".k...k.", "..w.w..", "...k..."],
	HOME: ["...w...", "..wkw..", ".wkckw.", "wkccckw", ".wkckw.", "..wkw..", "...w..."],
}
const MARKER_HALF := 3
## Each family's seal, a small shield (Art Bible §3.3: a shape motif as well as a colour): "o" ink, "d" the
## family's dark, "l" its light. Rumoured, the field is left parchment and the motif drawn in the dark.
const SEALS: Dictionary[StringName, PackedStringArray] = {
	Politics.VEYR: ["ooooooo", "oldldlo", "olllllo", "odddddo", "odddddo", ".odddo.", "..odo..", "...o..."],
	Politics.DRAVEN: ["ooooooo", "odddddo", "oddlddo", "odldldo", "oldddlo", ".odddo.", "..odo..", "...o..."],
	Politics.MORVANE: ["ooooooo", "oddlddo", "oddlddo", "odllldo", "olllllo", ".olllo.", "..odo..", "...o..."],
	Politics.SABLE: ["ooooooo", "odllldo", "oldddlo", "oldddlo", "odllldo", ".odddo.", "..odo..", "...o..."],
}
const SEAL_SIZE := Vector2i(7, 8)
const SEAL_GAP := 3
## The mission pennant, its staff's foot on the ring: "k" ink, "c" crimson.
const PENNANT: PackedStringArray = ["kcc.", "kccc", "kcc.", "k...", "k..."]
## Where Adrian is: "k" ink, "b" Night 5 blue, "w" Bone 3; the tip is the bottom pixel (HERE_TIP).
const HERE_PIN: PackedStringArray = ["...kkk...", ".kkbbbkk.", ".kbbbbbk.", "kbbbwbbbk", "kbbwwwbbk", "kbbbwbbbk",
		".kbbbbbk.", ".kkbbbkk.", "..kkbkk..", "...kbk...", "....k...."]
const HERE_TIP := Vector2(4, 10)

## The canvas it marks (its knowledge, selection and name labels).
var canvas: MapCanvas = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## What is drawn, bottom to top: one [layer, kind, id, at] per mark, in LAYERS order. `kind` is the marker
## (MapKnowledge.CONFIRMED, RUMOURED or HOME) for places, the holder's state for seals; `at` is the pattern's
## top-left, the ring's place box centre, or the pin's tip. Nothing the knowledge doesn't give (Q-51).
func plan() -> Array[Array]:
	var found: Array[Array] = []
	var knowledge: MapKnowledge = canvas.knowledge if canvas != null else null
	if knowledge == null or knowledge.data == null:
		return found
	var data: MapData = knowledge.data
	var people: bool = MapFilters.is_shown(MapFilters.PEOPLE)
	for place: MapPlaceData in knowledge.known_places():
		if not MapFilters.place_shown(knowledge, place):
			continue
		var kind: StringName = SAFEHOUSE if people and place.id in knowledge.safehouses and not place.home \
				else place_kind(knowledge, place)
		if not kind.is_empty():
			var half: float = SAFEHOUSE_HALF if kind == SAFEHOUSE else MARKER_HALF
			found.append([PLACES, kind, place.id, centre(place) - Vector2(half, half)])
	var target: MapPlaceData = data.find_place(knowledge.destination)
	if target != null and not target.home and knowledge.is_place_known(target) \
			and MapFilters.is_shown(MapFilters.MISSIONS):
		found.append([DESTINATION, DESTINATION, target.id, centre(target)])
	if MapFilters.is_shown(MapFilters.LEADS):
		for place_id: StringName in knowledge.leads:
			var lead: MapPlaceData = data.find_place(place_id)
			if lead != null and knowledge.is_place_known(lead):
				found.append([LEADS, LEADS, place_id, lead_origin(lead)])
	for district: MapDistrictData in data.districts:
		if SEALS.has(knowledge.shown_family(district)) and MapFilters.is_shown(MapFilters.TERRITORY):
			found.append([SEALS_LAYER, knowledge.holder_state(district), district.id, seal_origin(district)])
	for district: MapDistrictData in data.districts:
		if people and knowledge.informants.has(district.id):
			found.append([PEOPLE, PEOPLE, district.id, eye_origin(district)])
	var chosen: MapPlaceData = data.find_place(canvas.selected)
	if chosen != null and knowledge.is_place_known(chosen):
		found.append([SELECTION, SELECTION, chosen.id, centre(chosen)])
	var tip: Vector2 = here_point()
	if tip.x >= 0.0:
		found.append([HERE, HERE, knowledge.here(), tip])
	return found


## The marker a known place gets (lead's rule, §4E): home in candle; none for a landmark the plate draws (its drawing
## is its mark; it stays selectable); inked once visited, or when it is a public place (no `known_flag`); dotted while
## Adrian has only heard of it through a flag or a mission. Unknown places never get here (known_places only).
static func place_kind(knowledge: MapKnowledge, place: MapPlaceData) -> StringName:
	if place.home:
		return HOME
	if place.drawn:
		return &""
	# Seen with his own eyes: visited, public (no flag), or known because he has been in the place that shows it
	# (a `flag_visited_*` flag: the quay's tavern, mission and watch box once he has walked the quay).
	# QA S3: a "seen on a visit" flag counts only once it is set; a place on the map through an open mission before
	# that (the Sable warehouse at New Game) is still "heard of".
	if knowledge.is_visited(place) or place.known_flag.is_empty() or place.known_flag == COMMON_KNOWLEDGE \
			or (String(place.known_flag).begins_with(SEEN_ON_A_VISIT) and knowledge.flag_set(place.known_flag)):
		return MapKnowledge.CONFIRMED
	return MapKnowledge.RUMOURED


## The centre of a place's building on the map, in whole pixels.
static func centre(place: MapPlaceData) -> Vector2:
	return MapCanvas.footprint(place).get_center().floor()


## The seal's top-left: left of the district's name, level with its first line.
func seal_origin(district: MapDistrictData) -> Vector2:
	var name_box: Rect2 = canvas.label_rect(district.id)
	if not name_box.has_area():
		return (district.anchor - Vector2(SEAL_SIZE.x + SEAL_GAP + 12, ceilf(SEAL_SIZE.y / 2.0))).floor()
	return Vector2(name_box.position.x - SEAL_SIZE.x - SEAL_GAP, name_box.position.y + 1).floor()


## The lead tag's top-left: its tail's tip just off the top right of the place's marker, so the marker stays clear.
static func lead_origin(place: MapPlaceData) -> Vector2:
	return centre(place) + Vector2(MARKER_HALF + 1, -MARKER_HALF - 1) - LEAD_TIP


## The informant eye's top-left: under the seal's place, left of the district's name, so the district's own marks
## (who holds it, who listens there) sit together by its name and away from the places.
func eye_origin(district: MapDistrictData) -> Vector2:
	var seal: Vector2 = seal_origin(district)
	return Vector2(seal.x + SEAL_SIZE.x - EYE[0].length() + 1, seal.y + SEAL_SIZE.y + 2).floor()


## The point Adrian's pin stands on (its tip), in map pixels, or (-1, -1) when the map doesn't know where he is.
func here_point() -> Vector2:
	var knowledge: MapKnowledge = canvas.knowledge if canvas != null else null
	if knowledge == null or knowledge.data == null:
		return Vector2(-1, -1)
	var place: MapPlaceData = knowledge.data.find_place(knowledge.here_place)
	if place != null:
		var box: Rect2 = MapCanvas.footprint(place)
		if place.id == knowledge.destination and not place.home:  # stand above the mission ring, not on it
			return Vector2(floorf(box.get_center().x), floorf(box.get_center().y) - ceilf(ring_radii(box).y) - 3)
		return Vector2(floorf(box.get_center().x), minf(box.position.y, box.get_center().y - MARKER_HALF) - 2)
	var district: MapDistrictData = knowledge.data.find_district(knowledge.here_district)
	if district == null:
		return Vector2(-1, -1)
	var name_box: Rect2 = canvas.label_rect(district.id)
	var top: float = name_box.position.y if name_box.has_area() else district.anchor.y - 6
	return Vector2(floorf(district.anchor.x), top - 1)


## The pin's pixels in map pixels: [the parchment halo, the pin's own pixels], or empty arrays when not shown.
func here_pixels() -> Array[PackedVector2Array]:
	var halo := PackedVector2Array()
	var pin := PackedVector2Array()
	var tip: Vector2 = here_point()
	if tip.x < 0.0:
		return [halo, pin]
	for y: int in HERE_PIN.size():
		for x: int in HERE_PIN[y].length():
			if HERE_PIN[y][x] != ".":
				pin.append(tip - HERE_TIP + Vector2(x, y))
	for pixel: Vector2 in pin:
		for offset: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			if not (pixel + offset) in pin and not (pixel + offset) in halo:
				halo.append(pixel + offset)
	return [halo, pin]


## The mission ring's pixels round `box`: [the parchment halo, the crimson ring]. Never inside the footprint. An
## ellipse fitted to the building (MapCanvas.footprint), so a long quay or ward block gets a tight oval rather than a
## circle that covers its neighbours; a compact building gets a circle.
static func mission_ring(box: Rect2) -> Array[PackedVector2Array]:
	var middle: Vector2 = box.get_center().floor()
	var radii: Vector2 = ring_radii(box)
	var halo := PackedVector2Array()
	var ring := PackedVector2Array()
	for y: int in range(-ceili(radii.y) - 2, ceili(radii.y) + 3):
		for x: int in range(-ceili(radii.x) - 2, ceili(radii.x) + 3):
			var at := Vector2(x, y)
			var scaled := Vector2(x / radii.x, y / radii.y)
			var level: float = scaled.length()
			if level == 0.0:
				continue
			# The distance to the ellipse, to first order: (f - 1) / |grad f|, with f = |p / radii|.
			var slope := Vector2(at.x / (radii.x * radii.x), at.y / (radii.y * radii.y)) / level
			var off: float = absf(level - 1.0) / slope.length()
			if off <= 0.5:
				ring.append(middle + at)
			elif off <= 1.3:
				halo.append(middle + at)
	return [halo, ring]


## The ring's half-axes: through the building's corners, clear of its marker, then 2 px out.
static func ring_radii(box: Rect2) -> Vector2:
	var half: Vector2 = box.size / 2.0 * sqrt(2.0)
	return Vector2(ceilf(maxf(half.x, MARKER_HALF + 1.0)), ceilf(maxf(half.y, MARKER_HALF + 1.0))) + Vector2(2, 2)


## Where the pennant's top-left pixel goes: its staff's foot on the ring, at the upper right.
static func pennant_origin(box: Rect2) -> Vector2:
	var foot: Vector2 = (box.get_center().floor() + Vector2(1, -1) * ring_radii(box) * 0.7071).floor()
	return foot - Vector2(0, PENNANT.size() - 1)


func _draw() -> void:
	var knowledge: MapKnowledge = canvas.knowledge if canvas != null else null
	for mark: Array in plan():
		var at: Vector2 = mark[3]
		match mark[0]:
			PLACES:
				var rows: PackedStringArray = SAFEHOUSE_MARK if mark[1] == SAFEHOUSE else MARKERS[mark[1]]
				_pattern(rows, at, {"k": MapCanvas.INK, "c": MapCanvas.CANDLE_3,
						"w": MapCanvas.BONE_3})
			LEADS:
				_pattern(LEAD_TAG, at, {"w": MapCanvas.BONE_3, "n": PixelUi.NIGHT_2,
						"g": PixelUi.role_color(PixelUi.Role.STORY)})
			PEOPLE:
				_pixels(halo(EYE, at), MapCanvas.BONE_3)
				_pattern(EYE, at, {"k": MapCanvas.INK, "w": MapCanvas.BONE_3})
			DESTINATION:
				var box: Rect2 = MapCanvas.footprint(knowledge.data.find_place(mark[2]))
				var ring: Array[PackedVector2Array] = mission_ring(box)
				_pixels(ring[0], MapCanvas.BONE_3)
				_pixels(ring[1], MapCanvas.CRIMSON_4)
				_pattern(PENNANT, pennant_origin(box), {"k": MapCanvas.INK, "c": MapCanvas.CRIMSON_4})
			SEALS_LAYER:
				var district: MapDistrictData = knowledge.data.find_district(mark[2])
				var family: StringName = knowledge.shown_family(district)
				var colours: Array = MapCanvas.FAMILY_COLOURS[family]
				var keys: Dictionary = {"o": MapCanvas.INK, "d": colours[0], "l": colours[1]} \
						if mark[1] == MapKnowledge.CONFIRMED else {"o": MapCanvas.INK, "d": MapCanvas.BONE_3,
						"l": colours[0]}
				_pattern(SEALS[family], at, keys)
			SELECTION:
				var place: MapPlaceData = knowledge.data.find_place(mark[2])
				var box: Rect2 = MapCanvas.footprint(place).merge(Rect2(at - Vector2(MARKER_HALF, MARKER_HALF),
						Vector2(MARKER_HALF * 2 + 1, MARKER_HALF * 2 + 1)))
				_brackets(box.grow(2))
			HERE:
				var marks: Array[PackedVector2Array] = here_pixels()
				_pixels(marks[0], MapCanvas.BONE_3)
				_pattern(HERE_PIN, at - HERE_TIP, {"k": MapCanvas.INK, "b": MapCanvas.NIGHT_5, "w": MapCanvas.BONE_3})


func _pattern(rows: PackedStringArray, origin: Vector2, keys: Dictionary) -> void:
	for y: int in rows.size():
		for x: int in rows[y].length():
			var key: String = rows[y][x]
			if keys.has(key):
				draw_rect(Rect2(origin + Vector2(x, y), Vector2.ONE), keys[key])


## The 4-neighbours round a pattern's drawn pixels that it doesn't draw itself: a one-pixel halo.
static func halo(rows: PackedStringArray, origin: Vector2) -> PackedVector2Array:
	var drawn: Dictionary[Vector2, bool] = {}
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] != ".":
				drawn[origin + Vector2(x, y)] = true
	var found := PackedVector2Array()
	for pixel: Vector2 in drawn:
		for offset: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			if not drawn.has(pixel + offset) and not (pixel + offset) in found:
				found.append(pixel + offset)
	return found


func _pixels(pixels: PackedVector2Array, colour: Color) -> void:
	for pixel: Vector2 in pixels:
		draw_rect(Rect2(pixel, Vector2.ONE), colour)


## Ink corner brackets round `box` on a parchment halo, so the selection reads over the plate.
func _brackets(box: Rect2) -> void:
	var a: Vector2 = box.position.floor()
	var b: Vector2 = box.end.floor() - Vector2.ONE
	var pixels: Array[Vector2] = []
	for corner: Vector2 in [a, Vector2(b.x, a.y), Vector2(a.x, b.y), b]:
		var sx: float = 1.0 if corner.x == a.x else -1.0
		var sy: float = 1.0 if corner.y == a.y else -1.0
		pixels.append_array([corner, corner + Vector2(sx, 0), corner + Vector2(sx * 2, 0), corner + Vector2(0, sy),
				corner + Vector2(0, sy * 2)])
	for pixel: Vector2 in pixels:
		draw_rect(Rect2(pixel - Vector2.ONE, Vector2(3, 3)), MapCanvas.BONE_3)
	for pixel: Vector2 in pixels:
		draw_rect(Rect2(pixel, Vector2.ONE), MapCanvas.NIGHT_1)
