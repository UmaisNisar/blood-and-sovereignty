class_name OperationCard
extends Panel
## One choice pinned to the operations board (M14 addendum 3, G6: "choices are visually identifiable cards"): a
## fixed-size slip of aged paper (PaperInk's paper and inks) with a pin at its top, written in ink: the title,
## and one short line under it (the template and place, the expected result, who goes). Only choices are cards;
## everything else on the board is information written straight on the board, with no frame.
##
## States, never told apart by colour alone:
## - **resting:** Bone 2 paper, a brass pin, a 1 px Wood 3 edge;
## - **selected** (the cursor): Bone 3 paper, a 2 px Candle 4 edge and a `>` in the margin;
## - **chosen** (planned): a crimson pin and the mark ("Planned") stamped in red ink at the top right;
## - **unavailable:** shaded Bone 1 paper, no pin, Unavailable ink, and the reason as its mark;
## - **read only** (`selectable` false: tonight's plan at night): no cursor ever shows; it reads as a note.
## Its width is fixed; its height fits its words (a long title wraps, never clipped), set when it is filled. Nothing
## in it moves or resizes after that; only colours, the edge width and the texts change.

const PIN_SIZE := Vector2i(5, 5)
const BRASS_PIN: Array[Color] = [Color("#8A4A1C"), Color("#F0A033"), Color("#FFD27A")]
const CRIMSON_PIN: Array[Color] = [Color("#5E0F1C"), Color("#B8293D"), Color("#E04A5A")]
const EDGE := Color("#6B4636")
const EDGE_SELECTED := Color("#F0A033")
const SHADOW := Color(0.0431373, 0.054902, 0.101961, 0.6)
const MARK_WIDTH := 64

var id: StringName = &""
## False for a card that only shows (tonight's plan at night): it never takes the cursor.
var selectable: bool = true

var _size: Vector2 = Vector2(220, 34)
var _style := StyleBoxFlat.new()
var _cursor: Label
var _title: Label
var _line: Label
var _mark: Label
var _pin: TextureRect
var _selected: bool = false
var _chosen: bool = false
var _unavailable: bool = false

static var _pins: Dictionary[bool, Texture2D] = {}


## A card of `card_size`, its texts laid out for it. Call before adding it to the tree.
func setup(card_size: Vector2) -> void:
	_size = card_size


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style.set_border_width_all(1)
	_style.anti_aliasing = false
	_style.shadow_color = SHADOW
	_style.shadow_size = 0
	_style.shadow_offset = Vector2(1, 1)
	add_theme_stylebox_override(&"panel", _style)


