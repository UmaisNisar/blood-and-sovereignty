class_name RosterCard
extends HqNote
## One person in the roster's list (M14 §4G, F3): a fixed 184×44 card with their face, a 32×32 crop of their portrait
## (RosterPortraits), at 1:1; a `>` cursor when selected; their name; the mark of the action they offer now
## ("Recruit", "Turn"); their kind and role ("Human, broker") and their state in words ("Recruited. Loyalty: steady."),
## one line each, cut with an ellipsis (the dossier beside the list says it all). An HqNote, so the screens' and
## tests' note contract holds: `show_text`, `set_mark`, `get_mark`, `set_selected`, and the "Line" and "Body" labels.
## Nothing in it moves or resizes.

const CARD_SIZE := Vector2(184, 44)
const FACE := Vector2(32, 32)
## The part of a 64×64 bust a card shows: the face, at 1:1.
const FACE_REGION := Rect2(16, 6, 32, 32)

var _face: TextureRect


func _init() -> void:
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE


func _ready() -> void:
	var frame := ColorRect.new()
	frame.name = "FaceFrame"
	frame.color = PixelUi.NIGHT_2.darkened(0.45)
	frame.position = Vector2(5, 5)
	frame.size = FACE + Vector2(2, 2)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_face = TextureRect.new()
	_face.name = "Face"
	_face.position = Vector2(6, 6)
	_face.size = FACE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	var left: float = 42.0
	var width: float = CARD_SIZE.x - left - 4
	_cursor = MenuStyle.label(self, "Cursor", Rect2(left, 1, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT),
			PixelUi.BONE_2)
	_title = MenuStyle.label(self, "Title", Rect2(left + MenuStyle.CURSOR_WIDTH, 1, width - MenuStyle.CURSOR_WIDTH - 46,
			MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1)
	_mark = MenuStyle.label(self, "Mark", Rect2(CARD_SIZE.x - 4 - 46, 1, 46, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_2,
			HORIZONTAL_ALIGNMENT_RIGHT)
	_line = MenuStyle.label(self, "Line", Rect2(left, 16, width, 13), PixelUi.BONE_1)
	_body = MenuStyle.label(self, "Body", Rect2(left, 28, width, 13), PixelUi.BONE_1)
	for small: Label in [_line, _body, _mark]:
		small.add_theme_font_size_override(&"font_size", PixelUi.FONT_SMALL)
	_mark.add_theme_color_override(&"font_color", PixelUi.role_color(PixelUi.Role.INTERACTIVE))
	set_selected(false)


## The face to show (a 64×64 portrait, cropped to FACE_REGION), or null for none.
func set_portrait(portrait: Texture2D) -> void:
	if portrait == null:
		_face.texture = null
		return
	var crop := AtlasTexture.new()
	crop.atlas = portrait
	crop.region = FACE_REGION
	_face.texture = crop


func get_portrait() -> Texture2D:
	var crop := _face.texture as AtlasTexture
	return crop.atlas if crop != null else null
