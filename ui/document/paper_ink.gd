class_name PaperInk
extends RefCounted
## Ink on paper (M14 addendum 3, G5): the text colours for every surface that is a sheet of paper (Adrian's notebook,
## a document he reads, the notes and labels on the map). PixelUi's roles are tuned for light text on dark panels;
## on Bone paper they would vanish, so this maps the **same roles** (PixelUi.Role, the styling contract) to dark
## inks from the Art Bible §3.1 ramps. Hierarchy still comes from role, size and spacing; the role names and
## their meaning are PixelUi's, only the colour changes with the surface. PixelUi itself is not changed.
##
## Every ink is at least 4.5:1 against Bone 2 `#E8DCC4` (WCAG AA for body text), most far above:
## - PRIMARY Night 1 `#0B0E1A` (about 14:1), BODY Night 2 `#141B2D` (about 12:1): the black-blue writing ink;
## - SECONDARY Wood 2 `#4A3026` (about 9:1): brown ink for labels and captions;
## - OPTIONAL Wood 3 `#6B4636` (about 6:1): faded ink for what is already read or set aside;
## - STORY and INTERACTIVE Candle 2 `#8A4A1C` (about 5:1): sepia for what matters to the story, the keys;
## - WARNING and VAMPIRIC Crimson 3 `#8C1A2B` (about 6.7:1): red ink, used sparingly;
## - COMPLETED Moss 2 `#2F5A4A` (about 6:1); UNAVAILABLE Stone 3 `#5C606B` (about 4.6:1).

const ROLE_COLORS: Dictionary[PixelUi.Role, Color] = {
	PixelUi.Role.PRIMARY: Color("#0B0E1A"),
	PixelUi.Role.BODY: Color("#141B2D"),
	PixelUi.Role.SECONDARY: Color("#4A3026"),
	PixelUi.Role.OPTIONAL: Color("#6B4636"),
	PixelUi.Role.STORY: Color("#8A4A1C"),
	PixelUi.Role.INTERACTIVE: Color("#8A4A1C"),
	PixelUi.Role.WARNING: Color("#8C1A2B"),
	PixelUi.Role.COMPLETED: Color("#2F5A4A"),
	PixelUi.Role.UNAVAILABLE: Color("#5C606B"),
	PixelUi.Role.VAMPIRIC: Color("#8C1A2B"),
}
## The red ink of annotations: underlines, the margin mark of the next step, the "new" ring (Crimson 3).
const RED_INK := Color("#8C1A2B")
## The writing ink of rules and marks drawn by hand (Night 2).
const INK := Color("#141B2D")
## Faded brown ink for quiet rules (Wood 3).
const FADED_INK := Color("#6B4636")
## Paper: Bone 1, 2, 3 (Art Bible §3.1).
const PAPER_SHADE := Color("#B9AE98")
const PAPER := Color("#E8DCC4")
const PAPER_LIGHT := Color("#F6F0E2")
## The scroll bar on paper: a 3 px ink grabber on a faint Bone 1 track, space always reserved.
const SCROLL_WIDTH := 3


static func role_color(role: PixelUi.Role) -> Color:
	return ROLE_COLORS[role]


## PixelUi.style_role on paper: the pixel font, the role's ink and `size`, auto-translation off.
static func style_role(label: Label, role: PixelUi.Role, size: int = PixelUi.FONT_BODY) -> void:
	PixelUi.style_label(label, role_color(role))
	label.add_theme_font_size_override(&"font_size", size)


## Thin ink scroll bars for paper, whose space is always reserved (no content shift).
static func scroll_theme() -> Theme:
	var built := Theme.new()
	var track := StyleBoxFlat.new()
	track.bg_color = PAPER_SHADE
	track.anti_aliasing = false
	track.content_margin_left = SCROLL_WIDTH
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = FADED_INK
	grabber.anti_aliasing = false
	grabber.content_margin_left = SCROLL_WIDTH
	grabber.content_margin_top = MenuStyle.ROW_PITCH
	for style: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		built.set_stylebox(style, &"VScrollBar", grabber)
	built.set_stylebox(&"scroll", &"VScrollBar", track)
	built.set_stylebox(&"scroll_focus", &"VScrollBar", track)
	built.set_constant(&"separation", &"VBoxContainer", 0)
	return built
