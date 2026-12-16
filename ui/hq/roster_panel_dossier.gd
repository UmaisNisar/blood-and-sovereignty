class_name RosterDossier
extends Panel
## The roster's dossier on one person (M14 §4G, F3): a fixed 376×256 page beside the list. Top: the portrait in a
## 66×66 frame (RosterPortraits), the name, the kind and role, and who they are in a sentence or two. Under it three
## short sections, each a small heading and a few wrapped lines: **Now** (what they are doing), **Standing** (where
## they stand with Adrian, in words: the loyalty band and what they care about) and **Lately** (how they have changed,
## and what their work as an informant has brought). At the foot, the actions they offer, side by side: the selected
## one has the `>` cursor and Primary text; one that can't be taken now is in the Unavailable colour (its reason is
## the panel's message).
## **The district chooser** ("Listen in a district") takes the sections' place, never the frame's: a heading, one row
## per district (its name, and "Listening" or "Closed" in words on the right), then the chosen row's detail.
## Every label has a fixed rect and a line limit, cut with an ellipsis: nothing moves or resizes. Never a number.

const SIZE := Vector2(376, 256)
const PORTRAIT_FRAME := Rect2(7, 7, 66, 66)
const TEXT_LEFT := 82.0
const SECTION_LEFT := 8.0
const SECTION_WIDTH := 360.0
const ROW := MenuStyle.ROW_PITCH
const SECTIONS: Array[String] = ["Now", "Standing", "Lately"]
## Section top (its heading) and how many wrapped lines its text may take.
const SECTION_TOPS: Array[float] = [90.0, 120.0, 166.0]
const SECTION_LINES: Array[int] = [1, 2, 3]
const IDENTITY_LINES := 3
const ACTIONS_TOP := 234.0
const ACTION_GAP := 14.0
const CHOOSER_TOP := 88.0
const CHOOSER_ROWS := 6
## The chooser's rows are one line each, so they sit closer than wrapped text (QA S3: room for the risk below).
const CHOOSER_PITCH := 13.0
## The chooser hides the action row, so its detail (the post's purpose and risk) has four lines.
const DETAIL_LINES := 4

var _style := StyleBoxFlat.new()
var _portrait: TextureRect
var _name: Label
var _who: Label
var _identity: Label
var _headings: Array[Label] = []
var _texts: Array[Label] = []
var _actions: Array[Label] = []
var _chooser: Control
var _chooser_title: Label
var _rows: Array[Array] = []
var _detail: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	_style.bg_color = PixelUi.SHADE
	_style.set_border_width_all(1)
	_style.border_color = PixelUi.role_color(PixelUi.Role.UNAVAILABLE)
	_style.anti_aliasing = false
	add_theme_stylebox_override(&"panel", _style)


func _ready() -> void:
	var frame := Panel.new()
	frame.name = "PortraitFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = PixelUi.NIGHT_2
	frame_style.set_border_width_all(1)
	frame_style.border_color = PixelUi.BONE_1
	frame_style.anti_aliasing = false
	frame.add_theme_stylebox_override(&"panel", frame_style)
	frame.position = PORTRAIT_FRAME.position
	frame.size = PORTRAIT_FRAME.size
	add_child(frame)
	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.position = PORTRAIT_FRAME.position + Vector2.ONE
	_portrait.size = Vector2(64, 64)
	add_child(_portrait)
	var width: float = SIZE.x - TEXT_LEFT - 8
	_name = MenuStyle.label(self, "Name", Rect2(TEXT_LEFT, 6, width, 20), PixelUi.BONE_2)
	PixelUi.style_role(_name, PixelUi.Role.PRIMARY, PixelUi.FONT_TITLE)
	_who = MenuStyle.label(self, "Who", Rect2(TEXT_LEFT, 26, width, 13), PixelUi.BONE_1)
	PixelUi.style_role(_who, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	_identity = HqScreen.wrapped_label(self, "Identity", Rect2(TEXT_LEFT, 40, width, IDENTITY_LINES * ROW + 2),
			PixelUi.BONE_2, IDENTITY_LINES)
	PixelUi.style_role(_identity, PixelUi.Role.BODY)
	for i: int in SECTIONS.size():
		var heading := MenuStyle.label(self, SECTIONS[i] + "Heading", Rect2(SECTION_LEFT, SECTION_TOPS[i], SECTION_WIDTH,
				12), PixelUi.BONE_1)
		PixelUi.style_role(heading, PixelUi.Role.STORY, PixelUi.FONT_SMALL)
		heading.text = tr(SECTIONS[i]).to_upper()
		_headings.append(heading)
		var text := HqScreen.wrapped_label(self, SECTIONS[i], Rect2(SECTION_LEFT, SECTION_TOPS[i] + 12, SECTION_WIDTH,
				SECTION_LINES[i] * ROW + 2), PixelUi.BONE_2, SECTION_LINES[i])
		PixelUi.style_role(text, PixelUi.Role.BODY)
		_texts.append(text)
	_build_chooser()


## Fills the page. `actions`: [word, can be taken, selected] per action, left to right.
func show_person(portrait: Texture2D, display_name: String, who: String, identity: String, now: String,
		standing: String, lately: String, actions: Array[Array]) -> void:
	_portrait.texture = portrait
	_name.text = display_name
	_who.text = who
	_identity.text = identity
	for i: int in _texts.size():
		_texts[i].text = [now, standing, lately][i]
	show_actions(actions)


## Clears the page (no one is on the roster).
func clear() -> void:
	show_person(null, "", "", "", "", "", "", [])
	for heading: Label in _headings:
		heading.visible = false


## The action row: each word with the cursor on the selected one; Unavailable when it can't be taken now.
func show_actions(actions: Array[Array]) -> void:
	for label: Label in _actions:
		remove_child(label)
		label.queue_free()
	_actions.clear()
	for heading: Label in _headings:
		heading.visible = true
	var font: Font = PixelUi.pixel_font()
	var x: float = SECTION_LEFT
	for i: int in actions.size():
		var text: String = ("%s %s" % [MenuStyle.CURSOR, actions[i][0]]) if actions[i][2] else "  " + String(actions[i][0])
		var width: float = ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelUi.FONT_SIZE).x) + 2
		width = minf(width, SIZE.x - 8 - x)
		var role: PixelUi.Role = (PixelUi.Role.PRIMARY if actions[i][2] else PixelUi.Role.SECONDARY) if actions[i][1] \
				else PixelUi.Role.UNAVAILABLE
		var label := MenuStyle.label(self, "Action%d" % i, Rect2(x, ACTIONS_TOP, width, MenuStyle.LABEL_HEIGHT),
				PixelUi.role_color(role))
		label.text = text
		_actions.append(label)
		x += width + ACTION_GAP


