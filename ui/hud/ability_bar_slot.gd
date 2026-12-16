class_name AbilityBarSlot
extends Control
## One ability on the ability bar (M14 plan E13; addendum 2, F1: compact; addendum 3, G2 and G3: three free abilities,
## no cost UI): a fixed 24x35 slot, built in code, that shows one AbilityStatus. No panel and no border at rest: a
## faint Night 1 square behind the icon, the key under it.
## - **Icon** 16x16 on a 20x20 square: agent A2's cell in `ICONS` (`art_source/characters/M14_ABILITY_NOTES.md`,
##   "Ability icons"), its greyed row while unavailable; an id with no cell gets a placeholder glyph (two letters
##   of the name's last word). **Key or button** under the square, small, without brackets ("Shift", "RT"), for
##   the last-used device. No ability costs anything, so the slot shows no cost.
## - **Cooldown sweep** (Veil): a dark cover over the icon whose height is the share of the cooldown left (whole
##   pixels), so the icon fills back from the bottom as it recovers.
## - **On** (Senses): the square's border shows in Crimson 4 and a 1 px line runs along its bottom while the effect
##   is on (full while untimed, shrinking with the time left for a timed one).
## - **Unavailable:** the icon swaps to its greyed cell (a placeholder glyph dims instead) and the key turns
##   Secondary (it stays readable). **Waiting** (`REASON_NO_TARGET`: Feed with nothing in reach) is not dimmed: it
##   looks ready, because it is, as soon as something is in reach.
## - **An opening** (an ability in `OPENING_IDS`, Feed, turning available after it wasn't): the border blinks Candle 4
##   and Bone 3 for `OPENING_SECONDS`, so the player notices the feeding opening. Another hue than a refusal's.
## - **Refused** (`refuse`): the slot's contents shake by whole pixels and the border flashes Crimson 5 for
##   `SHAKE_SECONDS`; the bar shows the reason's word above it. At rest the border is REST_BORDER (invisible).
## Only the contents' x offset moves (during a shake); nothing resizes.

const SIZE := Vector2i(24, 35)
## A2's icon sheet: 16x16 cells, a column per ability, row 0 normal and row 1 greyed (unavailable).
const ICONS: Texture2D = preload("res://assets/ui/abilities/ability_icons.png")
## The three abilities' columns (G2): since addendum 3 the sheet holds only these (cut to three by agent UI2).
const ICON_COLUMNS: Dictionary[StringName, int] = {&"blood_veil": 0, &"enhanced_senses": 1, &"feed": 2}
const ICON_CELL := 16
## The square behind the icon; the icon sits 2 px inside it.
const BACK_RECT := Rect2i(2, 0, 20, 20)
const ICON_RECT := Rect2i(4, 2, 16, 16)
const KEY_RECT := Rect2i(0, 20, 24, 14)
const ACTIVE_RECT := Rect2i(3, 18, 18, 1)
const BACK := Color(0.0431373, 0.054902, 0.101961, 0.55)
## The border at rest: there, but invisible.
const REST_BORDER := Color(0.0431373, 0.054902, 0.101961, 0.0)
const NIGHT_1 := Color("#0B0E1A")
const CRIMSON_4 := Color("#B8293D")
const CRIMSON_5 := Color("#E04A5A")
const COVER := Color(0.0431373, 0.054902, 0.101961, 0.8)
const DIMMED := Color(0.45, 0.45, 0.45)
const CANDLE_4 := Color("#F0A033")
const BONE_3 := Color("#F6F0E2")
## The abilities whose turning available is an opening worth a blink (agent B2's FeedingAbility.ID).
const OPENING_IDS: Array[StringName] = [&"feed"]
const OPENING_SECONDS := 0.8
const OPENING_STEP := 0.2
## The shake's x offsets, one per SHAKE_STEP seconds.
const SHAKE: PackedInt32Array = [1, -1, 1, -1, 1, 0]
const SHAKE_STEP := 0.05
const SHAKE_SECONDS := 0.3
## The word for each refusal reason (AbilityStatus.REASON_*); anything else reads "Not now".
const REFUSAL_WORDS: Dictionary[StringName, String] = {
	AbilityStatus.REASON_COOLDOWN: "Cooldown",
	AbilityStatus.REASON_BLOCKED: "Blocked",
	AbilityStatus.REASON_NO_TARGET: "No target",
	AbilityStatus.REASON_BUSY: "Not now",
}

## Cut cells by "<id>:<row>".
static var _icons: Dictionary[String, Texture2D] = {}

## Label text and colour writes so far (for the steady-state test: a frame with no change makes none).
var label_writes: int = 0

