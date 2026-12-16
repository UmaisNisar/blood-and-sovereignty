class_name DocumentPage
extends Control
## One document presentation (M14 addendum 3, G5): a loose sheet of paper with the document's title, where it was found
## and its text, a page at a time. The **same control** shows a document Adrian reads in the world (DocumentReader)
## and one he reopens from the journal's Notes, so reading looks the same wherever it happens.
##
## - **The sheet:** better paper than the notebook's (PaperArt, light), pinned at the top, with a 2 px shadow at
##   its lower right. Its look is fixed by its size; it never resizes.
## - **The words:** the title in the title size (PRIMARY ink) with a hand-ruled underline, "Found: ..." small
##   (SECONDARY), then the body (BODY ink). Each document's text is split into pages that fit the sheet (measured
##   with the pixel font), paragraph by paragraph and, for a paragraph longer than a page, word by word. So nothing
##   is ever clipped (F10) and nothing scrolls: a long letter has pages.
## - **Pages:** one ink pip per page at the foot of the sheet, the current one filled (no numbers). Turning a page
##   fades the body in briefly (PAGE_FADE, under 0.15 s), never moving it; it is instant when `animate` is off.
## `{action}` tokens in the text show the key or button of the device in use (InputGlyphs.fill_action_tokens).

signal page_changed(page: int)

const MARGIN := 14
const TOP := 12
const FOOT := 20
const SHADOW := 2
const LINE_SPACING := -2
const TITLE_GAP := 4
const PIP := Vector2(3, 3)
const PIP_GAP := 4
const PAGE_FADE := 0.12
const FOUND := "Found:"

## Whether a page turn fades the body in (off in tests and for a still presentation).
@export var animate: bool = true

var _title: Label
var _found: Label
var _body: Label
var _pages: PackedStringArray = []
var _page: int = 0
var _item_title: String = ""
var _found_at: String = ""
var _raw_body: String = ""
var _device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD
var _seed: int = 1
var _underline_y: float = 0.0
var _fade: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_title = _make_label("Title", PixelUi.Role.PRIMARY, PixelUi.FONT_TITLE)
	_found = _make_label("Found", PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	_body = _make_label("Body", PixelUi.Role.BODY, PixelUi.FONT_BODY)
	resized.connect(_relayout)


## Shows `item`'s page one: its title, where it was found and its `body` (else its description).
func show_item(item: ItemData, device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD) -> void:
	if item == null:
		show_text("", "", "", device)
		return
	var body: String = item.body if not item.body.strip_edges().is_empty() else item.description
	_seed = absi(hash(item.id)) % 997 + 1
	show_text(_t(item.display_name), _t(item.found_at), _t(body), device)


## Shows a document from its words (already translated), on its first page.
func show_text(title: String, found_at: String, body: String,
		device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD) -> void:
	_item_title = title
	_found_at = found_at
	_raw_body = body
	_device = device
	_page = 0
	_relayout()


## The device's key names changed: the same page, with the new tokens.
func set_device(device: InputGlyphs.Device) -> void:
	if device == _device:
		return
	_device = device
	var keep: int = _page
	_relayout()
	_page = clampi(keep, 0, _pages.size() - 1)
	_show_page()


func page_count() -> int:
	return _pages.size()


func get_page() -> int:
	return _page


func is_last_page() -> bool:
	return _page >= _pages.size() - 1


## Turns to the next page; false on the last one (nothing changes).
func next_page() -> bool:
	return set_page(_page + 1)


## Turns back a page; false on the first one.
func previous_page() -> bool:
	return set_page(_page - 1)


## Shows page `page`; false when it doesn't exist or is already showing.
func set_page(page: int) -> bool:
	if page < 0 or page >= _pages.size() or page == _page:
		return false
	_page = page
	_show_page()
	if animate and is_inside_tree():
		if _fade != null:
			_fade.kill()
		_body.modulate.a = 0.35
		_fade = create_tween()
		_fade.tween_property(_body, ^"modulate:a", 1.0, PAGE_FADE)
	page_changed.emit(_page)
	return true


## The text of page `page` (tests).
func get_page_text(page: int) -> String:
	return _pages[page] if page >= 0 and page < _pages.size() else ""


## The title, the found line and the page on show (tests).
func get_texts() -> PackedStringArray:
	var found := PackedStringArray()
	for label: Label in [_title, _found, _body]:
		if label.visible and not label.text.is_empty():
			found.append(label.text)
	return found


func get_body_label() -> Label:
	return _body


func _relayout() -> void:
	if _body == null:
		return
	var width: float = size.x - SHADOW - 2 * MARGIN
	var font: Font = PixelUi.pixel_font()
	for label: Label in [_title, _found, _body]:  # empty while sized (see _place), then the words
		label.text = ""
	_place(_title, Vector2(MARGIN, TOP), width, _height(font, _item_title, width, PixelUi.FONT_TITLE))
	_title.text = _item_title
	var y: float = _title.position.y + _title.size.y
	_underline_y = y + 1
	y += TITLE_GAP
	_found.visible = not _found_at.strip_edges().is_empty()
	var found_text: String = "%s %s" % [_t(FOUND), _found_at] if _found.visible else ""
	if _found.visible:
		_place(_found, Vector2(MARGIN, y), width, _height(font, found_text, width, PixelUi.FONT_SMALL))
		y += _found.size.y
	_found.text = found_text
	y += 6
	var body_height: float = maxf(size.y - SHADOW - FOOT - y, 0.0)
	_place(_body, Vector2(MARGIN, y), width, body_height)
	_pages = paginate(InputGlyphs.fill_action_tokens(_raw_body, _device), font, PixelUi.FONT_BODY, width,
			_lines_fitting(font, body_height))
	_page = clampi(_page, 0, _pages.size() - 1)
	_show_page()


## Sets a wrapping label's rect while it is empty: an autowrap label's minimum height follows its text at its current
## width, and a size set while it held text at a narrower width (a new label is 0 wide) would be held at that taller
## minimum.
static func _place(label: Label, at: Vector2, width: float, height: float) -> void:
	label.position = at
	label.size = Vector2(width, 0.0)
	label.size = Vector2(width, height)


func _show_page() -> void:
	_body.text = _pages[_page] if not _pages.is_empty() else ""
	_body.modulate.a = 1.0
	queue_redraw()


func _draw() -> void:
	var sheet := Rect2(Vector2.ZERO, size - Vector2(SHADOW, SHADOW))
	if sheet.size.x <= 0.0 or sheet.size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2(SHADOW, SHADOW), sheet.size), Color(PaperArt.NIGHT_1, 0.55))
	draw_texture(PaperArt.paper(Vector2i(sheet.size), _seed, PaperArt.Binding.NONE, true), Vector2.ZERO)
	var pin := Vector2(floorf(sheet.size.x / 2.0) - 1, 3)  # a pin at the top: a dark head with a lit pixel
	draw_rect(Rect2(pin, Vector2(3, 3)), PaperArt.NIGHT_1)
	draw_rect(Rect2(pin, Vector2.ONE), PaperInk.PAPER_SHADE)
	if not _item_title.is_empty():
		var line_width: int = mini(int(_title.size.x), ceili(PixelUi.pixel_font().get_string_size(
				_longest_line(_item_title), HORIZONTAL_ALIGNMENT_LEFT, -1, PixelUi.FONT_TITLE).x) + 4)
		PaperArt.underline(self, Vector2(MARGIN - 1, _underline_y), line_width, PaperInk.RED_INK)
	if _pages.size() > 1:
		var total: float = _pages.size() * PIP.x + (_pages.size() - 1) * PIP_GAP
		var x: float = floorf((sheet.size.x - total) / 2.0)
		var y: float = sheet.size.y - floorf(FOOT / 2.0) - 1
		for i: int in _pages.size():
			var at := Vector2(x + i * (PIP.x + PIP_GAP), y)
			if i == _page:
				draw_rect(Rect2(at, PIP), PaperInk.INK)
			else:
				draw_rect(Rect2(at, PIP), PaperInk.FADED_INK, false, 1.0)


