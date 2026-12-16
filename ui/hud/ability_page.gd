class_name AbilityPage
extends Control
## The journal's Abilities section (M14 plan E13; §4B F7; addendum 3, G2, G3 and G5): Adrian's own observations of
## what his body can do, written across the notebook's two pages. Every ability in the group `AbilityStatus.GROUP`,
## in bar order (AbilityBar.find_abilities), gets an entry: the first half on the left page, the rest on the right
## (with today's three, Blood Veil and Enhanced Senses on the left, Feeding on the right). Each entry:
## - its icon on a small dark plate (the bar's art, which is made for dark ground), or the bar's placeholder glyph;
## - its name underlined in red ink, and its key or button for the device in use, as the bar shows it;
## - what it does (`AbilityStatus.summary`, wrapping);
## - its cooldown when it has one, and whether it can be used now (Ready, Active, Recovering, Needs a target, ...).
##   The open journal itself holds Adrian's input, so every ability reports REASON_BUSY while the page shows; the
##   page then says what he will find on closing it (active, cooldown left, else ready).
## No Blood costs: Adrian has no Blood meter any more (G3), and the page never reads a cost. Paper ink by role
## (PaperInk); no borders: the chosen entry carries a red-ink rule in its margin. Each page's column scrolls if it
## must (F10: nothing is cut off).
##
## Host interface (fixed 584×278, the notebook's spread): `show_page(device)` each time the tab shows or the device
## changes; `handle_action(action)` takes `move_up`/`move_down` (choose an entry, scrolled into view);
## `get_selected()`, `get_texts()` and `get_card_rects()` for tests and the journal's move sound. It never resizes.

const SIZE := Vector2i(584, 278)
const MAX_CARDS := 6
const LINE_SPACING := -2
const CARD_GAP := 10
const ICON_SCALE := 2
## The two columns, page coordinates: the notebook's left and right writing areas.
const COLUMNS: Array[Rect2] = [Rect2(12, 8, 272, 262), Rect2(304, 8, 272, 262)]
const PLATE := Color("#141B2D")
const ACCENT := PaperInk.RED_INK
## The availability words and roles, by AbilityStatus.REASON_*.
const STATE_WORDS: Dictionary[StringName, String] = {
	AbilityStatus.REASON_NONE: "Ready",
	AbilityStatus.REASON_COOLDOWN: "Recovering",
	AbilityStatus.REASON_BLOCKED: "Blocked",
	AbilityStatus.REASON_NO_TARGET: "Needs a target",
	AbilityStatus.REASON_BUSY: "Not now",
}
const STATE_ROLES: Dictionary[StringName, PixelUi.Role] = {
	AbilityStatus.REASON_NONE: PixelUi.Role.COMPLETED,
	AbilityStatus.REASON_NO_TARGET: PixelUi.Role.SECONDARY,
}

var _scrolls: Array[ScrollContainer] = []
var _columns: Array[VBoxContainer] = []
var _empty: Label
var _selected: int = 0


