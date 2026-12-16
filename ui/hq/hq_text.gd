class_name HqText
extends RefCounted
## Text for the HQ screens drawn on a dark surface (M14 addendum 3, G6 and G12): light PixelUi role colours, never
## the paper inks, with the 1 px shadow when `shaded` (writing straight on the operations board's cork). Hierarchy
## comes from role, size and spacing (the PixelUi contract).

const LINE_SPACING := -2
## A heading's accent: a short crimson bar before it (restrained: 2 px wide).
const ACCENT := Color("#8C1A2B")
const ACCENT_SIZE := Vector2(2, 9)


## A label styled by `role` at `font_size`, wrapping to its container's width when `wrap`.
static func label(text: String, role: PixelUi.Role, font_size: int = PixelUi.FONT_BODY, wrap: bool = true,
		shaded: bool = false) -> Label:
	var made := Label.new()
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	PixelUi.style_role(made, role, font_size)
	made.add_theme_constant_override(&"line_spacing", LINE_SPACING)
	if wrap:
		made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if shaded:
		PixelUi.shade(made)
	return made


## A section heading: the crimson accent, then the words, small, in `role`.
static func heading(text: String, role: PixelUi.Role = PixelUi.Role.STORY, shaded: bool = false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 4)
	var bar := ColorRect.new()
	bar.color = ACCENT
	bar.custom_minimum_size = ACCENT_SIZE
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var words := label(text, role, PixelUi.FONT_SMALL, false, shaded)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	return row


## Empty space of `height` pixels in a list.
static func gap(height: int) -> Control:
	var made := Control.new()
	made.custom_minimum_size = Vector2(0, height)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## `child` indented by `left` pixels.
static func indent(child: Control, left: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override(&"margin_left", left)
	margin.add_child(child)
	return margin


## Every non-empty label text under `root`, top to bottom.
static func texts(root: Node) -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in root.find_children("*", "Label", true, false):
		if not node.is_queued_for_deletion() and not (node as Label).text.is_empty():
			found.append((node as Label).text)
	return found
