class_name MapCanvas
extends Control
## Draws the Gravenholm map (M14 addendum 2, F6; reworked for the illustrated plate, §4E) at 1:1, never panned or
## scaled, in the owner's hierarchy:
## 1–2. **the plate** (geography, streets, landmarks: MapData.illustration), which nothing here buries;
## 3. **district boundaries and names:** MapOverlay's quiet dotted boundary (and, for a known holder, a faint band of
##    the house's colour inside the edge; never a wash), the district's edge inked solid only while it is selected
##    or hovered, and the names as restrained Labels (pale capitals, a 1 px dark outline, a soft dark plaque) at each
##    anchor;
## 4–6. **the marks** (MapMarks, a child kept after the names): places, the destination, the seals, the selection
##    and Adrian's pin, last.
## Draws nothing the knowledge doesn't give it: an unknown holder has no band and no seal. Without the plate and mask
## (test data), the boundaries and bands are drawn from the district polygons. Clicks report the map pixel
## (`pressed`); the mouse over a district inks its edge (`hovered`). Pixel art: whole pixels.

signal pressed(at: Vector2i)

const NIGHT_1 := Color("#0B0E1A")
const STONE_3 := Color("#5C606B")
const BONE_3 := Color("#F6F0E2")
const PARCHMENT := Color("#E8DCC4")
const NIGHT_7 := Color("#8397B8")
const INK := Color("#2E1E1A")
const CANDLE_3 := Color("#C9741F")
const CRIMSON_4 := Color("#B8293D")
## Art Bible §3.3 accent pairs, [dark, light]: the seals' colours, and the band's (the dark; contested ground
## alternates both).
const FAMILY_COLOURS: Dictionary[StringName, Array] = {
	Politics.VEYR: [Color("#4B2A4F"), Color("#C9A54A")],
	Politics.DRAVEN: [Color("#3E4A34"), Color("#7C8A6A")],
	Politics.MORVANE: [Color("#3F8A84"), Color("#A8C9A0")],
	Politics.SABLE: [Color("#1C1A1F"), Color("#9AA0A8")],
}
## Adrian's pin only (MapMarks.HERE_PIN).
const NIGHT_5 := Color("#3D5278")
## A place the plate doesn't draw and that has no footprint: a 3×3 mark.
const DEFAULT_FOOTPRINT := Vector2(3, 3)
## District names (hierarchy level 3): the small type in pale capitals with a solid 1 px Night 1 outline, on a soft
## dark plaque at partial alpha (owner, 2026-11-11: dark ink with a pale halo was unreadable on the green plate).
const LABEL_SIZE := PixelUi.FONT_SMALL
const LABEL_TEXT := Color("#F6F0E2")
const LABEL_OUTLINE := Color("#0B0E1A")
const LABEL_OUTLINE_SIZE := 2
const LABEL_PLAQUE := Color(0.078, 0.106, 0.176, 0.6)
const LABEL_LINE_SPACING := -3
## Greybox (test data) boundaries.
const GREYBOX_LINE_ALPHA := 0.5

var knowledge: MapKnowledge = null
var selected: StringName = &""
## The district under the mouse, or empty: its edge is inked like the selection's.
var hovered: StringName = &""

var _overlay: MapOverlay = null
var _overlay_data: MapData = null
var _layer: ImageTexture = null
var _layer_key: String = ""
var _labels: Dictionary[StringName, Label] = {}
## District id → its edge pixels (ring 1), built on first use.
var _edges: Dictionary[StringName, PackedVector2Array] = {}
var _marks: MapMarks = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	_marks = MapMarks.new()
	_marks.name = "Marks"
	_marks.canvas = self
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_marks)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(Vector2i(click.position.floor()))
		accept_event()
	var motion := event as InputEventMouseMotion
	if motion != null:
		_set_hovered(district_at(Vector2i(motion.position.floor())))


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hovered(&"")


