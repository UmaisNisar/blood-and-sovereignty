class_name MapLegend
extends Control
## The Gravenholm map's legend and information filters (M14 addendum 2, F6; the marks, §4E; filters, §4G F3): one
## short row under the map, one entry per MapFilters category, each its marks exactly as MapMarks draws them on a scrap
## of parchment, then its word (the SECONDARY role, small type):
## You (the pin), Missions (the ring), Leads (the tag), Places (inked and dotted diamonds), Territory (filled and hollow
## seals), Your people (the eye and the safehouse).
## Every entry but "You" is also a switch: a hidden category's scrap is faded and struck through and its word greyed,
## so the state never rests on colour alone. The host moves a focus along the row (`focus`, drawn as corner brackets)
## and toggles the focused entry; a click toggles the entry under the mouse (`pressed`). GravenholmMap owns the focus
## and says what the focused entry means in its info column. `paper`: the words in ink, when the map lies in the
## notebook.

## A click on an entry.
signal pressed(category: StringName)

const SWATCH := Vector2(11, 13)
## Two marks side by side (Places, Territory, Your people).
const PAIR_SWATCH := Vector2(19, 13)
const PAIRS: Array[StringName] = [MapFilters.PLACES, MapFilters.TERRITORY, MapFilters.PEOPLE]
const TOP := 1.0
const WORD_GAP := 2.0
const GAP := 6.0
## The legend's seal: any house's shape (it only shows filled against hollow).
const SEAL_FAMILY := Politics.SABLE
const HIDDEN_ALPHA := 0.35

## Ink words (the notebook) instead of the chart table's light ones.
var paper: bool = false:
	set(value):
		paper = value
		refresh()
## The category with the host's focus, or empty.
var focus: StringName = &"":
	set(value):
		focus = value
		queue_redraw()

## As laid out: category → [its swatch, its whole entry (swatch and word)].
var _boxes: Dictionary[StringName, Array] = {}
var _width: float = 0.0
var _labels: Dictionary[StringName, Label] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	for category: StringName in _boxes:
		if (_boxes[category][1] as Rect2).grow(1).has_point(click.position):
			pressed.emit(category)
			accept_event()
			return


## How wide the row is laid out (tests: it fits under the map).
func get_used_width() -> float:
	return _width


## The categories shown, left to right (tests).
func get_kinds() -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(_boxes.keys())
	return found


## Where an entry (its swatch and word) is, in the legend's own pixels (tests, mouse).
func entry_rect(category: StringName) -> Rect2:
	return _boxes[category][1] if _boxes.has(category) else Rect2()


## Restyles the words for the filters' state and redraws.
func refresh() -> void:
	for category: StringName in _labels:
		_style(_labels[category], category)
	queue_redraw()


func _build() -> void:
	var font: Font = PixelUi.pixel_font()
	var x: float = 0.0
	for category: StringName in MapFilters.CATEGORIES:
		var swatch: Vector2 = PAIR_SWATCH if category in PAIRS else SWATCH
		var text: String = tr(MapFilters.WORDS[category])
		var width: float = ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelUi.FONT_SMALL).x)
		var label := Label.new()
		label.name = MapFilters.WORDS[category].replace(" ", "")
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.text = text
		label.position = Vector2(x + swatch.x + WORD_GAP, 0)
		add_child(label)
		label.reset_size.call_deferred()  # its theme overrides apply on the next frame
		_labels[category] = label
		_style(label, category)
		var end: float = x + swatch.x + WORD_GAP + width
		_boxes[category] = [Rect2(Vector2(x, TOP), swatch), Rect2(Vector2(x, TOP), Vector2(end - x, swatch.y))]
		_width = end
		x = end + GAP


## Each entry's marks as the map draws them, on a scrap of parchment; a hidden one faded and struck through; the
## focused one in corner brackets.
func _draw() -> void:
	for category: StringName in _boxes:
		var box: Rect2 = _boxes[category][0]
		var shown: bool = MapFilters.is_shown(category)
		var alpha: float = 1.0 if shown else HIDDEN_ALPHA
		draw_rect(box, Color(MapCanvas.PARCHMENT, alpha))
		_marks(category, box.position, alpha)
		if not shown:
			for i: int in int(box.size.x):
				var y: float = floorf(box.position.y + box.size.y - 1 - i * (box.size.y - 1) / (box.size.x - 1))
				draw_rect(Rect2(box.position.x + i, y, 1, 1), MapCanvas.INK)
		if category == focus:
			_brackets((_boxes[category][1] as Rect2).grow(1))