func _ready() -> void:
	custom_minimum_size = _size
	size = _size
	var left: float = 12.0
	var width: float = _size.x - left - 4.0
	_cursor = _make_label("Cursor", Rect2(3, 1, 9, 15), PixelUi.Role.PRIMARY, PixelUi.FONT_BODY)
	_title = _make_label("Title", Rect2(left, 1, width - MARK_WIDTH, 15), PixelUi.Role.PRIMARY, PixelUi.FONT_BODY)
	_mark = _make_label("Mark", Rect2(_size.x - 4 - MARK_WIDTH, 2, MARK_WIDTH, 13), PixelUi.Role.WARNING,
			PixelUi.FONT_SMALL)
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var line_height: float = minf(13.0, _size.y - 17.0)
	_line = _make_label("Line", Rect2(left, 16, width, line_height), PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	_line.visible = _size.y >= 30.0
	_pin = TextureRect.new()
	_pin.name = "Pin"
	_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pin.position = Vector2(floori((_size.x - PIN_SIZE.x) / 2.0), -2)
	_pin.size = Vector2(PIN_SIZE)
	add_child(_pin)
	_refresh()


## Fills the card and fits its height to the words. Call after it is in the tree. `line` may be empty.
func show_text(title: String, line: String) -> void:
	_title.text = title
	_line.text = line
	var y: float = _fit_label(_title, 1.0)
	_line.visible = not line.is_empty() and _size.y >= 30.0
	if _line.visible:
		y = _fit_label(_line, y)
	var height: float = maxf(_size.y, y + 2.0)
	custom_minimum_size = Vector2(_size.x, height)
	size = custom_minimum_size


## Wraps `label` at its width from `top` and returns where the next one starts.
func _fit_label(label: Label, top: float) -> float:
	label.clip_text = false
	label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override(&"line_spacing", -2)
	label.position.y = top
	label.size = Vector2(label.size.x, 0.0)
	var height: float = label.get_minimum_size().y
	label.size = Vector2(label.size.x, height)
	return top + height - 1.0


## The stamp at the top right ("Planned"), or "" for none. Ignored while unavailable (the reason shows there).
func set_mark(text: String) -> void:
	_chosen = not text.is_empty()
	if not _unavailable:
		_mark.text = text
	_refresh()


func set_selected(selected: bool) -> void:
	_selected = selected and selectable
	_refresh()


## Unavailable with `reason` as its mark, or available again with "".
func set_unavailable(reason: String) -> void:
	_unavailable = not reason.is_empty()
	_mark.text = reason if _unavailable else (_mark.text if _chosen else "")
	_refresh()


func is_selected() -> bool:
	return _selected


func is_chosen() -> bool:
	return _chosen


func is_unavailable() -> bool:
	return _unavailable


func get_mark() -> String:
	return _mark.text


func get_title() -> String:
	return _title.text


func get_line() -> String:
	return _line.text


## The edge width now (1 at rest, 2 selected).
func get_edge_width() -> int:
	return _style.border_width_left


func _refresh() -> void:
	if _cursor == null:
		return
	_style.bg_color = PaperInk.PAPER_SHADE if _unavailable else (PaperInk.PAPER_LIGHT if _selected else PaperInk.PAPER)
	_style.set_border_width_all(2 if _selected else 1)
	_style.border_color = EDGE_SELECTED if _selected else EDGE
	_style.shadow_size = 0 if _unavailable else 1
	_cursor.text = MenuStyle.CURSOR if _selected else ""
	var title_role: PixelUi.Role = PixelUi.Role.UNAVAILABLE if _unavailable else PixelUi.Role.PRIMARY
	_title.add_theme_color_override(&"font_color", PaperInk.ROLE_COLORS[title_role])
	_line.add_theme_color_override(&"font_color", PaperInk.ROLE_COLORS[
			PixelUi.Role.UNAVAILABLE if _unavailable else PixelUi.Role.SECONDARY])
	_mark.add_theme_color_override(&"font_color", PaperInk.ROLE_COLORS[
			PixelUi.Role.UNAVAILABLE if _unavailable else PixelUi.Role.WARNING])
	_pin.visible = not _unavailable
	_pin.texture = pin_texture(_chosen)


## The pin: brass at rest, crimson once chosen. 5x5, drawn by code in palette colours (the M3 pixel-map method).
static func pin_texture(chosen: bool) -> Texture2D:
	if _pins.has(chosen):
		return _pins[chosen]
	var ramp: Array[Color] = CRIMSON_PIN if chosen else BRASS_PIN
	var map: PackedStringArray = [".000.", "01120", "01110", "00100", "..0.."]
	var image := Image.create_empty(PIN_SIZE.x, PIN_SIZE.y, false, Image.FORMAT_RGBA8)
	for y: int in map.size():
		for x: int in map[y].length():
			if map[y][x] != ".":
				image.set_pixel(x, y, ramp[int(map[y][x])])
	_pins[chosen] = ImageTexture.create_from_image(image)
	return _pins[chosen]


func _make_label(node_name: String, rect: Rect2, role: PixelUi.Role, font_size: int) -> Label:
	var made := MenuStyle.label(self, node_name, rect, PaperInk.ROLE_COLORS[role])
	made.add_theme_font_size_override(&"font_size", font_size)
	made.clip_text = true
	made.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return made