func _init() -> void:
	custom_minimum_size = Vector2(SIZE)
	size = Vector2(SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	theme = PaperInk.scroll_theme()
	for i: int in COLUMNS.size():
		var scroll := ScrollContainer.new()
		scroll.name = "Scroll%d" % i
		scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.position = COLUMNS[i].position
		scroll.size = COLUMNS[i].size
		add_child(scroll)
		var column := VBoxContainer.new()
		column.name = "Cards" if i == 0 else "Cards%d" % i
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override(&"separation", CARD_GAP)
		scroll.add_child(column)
		_scrolls.append(scroll)
		_columns.append(column)
	_empty = _text("Empty", "", PixelUi.Role.SECONDARY, PixelUi.FONT_BODY, true)
	_columns[0].add_child(_empty)


## Rebuilds the page from the abilities now, with `device`'s keys; keeps the chosen entry and the scroll.
func show_page(device: InputGlyphs.Device) -> void:
	if not is_node_ready():
		return
	var places: Array[int] = []
	for scroll: ScrollContainer in _scrolls:
		places.append(scroll.scroll_vertical)
	for card: Control in _card_nodes():
		card.get_parent().remove_child(card)
		card.queue_free()
	var statuses: Array[AbilityStatus] = read_statuses()
	_empty.text = tr("No abilities yet.") if statuses.is_empty() else ""
	_empty.visible = statuses.is_empty()
	var left: int = ceili(statuses.size() / 2.0)
	for i: int in statuses.size():
		_columns[0 if i < left else 1].add_child(_card(statuses[i], device))
	_selected = clampi(_selected, 0, maxi(statuses.size() - 1, 0))
	_mark()
	for i: int in _scrolls.size():
		_scrolls[i].set_deferred(&"scroll_vertical", places[i])


## `move_up`/`move_down` choose the previous or next entry (true: used). Anything else is not the page's.
func handle_action(action: StringName) -> bool:
	if action != MenuInput.UP and action != MenuInput.DOWN:
		return false
	var count: int = _card_nodes().size()
	if count == 0:
		return true
	_selected = clampi(_selected + (-1 if action == MenuInput.UP else 1), 0, count - 1)
	_mark()
	_show_selected.call_deferred()
	return true


## The chosen entry's index (0 with none).
func get_selected() -> int:
	return _selected


## The statuses of the abilities on the bar, in its order.
func read_statuses() -> Array[AbilityStatus]:
	var statuses: Array[AbilityStatus] = []
	if not is_inside_tree():
		return statuses
	var nodes: Array[Node] = []
	for node: Node in get_tree().get_nodes_in_group(AbilityStatus.GROUP):
		if node.has_method(&"get_status"):
			nodes.append(node)
	nodes.sort_custom(AbilityBar.comes_before)
	for node: Node in nodes.slice(0, MAX_CARDS):
		var status: AbilityStatus = node.call(&"get_status") as AbilityStatus
		if status != null:
			statuses.append(status)
	return statuses


## Every text on the page, entry by entry (name, key, what it does, cooldown, state), or the empty line (tests).
func get_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for card: Control in _card_nodes():
		texts.append_array(card_texts(card))
	if _empty.visible and not _empty.text.is_empty():
		texts.append(_empty.text)
	return texts


## The entries' rects in page coordinates, unscrolled (tests: they stay inside the page and never overlap).
func get_card_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for card: Control in _card_nodes():
		var column: Control = card.get_parent() as Control
		var scroll: Control = column.get_parent() as Control
		rects.append(Rect2(scroll.position + card.get_global_position() - column.get_global_position(), card.size))
	return rects


## An entry's words, top to bottom: its name, key, what it does, cooldown and state (not the icon's placeholder).
static func card_texts(card: Node) -> PackedStringArray:
	var found: PackedStringArray = JournalView.texts(card)
	var glyph: Label = card.find_child("Glyph", true, false) as Label
	if glyph != null and found.has(glyph.text):
		found.remove_at(found.find(glyph.text))
	return found


## "Cooldown 2.5 s", or "" with none.
static func cooldown_words(status: AbilityStatus) -> String:
	if status.cooldown_total <= 0.0:
		return ""
	var seconds: String = String.num(status.cooldown_total, 1).trim_suffix(".0")
	return TranslationServer.translate("Cooldown %s s") % seconds


## Whether it can be used now, in words: Active while on, else Ready or why not (see `reason`).
static func state_words(status: AbilityStatus) -> String:
	if status.active:
		return TranslationServer.translate("Active")
	return TranslationServer.translate(STATE_WORDS.get(reason(status), "Not now"))


## The status's reason, except REASON_BUSY (the journal holds Adrian's input): then still recovering, or ready.
static func reason(status: AbilityStatus) -> StringName:
	if status.unavailable_reason != AbilityStatus.REASON_BUSY:
		return status.unavailable_reason
	if status.cooldown_left > 0.0:
		return AbilityStatus.REASON_COOLDOWN
	return AbilityStatus.REASON_NONE


func _card(status: AbilityStatus, device: InputGlyphs.Device) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card_%s" % status.id
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 8)
	card.add_child(row)
	row.add_child(_icon(status))
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 1)
	row.add_child(words)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", 6)
	words.add_child(head)
	head.add_child(_text("Name", status.display_name, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING, false))
	head.add_child(_text("Key", InputGlyphs.binding_text(status.action, device), PixelUi.Role.INTERACTIVE,
			PixelUi.FONT_BODY, false))
	var rule := ColorRect.new()
	rule.name = "Underline"
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = ACCENT
	rule.custom_minimum_size = Vector2(40, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	words.add_child(rule)
	words.add_child(_text("Summary", status.summary, PixelUi.Role.BODY, PixelUi.FONT_BODY, true))
	var facts := HBoxContainer.new()
	facts.name = "Facts"
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.add_theme_constant_override(&"separation", 10)
	words.add_child(facts)
	for fact: Array in [["Cooldown", cooldown_words(status), PixelUi.Role.SECONDARY],
			["State", state_words(status), _state_role(status)]]:
		if not String(fact[1]).is_empty():
			facts.add_child(_text(fact[0], fact[1], fact[2], PixelUi.FONT_SMALL, false))
	return card


func _icon(status: AbilityStatus) -> Control:
	var plate := PanelContainer.new()
	plate.name = "Plate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = PLATE
	style.anti_aliasing = false
	style.set_content_margin_all(2)
	plate.add_theme_stylebox_override(&"panel", style)
	var texture: Texture2D = AbilityBarSlot.icon_for(status.id)
	if texture == null:
		var glyph := Label.new()
		glyph.name = "Glyph"
		glyph.text = AbilityBarSlot.placeholder_glyph(status.display_name)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		PixelUi.style_role(glyph, PixelUi.Role.SECONDARY)
		glyph.custom_minimum_size = Vector2(16 * ICON_SCALE, 16 * ICON_SCALE)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plate.add_child(glyph)
		return plate
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = texture
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	icon.custom_minimum_size = Vector2(16 * ICON_SCALE, 16 * ICON_SCALE)
	plate.add_child(icon)
	return plate


static func _state_role(status: AbilityStatus) -> PixelUi.Role:
	if status.active:
		return PixelUi.Role.VAMPIRIC
	return STATE_ROLES.get(reason(status), PixelUi.Role.UNAVAILABLE)


## The chosen entry gets the red-ink rule in its margin; the others keep the same space, unruled.
func _mark() -> void:
	var cards: Array[Control] = _card_nodes()
	for i: int in cards.size():
		var style := StyleBoxFlat.new()
		style.draw_center = false
		style.anti_aliasing = false
		style.border_width_left = 2
		style.border_color = ACCENT if i == _selected else Color(ACCENT, 0.0)
		style.content_margin_left = 6
		style.content_margin_right = 2
		style.content_margin_top = 2
		style.content_margin_bottom = 2
		cards[i].add_theme_stylebox_override(&"panel", style)


func _show_selected() -> void:
	var cards: Array[Control] = _card_nodes()
	if _selected < cards.size():
		var column: Node = cards[_selected].get_parent()
		(column.get_parent() as ScrollContainer).ensure_control_visible(cards[_selected])


## The entries in reading order: the left page's, then the right's.
func _card_nodes() -> Array[Control]:
	var cards: Array[Control] = []
	for column: VBoxContainer in _columns:
		for child: Node in column.get_children():
			if child is PanelContainer and not child.is_queued_for_deletion():
				cards.append(child as Control)
	return cards


func _text(node_name: String, text: String, role: PixelUi.Role, font_size: int, wrap: bool) -> Label:
	var made := Label.new()
	made.name = node_name
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	PaperInk.style_role(made, role, font_size)
	made.add_theme_constant_override(&"line_spacing", LINE_SPACING)
	if wrap:
		made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made