## Splits `text` into pages of at most `max_lines` wrapped lines at `width`, as a book does: whole paragraphs while
## they fit; a paragraph that doesn't fills the rest of the page word by word and runs on overleaf. Always at least
## one page.
static func paginate(text: String, font: Font, font_size: int, width: float, max_lines: int) -> PackedStringArray:
	var pages := PackedStringArray()
	var current: String = ""
	var room: int = maxi(max_lines, 1)
	for paragraph: String in text.strip_edges().split("\n"):
		var candidate: String = paragraph if current.is_empty() else current + "\n" + paragraph
		if _lines(font, candidate, width, font_size) <= room:
			current = candidate
			continue
		var lead: String = current + "\n" if not current.is_empty() else ""
		var run: String = ""  # this paragraph's words on the current page
		for word: String in paragraph.split(" "):
			var longer: String = word if run.is_empty() else run + " " + word
			if _lines(font, lead + longer, width, font_size) <= room or (lead.is_empty() and run.is_empty()):
				run = longer
				continue
			pages.append((lead + run).strip_edges())
			lead = ""
			run = word
		current = lead + run
	if not current.is_empty() or pages.is_empty():
		pages.append(current)
	return pages


static func _lines(font: Font, text: String, width: float, font_size: int) -> int:
	if text.is_empty():
		return 1
	var height: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y
	return maxi(roundi(height / font.get_height(font_size)), 1)


func _lines_fitting(font: Font, height: float) -> int:
	var line: float = font.get_height(PixelUi.FONT_BODY)
	return maxi(floori((height - line) / (line + LINE_SPACING)) + 1, 1)


func _height(font: Font, text: String, width: float, font_size: int) -> float:
	var line: float = font.get_height(font_size)
	var count: int = _lines(font, text, width, font_size)
	return ceilf(count * line + (count - 1) * LINE_SPACING)


static func _longest_line(text: String) -> String:
	var longest: String = ""
	for line: String in text.split("\n"):
		if line.length() > longest.length():
			longest = line
	return longest


func _make_label(node_name: String, role: PixelUi.Role, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	PaperInk.style_role(label, role, font_size)
	label.add_theme_constant_override(&"line_spacing", LINE_SPACING)
	add_child(label)
	return label


static func _t(text: String) -> String:
	return String(TranslationServer.translate(text)) if not text.is_empty() else ""