## Shows the district chooser over the sections: `rows` [name, status word, can be chosen] and the selected row's
## `detail` (why it is closed, or what the post is for).
## `purpose`: what the highlighted post is for; it takes the identity's place beside the portrait while choosing
## (QA S3), so the risk or the reason has the four lines under the rows to itself.
func show_choices(title: String, rows: Array[Array], selected: int, detail: String, purpose: String = "") -> void:
	_identity.text = purpose
	_chooser.visible = true
	for label: Label in _texts + _headings + _actions:
		label.visible = false
	_chooser_title.text = title
	for i: int in _rows.size():
		var row: Array = _rows[i]
		var shown: bool = i < rows.size()
		for label: Label in row:
			label.visible = shown
		if not shown:
			continue
		var enabled: bool = rows[i][2]
		(row[0] as Label).text = MenuStyle.CURSOR if i == selected else ""
		(row[1] as Label).text = rows[i][0]
		(row[2] as Label).text = rows[i][1]
		PixelUi.style_role(row[1], (PixelUi.Role.PRIMARY if i == selected else PixelUi.Role.BODY) if enabled
				else PixelUi.Role.UNAVAILABLE)
		PixelUi.style_role(row[2], PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
		(row[0] as Label).add_theme_color_override(&"font_color", PixelUi.role_color(PixelUi.Role.INTERACTIVE))
	_detail.text = detail


func hide_choices() -> void:
	_chooser.visible = false
	for label: Label in _texts + _headings + _actions:
		label.visible = true


func is_choosing() -> bool:
	return _chooser.visible


## The section texts as shown: [now, standing, lately] (tests).
func get_sections() -> PackedStringArray:
	var found := PackedStringArray()
	for text: Label in _texts:
		found.append(text.text)
	return found


func get_portrait() -> Texture2D:
	return _portrait.texture


## The chooser's detail line (tests).
func get_detail() -> String:
	return _detail.text


## The identity slot's text (who they are, or the post's purpose while choosing) (tests).
func get_identity() -> String:
	return _identity.text


## Whether the detail and the identity slot show all their lines (tests: nothing is cut off).
func fits() -> bool:
	return _detail.get_line_count() <= DETAIL_LINES and _identity.get_line_count() <= IDENTITY_LINES


func get_actions() -> PackedStringArray:
	var found := PackedStringArray()
	for label: Label in _actions:
		found.append(label.text.trim_prefix(MenuStyle.CURSOR).strip_edges())
	return found


func _build_chooser() -> void:
	_chooser = Control.new()
	_chooser.name = "Chooser"
	_chooser.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chooser.position = Vector2(SECTION_LEFT, CHOOSER_TOP)
	_chooser.size = Vector2(SECTION_WIDTH, SIZE.y - CHOOSER_TOP - 4)
	add_child(_chooser)
	_chooser_title = MenuStyle.label(_chooser, "Title", Rect2(0, 0, SECTION_WIDTH, 14), PixelUi.BONE_1)
	PixelUi.style_role(_chooser_title, PixelUi.Role.STORY, PixelUi.FONT_SMALL)
	for i: int in CHOOSER_ROWS:
		var top: float = 14 + i * CHOOSER_PITCH
		var cursor := MenuStyle.label(_chooser, "Cursor%d" % i, Rect2(0, top, MenuStyle.CURSOR_WIDTH, ROW + 2),
				PixelUi.BONE_2)
		var name_label := MenuStyle.label(_chooser, "Row%d" % i, Rect2(MenuStyle.CURSOR_WIDTH, top, 220, ROW + 2),
				PixelUi.BONE_2)
		var status := MenuStyle.label(_chooser, "Status%d" % i, Rect2(232, top + 2, SECTION_WIDTH - 232, 13),
				PixelUi.BONE_1, HORIZONTAL_ALIGNMENT_RIGHT)
		_rows.append([cursor, name_label, status])
	var detail_top: float = 14 + CHOOSER_ROWS * CHOOSER_PITCH + 4
	_detail = HqScreen.wrapped_label(_chooser, "Detail", Rect2(0, detail_top, SECTION_WIDTH,
			DETAIL_LINES * ROW + 2), PixelUi.BONE_1, DETAIL_LINES)
	PixelUi.style_role(_detail, PixelUi.Role.SECONDARY)
	_chooser.visible = false
