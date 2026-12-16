class_name DebugTheme
extends RefCounted
## The debug menu's look (M6 plan D8): the PixelUi font and palette on Godot's buttons and text field. A
## developer tool, so plain, but on the palette and readable at 640×360.

## Palette buttons and text field (Art Bible §9): Night 2 fill, a Bone 1 border on focus and hover, Crimson 3
## when pressed. No anti-aliasing, so edges stay on whole pixels.
static func build() -> Theme:
	var built := Theme.new()
	built.default_font = PixelUi.pixel_font()
	built.default_font_size = PixelUi.FONT_SIZE
	var states: Dictionary[StringName, StyleBoxFlat] = {
		&"normal": _box(PixelUi.NIGHT_2, Color.TRANSPARENT),
		&"hover": _box(PixelUi.NIGHT_2, PixelUi.BONE_1),
		&"focus": _box(Color.TRANSPARENT, PixelUi.BONE_2),
		&"pressed": _box(PixelUi.CRIMSON_3, PixelUi.BONE_1),
		&"disabled": _box(PixelUi.NIGHT_2, Color.TRANSPARENT),
	}
	for state: StringName in states:
		built.set_stylebox(state, &"Button", states[state])
	built.set_stylebox(&"normal", &"LineEdit", _box(PixelUi.NIGHT_2, PixelUi.BONE_1))
	built.set_stylebox(&"focus", &"LineEdit", _box(Color.TRANSPARENT, PixelUi.BONE_2))
	for colour: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color",
			&"font_hover_pressed_color"]:
		built.set_color(colour, &"Button", PixelUi.BONE_2 if colour != &"font_color" else PixelUi.BONE_1)
	built.set_color(&"font_color", &"LineEdit", PixelUi.BONE_2)
	built.set_color(&"caret_color", &"LineEdit", PixelUi.BONE_2)
	built.set_constant(&"separation", &"VBoxContainer", 1)
	return built


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.anti_aliasing = false
	box.set_content_margin_all(2.0)
	box.content_margin_left = 4.0
	if border.a > 0.0:
		box.set_border_width_all(1)
		box.border_color = border
	return box