var _style: StyleBoxFlat
var _content: Control
var _icon: TextureRect
var _glyph_back: ColorRect
var _glyph: Label
var _cover: ColorRect
var _key: Label
var _active_bar: ColorRect
var _status: AbilityStatus = null
var _available: bool = true
var _was_active: bool = false
## The longest `active_left` seen since the effect started: the timed bar's full length.
var _active_total: float = 0.0
var _shake_left: float = 0.0
var _opening_left: float = 0.0
## Whether the last status shown was usable now (REASON_NONE): 1 yes, 0 no, -1 before the first.
var _was_usable: int = -1


func _init() -> void:
	custom_minimum_size = Vector2(SIZE)
	size = Vector2(SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Panel.new()
	frame.name = "Frame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size = Vector2(SIZE)
	frame.position = Vector2(BACK_RECT.position)
	frame.size = Vector2(BACK_RECT.size)
	_style = StyleBoxFlat.new()
	_style.bg_color = BACK
	_style.set_border_width_all(1)
	_style.border_color = REST_BORDER
	_style.anti_aliasing = false
	frame.add_theme_stylebox_override(&"panel", _style)
	add_child(frame)
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.size = Vector2(SIZE)
	add_child(_content)
	_glyph_back = _rect("GlyphBack", ICON_RECT, NIGHT_1)
	_glyph = _label("Glyph", Rect2i(ICON_RECT.position.x, 1, ICON_RECT.size.x, 17), PixelUi.BONE_1,
			HORIZONTAL_ALIGNMENT_CENTER)
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.stretch_mode = TextureRect.STRETCH_KEEP
	_icon.position = Vector2(ICON_RECT.position)
	_icon.size = Vector2(ICON_RECT.size)
	_content.add_child(_icon)
	_cover = _rect("Cover", Rect2i(ICON_RECT.position, Vector2i(ICON_RECT.size.x, 0)), COVER)
	_key = _label("Key", KEY_RECT, PixelUi.role_color(PixelUi.Role.BODY), HORIZONTAL_ALIGNMENT_CENTER,
			PixelUi.FONT_SMALL)
	PixelUi.shade(_key)
	_active_bar = _rect("ActiveBar", ACTIVE_RECT, CRIMSON_4)
	_active_bar.visible = false


## The labels' rects again once in the tree: before that a label's minimum height comes from the default font, and
## a size clamped to it would stick (as the dialogue box's rows).
func _ready() -> void:
	for label: Label in [_glyph, _key]:
		label.size = Vector2(label.get_meta(&"rect_size") as Vector2i)


## Shows `status` with its key for `device`. Called every frame, so it writes only what changed: a label's text or
## colour (each a text-layout pass), the icon, a size, a visibility (`label_writes` counts the label writes).
func show_status(status: AbilityStatus, device: InputGlyphs.Device) -> void:
	var started: bool = status.active and not _was_active
	_was_active = status.active
	_status = status
	_available = status.is_available() or status.unavailable_reason == AbilityStatus.REASON_NO_TARGET
	var usable: bool = status.is_available()
	if usable and _was_usable == 0 and status.id in OPENING_IDS:
		_opening_left = OPENING_SECONDS
	_was_usable = 1 if usable else 0
	var texture: Texture2D = icon_for(status.id, not _available)
	if _icon.texture != texture:
		_icon.texture = texture
	_icon.visible = texture != null
	_glyph.visible = texture == null
	_glyph_back.visible = texture == null
	_set_text(_glyph, placeholder_glyph(status.display_name))
	_set_text(_key, key_text(status.action, device))
	var cover: int = 0
	if status.cooldown_total > 0.0 and status.cooldown_left > 0.0:
		cover = clampi(ceili(ICON_RECT.size.y * status.cooldown_left / status.cooldown_total), 1, ICON_RECT.size.y)
	_resize_if_changed(_cover, Vector2(ICON_RECT.size.x, cover))
	if started or status.active_left > _active_total:
		_active_total = status.active_left
	_active_bar.visible = status.active
	_resize_if_changed(_active_bar, Vector2(active_width(status.active_left, _active_total), ACTIVE_RECT.size.y))
	var dim: Color = Color.WHITE if _available else DIMMED
	_glyph.modulate = dim
	var key_color: Color = PixelUi.role_color(PixelUi.Role.BODY if _available else PixelUi.Role.SECONDARY)
	if _key.get_theme_color(&"font_color") != key_color:
		_key.add_theme_color_override(&"font_color", key_color)
		label_writes += 1
	_refresh_border()


## The refused-press feedback: a shake and a border flash for SHAKE_SECONDS.
func refuse() -> void:
	_shake_left = SHAKE_SECONDS
	_refresh_border()


## Runs the shake by `delta` seconds (from the bar's _process; tests call it directly).
func advance(delta: float) -> void:
	if _opening_left > 0.0:
		_opening_left = maxf(_opening_left - delta, 0.0)
		_refresh_border()
	if _shake_left <= 0.0:
		return
	_shake_left = maxf(_shake_left - delta, 0.0)
	var step: int = clampi(floori((SHAKE_SECONDS - _shake_left) / SHAKE_STEP), 0, SHAKE.size() - 1)
	_content.position.x = 0 if _shake_left <= 0.0 else SHAKE[step]
	_refresh_border()


func get_status() -> AbilityStatus:
	return _status


func get_key_text() -> String:
	return _key.text


func get_glyph_text() -> String:
	return _glyph.text if _glyph.visible else ""


## The cooldown cover's height in pixels (0 ready, 16 just used).
func get_cover_height() -> int:
	return int(_cover.size.y)


## The active bar's width in pixels, or -1 while it is hidden.
func get_active_width() -> int:
	return int(_active_bar.size.x) if _active_bar.visible else -1


func is_dimmed() -> bool:
	return not _available


## Whether the opening blink is running.
func is_opening() -> bool:
	return _opening_left > 0.0


func is_shaking() -> bool:
	return _shake_left > 0.0


func get_border_color() -> Color:
	return _style.border_color


func get_content_offset() -> int:
	return int(_content.position.x)


## The key or button for `action` on `device` as the bar shows it: the binding without its brackets ("Shift",
## "RT"; InputGlyphs.binding_text), "" when there is none. Under the icon its place already says "key".
static func key_text(action: StringName, device: InputGlyphs.Device) -> String:
	var text := InputGlyphs.binding_text(action, device)
	return text.substr(1, text.length() - 2) if text.length() >= 2 else text


## The refusal word for `reason` (translated).
static func refusal_word(reason: StringName) -> String:
	return TranslationServer.translate(REFUSAL_WORDS.get(reason, "Not now"))


## The placeholder glyph until an icon exists: the first two letters of the name's last word ("Blood Veil": "Ve").
static func placeholder_glyph(display_name: String) -> String:
	var words: PackedStringArray = display_name.strip_edges().split(" ", false)
	return "" if words.is_empty() else words[words.size() - 1].left(2)


## The icon for ability `id` (its greyed cell when `unavailable`), or null for an id the sheet has no cell for.
static func icon_for(id: StringName, unavailable: bool = false) -> Texture2D:
	if not ICON_COLUMNS.has(id):
		return null
	var row: int = 1 if unavailable else 0
	var key: String = "%s:%d" % [id, row]
	if not _icons.has(key):
		var cell := AtlasTexture.new()
		cell.atlas = ICONS
		cell.region = Rect2(ICON_COLUMNS[id] * ICON_CELL, row * ICON_CELL, ICON_CELL, ICON_CELL)
		_icons[key] = cell
	return _icons[key]


## The sheet cell the slot shows now, (column, row), or (-1, -1) while it shows a placeholder glyph.
func get_icon_cell() -> Vector2i:
	var cell := _icon.texture as AtlasTexture if _icon.visible else null
	return Vector2i(cell.region.position / ICON_CELL) if cell != null else Vector2i(-1, -1)


## The timed active bar's width for `left` of `total` seconds: full when untimed, at least 1 px while time is left.
static func active_width(left: float, total: float) -> int:
	if total <= 0.0 or left >= total:
		return ACTIVE_RECT.size.x
	if left <= 0.0:
		return 0
	return clampi(ceili(ACTIVE_RECT.size.x * left / total), 1, ACTIVE_RECT.size.x)


func _refresh_border() -> void:
	var color: Color = REST_BORDER
	if _shake_left > 0.0:
		color = CRIMSON_5
	elif _opening_left > 0.0:
		var blink: int = floori((OPENING_SECONDS - _opening_left) / OPENING_STEP + 0.001)  # 0.001: float steps
		color = CANDLE_4 if blink % 2 == 0 else BONE_3
	elif _status != null and _status.active:
		color = CRIMSON_4
	if _style.border_color != color:
		_style.border_color = color


func _rect(node_name: String, rect: Rect2i, color: Color) -> ColorRect:
	var made := ColorRect.new()
	made.name = node_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.color = color
	made.position = Vector2(rect.position)
	made.size = Vector2(rect.size)
	_content.add_child(made)
	return made


func _label(node_name: String, rect: Rect2i, color: Color, align: HorizontalAlignment,
		font_size: int = PixelUi.FONT_SIZE) -> Label:
	var made := Label.new()
	made.name = node_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.horizontal_alignment = align
	PixelUi.style_label(made, color)
	made.add_theme_font_size_override(&"font_size", font_size)
	made.set_meta(&"rect_size", rect.size)
	made.position = Vector2(rect.position)
	made.size = Vector2(rect.size)
	_content.add_child(made)
	return made


## Writes `text` if it changed; returns whether it did.
func _set_text(label: Label, text: String) -> bool:
	if label.text == text:
		return false
	label.text = text
	label_writes += 1
	return true


static func _resize_if_changed(rect: Control, wanted: Vector2) -> void:
	if rect.size != wanted:
		rect.size = wanted
