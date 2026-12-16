class_name HqNote
extends Panel
## One note on the operations board (M9 plan D16; GDD §1A.5 "an in-world map table covered in notes"): a
## fixed 280×83 greybox card. Top row: a `>` cursor when selected, the title, and a mark on the right
## ("Planned"); then one line under it (the template and place, or the expected result); then the briefing
## on up to three lines, cut with an ellipsis. Selection is the cursor, brighter text and a brighter border,
## never colour alone. Nothing in it moves or resizes.

const SIZE := Vector2(280, 83)
const BODY_LINES := 3
const MARK_WIDTH := 64

var id: StringName = &""

var _style := StyleBoxFlat.new()
var _cursor: Label
var _title: Label
var _mark: Label
var _line: Label
var _body: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	_style.bg_color = PixelUi.NIGHT_2
	_style.set_border_width_all(1)
	_style.anti_aliasing = false
	add_theme_stylebox_override(&"panel", _style)


func _ready() -> void:
	var text_left: float = 4 + MenuStyle.CURSOR_WIDTH
	var text_width: float = SIZE.x - text_left - 4
	_cursor = MenuStyle.label(self, "Cursor", Rect2(4, 2, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT),
			PixelUi.BONE_2)
	_title = MenuStyle.label(self, "Title", Rect2(text_left, 2, text_width - MARK_WIDTH, MenuStyle.LABEL_HEIGHT),
			PixelUi.BONE_1)
	_mark = MenuStyle.label(self, "Mark", Rect2(SIZE.x - 4 - MARK_WIDTH, 2, MARK_WIDTH, MenuStyle.LABEL_HEIGHT),
			PixelUi.BONE_2, HORIZONTAL_ALIGNMENT_RIGHT)
	_line = MenuStyle.label(self, "Line", Rect2(text_left, 17, text_width, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1)
	_body = HqScreen.wrapped_label(self, "Body", Rect2(text_left, 33, text_width, BODY_LINES * MenuStyle.ROW_PITCH + 2),
			PixelUi.BONE_1, BODY_LINES)
	set_selected(false)


## Fills the note. Call after it is in the tree.
func show_text(title: String, line: String, body: String) -> void:
	_title.text = title
	_line.text = line
	_body.text = body


func set_mark(text: String) -> void:
	_mark.text = text


func set_selected(selected: bool) -> void:
	MenuStyle.mark(_cursor, _title, selected)
	_style.border_color = PixelUi.BONE_2 if selected else PixelUi.BONE_1


func is_selected() -> bool:
	return not _cursor.text.is_empty()


func get_mark() -> String:
	return _mark.text