## The mask's lookups for the current data (null for test data without a mask).
func overlay() -> MapOverlay:
	var data: MapData = knowledge.data if knowledge != null else null
	if data != _overlay_data:
		_overlay_data = data
		_overlay = MapOverlay.from_data(data)
		_layer_key = ""
		_edges.clear()
	return _overlay


## The marks layer (places, the destination, the seals, the selection, the pin).
func get_marks() -> MapMarks:
	return _marks


## The district `selected` is, or is in.
func selected_district() -> StringName:
	if knowledge == null or knowledge.data == null:
		return &""
	var place: MapPlaceData = knowledge.data.find_place(selected)
	return place.district if place != null else selected


## The districts whose edge is inked solid now: the selected one's, then the hovered one's. Every other boundary
## stays a quiet dotted line.
func inked_districts() -> Array[StringName]:
	var found: Array[StringName] = []
	if knowledge == null or knowledge.data == null:
		return found
	for id: StringName in [selected_district(), hovered]:
		if not id.is_empty() and not id in found and knowledge.data.find_district(id) != null:
			found.append(id)
	return found


## The district id under map pixel `at` (mask, else polygons), or empty.
func district_at(at: Vector2i) -> StringName:
	if knowledge == null or knowledge.data == null:
		return &""
	if overlay() != null:
		return _overlay.district_at(knowledge.data, at)
	for district: MapDistrictData in knowledge.data.districts:
		if district.polygon.size() >= 3 and Geometry2D.is_point_in_polygon(Vector2(at) + Vector2(0.5, 0.5), district.polygon):
			return district.id
	return &""


## Where a place stands on the map: its footprint, or a small mark round its position.
static func footprint(place: MapPlaceData) -> Rect2:
	if place.footprint.has_area():
		return place.footprint
	return Rect2((place.position - DEFAULT_FOOTPRINT / 2.0).floor(), DEFAULT_FOOTPRINT)


## The district names as shown (tests: no digit; they are common knowledge, never a holder).
func get_label_texts() -> PackedStringArray:
	var found := PackedStringArray()
	for id: StringName in _labels:
		found.append(_labels[id].text)
	return found


## Where district `id`'s name is lettered, in map pixels (empty until it is laid out).
func label_rect(id: StringName) -> Rect2:
	var label: Label = _labels.get(id)
	return Rect2(label.position, label.size) if label != null and label.size.y > 0.0 else Rect2()


## Adrian's pin (MapMarks): its tip, or (-1, -1) when the map doesn't know where he is.
func here_point() -> Vector2:
	return _marks.here_point()


## Adrian's pin (MapMarks): [its parchment halo, its own pixels].
func here_pixels() -> Array[PackedVector2Array]:
	return _marks.here_pixels()


func _draw() -> void:
	if knowledge == null or knowledge.data == null:
		return
	var data: MapData = knowledge.data
	_sync_labels(data)
	draw_rect(Rect2(Vector2.ZERO, Vector2(data.size)), PARCHMENT)
	if data.illustration != null:
		draw_texture(data.illustration, Vector2.ZERO)
	else:
		for water: PackedVector2Array in data.water:
			draw_colored_polygon(water, NIGHT_7)
	if overlay() != null:
		draw_texture(_layer_texture(data), Vector2.ZERO)
	else:
		for district: MapDistrictData in data.districts:
			_draw_greybox(district)
	for id: StringName in inked_districts():
		_draw_edge(data, id)
	_marks.queue_redraw()


## The boundary and band layer as drawn now (tests), or null without a mask.
func get_layer_image() -> Image:
	return _layer_texture(knowledge.data).get_image() if knowledge != null and overlay() != null else null


func _layer_texture(data: MapData) -> ImageTexture:
	var states: Array[StringName] = []
	var palettes: Array[Array] = []
	var contested: Array[bool] = []
	var territory: bool = MapFilters.is_shown(MapFilters.TERRITORY)  # §4G: hidden, the bands go; the dots stay
	for district: MapDistrictData in data.districts:
		states.append(knowledge.holder_state(district) if territory else MapKnowledge.UNKNOWN)
		palettes.append(FAMILY_COLOURS.get(knowledge.shown_family(district), [INK, INK]))
		contested.append(knowledge.is_contested(district))
	var key: String = str(states, palettes, contested)
	if key != _layer_key or _layer == null:
		_layer_key = key
		_layer = ImageTexture.create_from_image(_overlay.image(states, palettes, contested))
	return _layer


