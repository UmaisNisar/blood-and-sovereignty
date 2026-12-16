class_name MenuStyle
extends RefCounted
## Shared look of the M6 menus (Art Bible §9, as the M5 dialogue box): rows of one pixel-font line, and the
## selection shown by a `>` cursor plus brighter text, never by colour alone. Since M14 addendum 2 (F3) by role
## (PixelUi.Role): the selected row Primary, the others Secondary, the cursor Interactive.

## Row pitch, and a label's height (the 17 px font line). As the dialogue box: rows 15 px apart.
const ROW_PITCH := 15
const LABEL_HEIGHT := 17
const CURSOR := ">"
const CURSOR_WIDTH := 10
## The tint of a panel under a confirmation: the panel stays in place and visible, only darker.
const DIMMED := Color(0.5, 0.5, 0.5)


## A one-line label in `parent` at `rect`: pixel font, palette colour, clipped with an ellipsis, never
## taking the mouse. Sized after it enters the tree: before that its minimum height comes from the default
## font, and a size clamped to it would stick (as the dialogue box's rows).
static func label(parent: Control, node_name: String, rect: Rect2, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var made := Label.new()
	made.name = node_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.clip_text = true
	made.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	made.horizontal_alignment = align
	PixelUi.style_label(made, color)
	parent.add_child(made)
	made.position = rect.position
	made.size = rect.size
	return made


## Dims `host` (a panel under a confirmation) or brings it back. Only its colour changes: never its place,
## size or visibility.
static func dim(host: CanvasItem, dimmed: bool) -> void:
	host.modulate = DIMMED if dimmed else Color.WHITE


## Marks a row selected or not: the Interactive cursor glyph and Primary text, or no glyph and Secondary.
static func mark(cursor: Label, text: Label, selected: bool) -> void:
	cursor.text = CURSOR if selected else ""
	cursor.add_theme_color_override(&"font_color", PixelUi.role_color(PixelUi.Role.INTERACTIVE))
	text.add_theme_color_override(&"font_color",
			PixelUi.role_color(PixelUi.Role.PRIMARY if selected else PixelUi.Role.SECONDARY))
