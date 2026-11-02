extends CanvasLayer
## Disposable M3 art test: a dialogue-style panel with Adrian's 64x64 portrait at 1x (Art Bible §5.3)
## and one line of text. Shows a grey labelled placeholder when the portrait file does not exist yet.

const PORTRAIT_PATH := "res://assets/portraits/portrait_adrian.png"
const LINE := "Adrian: Someone wanted this found."
const NIGHT_1 := Color("#0B0E1A")
const NIGHT_2 := Color("#141B2D")
const BONE_1 := Color("#B9AE98")
const BONE_2 := Color("#E8DCC4")
const STONE_3 := Color("#5C606B")
const PANEL := Rect2(8.0, 270.0, 352.0, 82.0)
const FONT_SIZE := 12

var _panel: Control


func _ready() -> void:
	layer = 10
	_panel = Control.new()
	_panel.name = "DialoguePanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.position = PANEL.position
	_panel.size = PANEL.size
	_panel.visible = false
	add_child(_panel)
	# 1 px Bone frame, Night 2 fill, then a 1 px Night 1 frame around the portrait inside a Bone frame.
	_rect(_panel, Rect2(Vector2.ZERO, PANEL.size), BONE_1)
	_rect(_panel, Rect2(Vector2.ONE, PANEL.size - Vector2(2, 2)), NIGHT_2)
	_rect(_panel, Rect2(6, 6, 70, 70), BONE_1)
	_rect(_panel, Rect2(7, 7, 68, 68), NIGHT_1)
	var portrait_pos := Vector2(9, 9)
	var font: Font = _pixel_font()
	var texture: Texture2D = _load_portrait()
	if texture != null:
		var image_rect := TextureRect.new()
		image_rect.texture = texture
		image_rect.position = portrait_pos
		image_rect.size = Vector2(64, 64)
		image_rect.stretch_mode = TextureRect.STRETCH_KEEP  # 1x, never scaled
		image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(image_rect)
	else:
		_rect(_panel, Rect2(portrait_pos, Vector2(64, 64)), STONE_3)
		var placeholder := Label.new()
		placeholder.text = "PORTRAIT\nPLACEHOLDER"
		placeholder.position = portrait_pos
		placeholder.size = Vector2(64, 64)
		placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		placeholder.add_theme_font_override("font", font)
		placeholder.add_theme_font_size_override("font_size", 8)
		placeholder.add_theme_color_override("font_color", BONE_2)
		_panel.add_child(placeholder)
	var label := Label.new()
	label.text = LINE
	label.position = Vector2(84, 8)
	label.size = Vector2(PANEL.size.x - 92.0, 66.0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", BONE_2)
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	_panel.add_child(label)


func show_panel(shown: bool) -> void:
	_panel.visible = shown


func _rect(parent: Control, rect: Rect2, color: Color) -> void:
	var r := ColorRect.new()
	r.position = rect.position
	r.size = rect.size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)


## The default font rasterised without anti-aliasing, hinting or subpixel offsets, so every glyph pixel
## is either the text colour or transparent (no off-palette edge colours).
func _pixel_font() -> Font:
	var fallback := ThemeDB.fallback_font as FontFile
	if fallback == null:
		return ThemeDB.fallback_font
	var font := fallback.duplicate() as FontFile
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return font


## Loads the PNG straight from disk, so a portrait added later works without an import step, and a
## missing one is never an error.
func _load_portrait() -> Texture2D:
	var path: String = ProjectSettings.globalize_path(PORTRAIT_PATH)
	if not FileAccess.file_exists(path):
		return null
	var image := Image.new()
	if image.load(path) != OK:
		return null
	return ImageTexture.create_from_image(image)