## Test data: a quiet boundary line, and a known holder's band as a faint line of the house's dark just inside it.
func _draw_greybox(district: MapDistrictData) -> void:
	if district.polygon.size() < 3:
		return
	_polyline(district.polygon, Color(INK, GREYBOX_LINE_ALPHA))
	var family: StringName = knowledge.shown_family(district)
	if FAMILY_COLOURS.has(family) and MapFilters.is_shown(MapFilters.TERRITORY):
		var inset := PackedVector2Array()
		for point: Vector2 in district.polygon:
			inset.append((point + (district.anchor - point).normalized() * 2.0).floor())
		_polyline(inset, Color(FAMILY_COLOURS[family][0], MapOverlay.BAND_ALPHA))


## District `id`'s whole edge inked solid.
func _draw_edge(data: MapData, id: StringName) -> void:
	var district: MapDistrictData = data.find_district(id)
	if overlay() == null:
		_polyline(district.polygon, NIGHT_1, 2.0)
		return
	if not _edges.has(id):
		_edges[id] = _overlay.ring_pixels(data.districts.find(district), 1)
	for pixel: Vector2 in _edges[id]:
		draw_rect(Rect2(pixel, Vector2.ONE), NIGHT_1)


func _set_hovered(id: StringName) -> void:
	if id != hovered:
		hovered = id
		queue_redraw()


## One name Label per district at its anchor: "The" dropped, capitals, at most two lines. The marks stay after them.
func _sync_labels(data: MapData) -> void:
	for district: MapDistrictData in data.districts:
		if _labels.has(district.id):
			continue
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		PixelUi.style_label(label, LABEL_TEXT)
		label.add_theme_font_size_override(&"font_size", LABEL_SIZE)
		label.add_theme_constant_override(&"line_spacing", LABEL_LINE_SPACING)
		label.add_theme_color_override(&"font_outline_color", LABEL_OUTLINE)
		label.add_theme_constant_override(&"outline_size", LABEL_OUTLINE_SIZE)
		var plaque := StyleBoxFlat.new()
		plaque.bg_color = LABEL_PLAQUE
		plaque.anti_aliasing = false
		plaque.content_margin_left = 3
		plaque.content_margin_right = 3
		plaque.content_margin_top = 0
		plaque.content_margin_bottom = -1
		label.add_theme_stylebox_override(&"normal", plaque)
		label.text = label_text(tr(district.display_name))
		add_child(label)
		_labels[district.id] = label
		_place_label.call_deferred(label, district.anchor)  # its theme overrides apply on the next frame
	move_child(_marks, -1)


func _place_label(label: Label, anchor: Vector2) -> void:
	label.size = label.get_minimum_size()
	label.position = (anchor - label.size / 2.0).floor()
	_marks.queue_redraw()  # the seals and the pin sit by the names


## "The Lowtown Docks" → "LOWTOWN\nDOCKS": a leading "The" dropped, capitals, broken once if long.
static func label_text(display_name: String) -> String:
	var words: String = display_name.trim_prefix("The ").to_upper()
	var space: int = words.find(" ")
	return words if words.length() <= 9 or space < 0 else words.substr(0, space) + "\n" + words.substr(space + 1)


func _polyline(polygon: PackedVector2Array, colour: Color, width: float = -1.0) -> void:
	if polygon.size() < 2:
		return
	var closed := PackedVector2Array()
	for point: Vector2 in polygon:
		closed.append(point + Vector2(0.5, 0.5))
	closed.append(polygon[0] + Vector2(0.5, 0.5))
	draw_polyline(closed, colour, width)
