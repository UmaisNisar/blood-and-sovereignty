class_name PixelUi
extends RefCounted
## Shared look for the M4 prompt and notice (Art Bible §9): palette colours and a pixel-crisp label font.
## Until a licensed pixel font is chosen, the default font is rasterised without anti-aliasing, hinting or
## subpixel offsets (the M3 art-scene method), so every glyph pixel is the text colour or transparent.

const NIGHT_2 := Color("#141B2D")  # panel fill
const BONE_1 := Color("#B9AE98")  # panel border, secondary text
const BONE_2 := Color("#E8DCC4")  # body text
const CRIMSON_3 := Color("#8C1A2B")  # corner accents
## Em size; the default font's capitals come out about 9 px tall, inside Art Bible §9's 7–9 px.
const FONT_SIZE := 12

## M14 addendum 2 (§4B, the visual hierarchy contract): every UI surface picks its text colour by **role**, never by
## a raw hex, so the same kind of information looks the same everywhere. Hierarchy comes from role colour, size,
## spacing and restraint, not from more borders. Names are the contract; the UI agent may tune values.
enum Role {
	PRIMARY,      ## Headings, the selected item, the one action that matters now. Bone 3.
	BODY,         ## Reading text. Bone 2.
	SECONDARY,    ## Labels, secondary actions, captions. Bone 1.
	OPTIONAL,     ## Optional or already-read information; inactive tabs. Stone 4.
	STORY,        ## Important story information, key items, mission destinations. Candle 4.
	INTERACTIVE,  ## Interactable objects and their prompts' verb. Candle 5.
	WARNING,      ## Warnings, enemy alerts, refusals, danger. Crimson 5.
	COMPLETED,    ## Completed objectives. Moss 3.
	UNAVAILABLE,  ## Unavailable abilities and actions. Stone 3.
	VAMPIRIC,     ## Abilities, Blood, active supernatural effects. Crimson 4.
}
const ROLE_COLORS: Dictionary[Role, Color] = {
	Role.PRIMARY: Color("#F6F0E2"),
	Role.BODY: Color("#E8DCC4"),
	Role.SECONDARY: Color("#B9AE98"),
	Role.OPTIONAL: Color("#858A94"),
	Role.STORY: Color("#F0A033"),
	Role.INTERACTIVE: Color("#FFD27A"),
	Role.WARNING: Color("#E04A5A"),
	Role.COMPLETED: Color("#5E8C6A"),
	Role.UNAVAILABLE: Color("#5C606B"),
	Role.VAMPIRIC: Color("#B8293D"),
}
## Type scale (em sizes of the pixel font). Values may be tuned; names are the contract.
const FONT_TITLE := 16
const FONT_HEADING := 12
const FONT_BODY := 12
const FONT_SMALL := 10


## Text and icons drawn straight over the world (no panel behind them: the HUD, the tracker, the ability bar's
## keys) get a 1 px drop shadow in Night 1, so they read on lit walls and dark water alike without a box.
const SHADE := Color("#0B0E1A")
## The fill of the few small cards that remain (hints, the pick-up toast): Night 2, slightly see-through, no
## border, so they sit on the world rather than frame it.
const CARD_FILL := Color(0.078431375, 0.105882354, 0.1764706, 0.86)


static func role_color(role: Role) -> Color:
	return ROLE_COLORS[role]


## style_label() by role and size: the one way new UI styles a label.
static func style_role(label: Label, role: Role, size: int = FONT_BODY) -> void:
	style_label(label, role_color(role))
	label.add_theme_font_size_override(&"font_size", size)


## A 1 px Night 1 drop shadow under `label`'s glyphs (for text over the world; see SHADE).
static func shade(label: Label) -> void:
	label.add_theme_color_override(&"font_shadow_color", SHADE)
	label.add_theme_constant_override(&"shadow_offset_x", 1)
	label.add_theme_constant_override(&"shadow_offset_y", 1)
	label.add_theme_constant_override(&"shadow_outline_size", 0)


## The borderless card style (CARD_FILL) for a small notice over the world.
static func card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_FILL
	style.anti_aliasing = false
	return style

static var _font: Font = null


static func pixel_font() -> Font:
	if _font != null:
		return _font
	var fallback := ThemeDB.fallback_font as FontFile
	if fallback == null:
		_font = ThemeDB.fallback_font
		return _font
	var font := fallback.duplicate() as FontFile
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_font = font
	return _font


## Applies the pixel font, size and colour to `label`, and turns off automatic translation: callers
## translate the words themselves, never the composed "[E] Inspect" string.
static func style_label(label: Label, color: Color) -> void:
	label.add_theme_font_override(&"font", pixel_font())
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.add_theme_color_override(&"font_color", color)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