func _marks(category: StringName, at: Vector2, alpha: float) -> void:
	var marker: Dictionary = {"k": MapCanvas.INK, "c": MapCanvas.CANDLE_3, "w": MapCanvas.BONE_3}
	match category:
		MapFilters.HERE:
			_pattern(MapMarks.HERE_PIN, at + Vector2(1, 1), {"k": MapCanvas.INK, "b": MapCanvas.NIGHT_5,
					"w": MapCanvas.BONE_3}, alpha)
		MapFilters.MISSIONS:
			for offset: Vector2 in [Vector2(4, 3), Vector2(6, 3), Vector2(8, 5), Vector2(8, 7), Vector2(7, 9),
					Vector2(5, 10), Vector2(3, 9), Vector2(1, 7), Vector2(1, 5), Vector2(2, 4), Vector2(7, 4)]:
				draw_rect(Rect2(at + offset, Vector2.ONE), Color(MapCanvas.CRIMSON_4, alpha))
			_pattern(MapMarks.PENNANT, at + Vector2(7, 0), {"k": MapCanvas.INK, "c": MapCanvas.CRIMSON_4}, alpha)
		MapFilters.LEADS:
			_pattern(MapMarks.LEAD_TAG.slice(0, 11), at + Vector2(1, 1), {"w": MapCanvas.BONE_3, "n": PixelUi.NIGHT_2,
					"g": PixelUi.role_color(PixelUi.Role.STORY)}, alpha)
		MapFilters.PLACES:
			_pattern(MapMarks.MARKERS[MapKnowledge.CONFIRMED], at + Vector2(1, 3), marker, alpha)
			_pattern(MapMarks.MARKERS[MapKnowledge.RUMOURED], at + Vector2(10, 3), marker, alpha)
		MapFilters.TERRITORY:
			var colours: Array = MapCanvas.FAMILY_COLOURS[SEAL_FAMILY]
			_pattern(MapMarks.SEALS[SEAL_FAMILY], at + Vector2(1, 2), {"o": MapCanvas.INK, "d": colours[0],
					"l": colours[1]}, alpha)
			_pattern(MapMarks.SEALS[SEAL_FAMILY], at + Vector2(10, 2), {"o": MapCanvas.INK, "d": MapCanvas.BONE_3,
					"l": colours[0]}, alpha)
		MapFilters.PEOPLE:
			_pattern(MapMarks.EYE, at + Vector2(1, 4), {"k": MapCanvas.INK, "w": MapCanvas.BONE_3}, alpha)
			_pattern(MapMarks.SAFEHOUSE_MARK, at + Vector2(10, 2), marker, alpha)


func _pattern(rows: PackedStringArray, origin: Vector2, keys: Dictionary, alpha: float = 1.0) -> void:
	for y: int in rows.size():
		for x: int in rows[y].length():
			var key: String = rows[y][x]
			if keys.has(key):
				draw_rect(Rect2(origin + Vector2(x, y), Vector2.ONE), Color(keys[key] as Color, alpha))


## Corner brackets round `box`: ink on paper, Bone 3 on the chart table's dark.
func _brackets(box: Rect2) -> void:
	var colour: Color = MapCanvas.INK if paper else MapCanvas.BONE_3
	var a: Vector2 = box.position.floor()
	var b: Vector2 = box.end.floor() - Vector2.ONE
	for corner: Vector2 in [a, Vector2(b.x, a.y), Vector2(a.x, b.y), b]:
		var sx: float = 1.0 if corner.x == a.x else -1.0
		var sy: float = 1.0 if corner.y == a.y else -1.0
		for pixel: Vector2 in [corner, corner + Vector2(sx, 0), corner + Vector2(sx * 2, 0), corner + Vector2(0, sy),
				corner + Vector2(0, sy * 2)]:
			draw_rect(Rect2(pixel, Vector2.ONE), colour)


func _style(label: Label, category: StringName) -> void:
	var role: PixelUi.Role = PixelUi.Role.SECONDARY if MapFilters.is_shown(category) else PixelUi.Role.UNAVAILABLE
	if paper:
		PaperInk.style_role(label, role, PixelUi.FONT_SMALL)
	else:
		PixelUi.style_role(label, role, PixelUi.FONT_SMALL)
