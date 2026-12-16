class_name JournalItemsView
extends RefCounted
## What the journal's Notes and Pocket sections show (M14 plan E2, E3; R12, R13; §4B F7; addendum 3 G5), built as
## labels in paper ink (PaperInk) by role, every line wrapping (F10).
## - **Notes, an index:** every held DOCUMENT, in item-registry order (story order), on the left page. A note not
##   read yet in this save is ringed in red ink and written in the body ink; read ones are in faded ink. The note
##   itself shows on the document page (DocumentPage, the journal's Notes; build_details is only the empty words).
##   "Read" is the story flag `flag_read_<item_id>` (READ_PREFIX), kept in GameState's flags (so it saves, with no new
##   save section) and set only when that flag is registered (the `flag_visited_` pattern). An unregistered note
##   never shows as new. Reading it in the world (DocumentReader) sets it too.
## - **Pocket, a register and an exhibit label:** every held EVIDENCE or KEY item, in item-registry order, with its
##   inked icon (JournalIcon, by kind); the chosen one's label: icon and name, its kind, then "What it is"
##   (description), "Why it matters" (`purpose`, in the Story ink) and "Where found" (`found_at`), each when known.

const NOTES := &"notes"
const POCKET := &"pocket"
const READ_PREFIX := "flag_read_"
const KIND_WORDS: Dictionary[ItemData.Kind, String] = {
	ItemData.Kind.EVIDENCE: "Evidence",
	ItemData.Kind.KEY: "Key",
	ItemData.Kind.DOCUMENT: "Document",
}
## The Pocket card's field labels and the width of their column.
const WHAT := "What it is"
const WHY := "Why it matters"
const WHERE := "Where found"
const FIELD_WIDTH := 76
## The unread mark: a red-ink dot in a hand-drawn ring before the note's title.
const NEW_MARK := Vector2(2, 2)
const NEW_MARK_CELL := Vector2(13, 13)
const NEW_RING_RADIUS := 3.0


## The ids of the held items `tab` lists, in registry order. `holds` is `func(id) -> bool`.
static func listed(items: ItemRegistry, tab: StringName, holds: Callable) -> Array[StringName]:
	var found: Array[StringName] = []
	if items == null:
		return found
	for item: ItemData in items.items:
		if item != null and _belongs(item, tab) and bool(holds.call(item.id)):
			found.append(item.id)
	return found


## The story flag that records note `item_id` as read in this save.
static func read_flag(item_id: StringName) -> StringName:
	return StringName(READ_PREFIX + String(item_id))


## Whether note `item_id` is new to the player: its read flag is registered and not set.
static func is_unread(item_id: StringName, flags: IdRegistry) -> bool:
	var flag := read_flag(item_id)
	return flags != null and flags.ids.has(flag) and not GameState.has_flag(flag)


## Records note `item_id` as read (when its flag is registered and not yet set). True when it changed.
static func mark_read(item_id: StringName, flags: IdRegistry) -> bool:
	if item_id.is_empty() or not is_unread(item_id, flags):
		return false
	GameState.set_flag(read_flag(item_id))
	return true


## Fills `list` with a row per listed item (or the empty words). Returns each item's [cursor, text, resting role].
static func build_list(list: VBoxContainer, items: ItemRegistry, ids: Array[StringName], tab: StringName,
		flags: IdRegistry) -> Dictionary[StringName, Array]:
	JournalView.clear_list(list)
	var rows: Dictionary[StringName, Array] = {}
	if ids.is_empty():
		JournalView.add_header(list, _t("Nothing read yet." if tab == NOTES else "Nothing held."))
		return rows
	for id: StringName in ids:
		var item: ItemData = items.find(id)
		if tab == NOTES:
			var unread: bool = is_unread(id, flags)
			rows[id] = JournalView.add_choice_row(list, _t(item.display_name),
					PixelUi.Role.BODY if unread else PixelUi.Role.OPTIONAL, _new_mark(unread))
		else:
			var lead := JournalIcon.make(item.kind)
			lead.custom_minimum_size.x += 4  # a gap before the name
			rows[id] = JournalView.add_choice_row(list, _t(item.display_name), PixelUi.Role.BODY, lead)
	return rows


## Fills `list` with the chosen item's page or card (see the class notes), or a line saying where these come
## from. `{action}` tokens in the text show `device`'s key or button (InputGlyphs.fill_action_tokens).
static func build_details(list: VBoxContainer, item: ItemData, tab: StringName,
		device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD) -> void:
	JournalView.clear_list(list)
	if item == null:
		JournalView.add_line(list, _t("Documents you read are kept here, to read again." if tab == NOTES
				else "What you carry: what each thing is, and why it matters."), PixelUi.Role.SECONDARY)
		return
	if tab == NOTES:  # a note itself shows on the document page; this pane only says where they come from
		return
	_card_head(list, item)
	_field(list, _t(WHAT), InputGlyphs.fill_action_tokens(_t(item.description), device), PixelUi.Role.BODY)
	_field(list, _t(WHY), _t(item.purpose), PixelUi.Role.STORY)
	_field(list, _t(WHERE), _t(item.found_at), PixelUi.Role.SECONDARY)


## The card's head: the icon at twice the size, then the name and the kind word beside it.
static func _card_head(list: VBoxContainer, item: ItemData) -> void:
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", 8)
	list.add_child(head)
	var icon := JournalIcon.make(item.kind, 2)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(icon)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	words.add_child(JournalView.make_label(_t(item.display_name), PixelUi.Role.PRIMARY, PixelUi.FONT_TITLE))
	words.add_child(JournalView.make_label(_t(KIND_WORDS.get(item.kind, "")), PixelUi.Role.SECONDARY,
			PixelUi.FONT_SMALL))


## One labelled field of the card (left: its label, small; right: the value, wrapping). Nothing when empty.
static func _field(list: VBoxContainer, label: String, value: String, role: PixelUi.Role) -> void:
	if value.strip_edges().is_empty():
		return
	list.add_child(JournalView.make_gap(8))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 6)
	list.add_child(row)
	var name_label := JournalView.make_label(label, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	name_label.custom_minimum_size = Vector2(FIELD_WIDTH, 0)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(name_label)
	var value_label := JournalView.make_label(value, role, PixelUi.FONT_BODY)
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(value_label)


## The unread mark's cell: a red-ink dot ringed by hand when `unread`, else an empty cell of the same width (rows
## line up).
static func _new_mark(unread: bool) -> Control:
	var cell := NewMarkCell.new()
	cell.ringed = unread
	cell.name = "NewMark"
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.custom_minimum_size = NEW_MARK_CELL
	if unread:
		var mark := ColorRect.new()
		mark.name = "Dot"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.color = PaperInk.RED_INK
		mark.position = Vector2(4, 8)
		mark.size = NEW_MARK
		cell.add_child(mark)
	return cell


static func _belongs(item: ItemData, tab: StringName) -> bool:
	return (item.kind == ItemData.Kind.DOCUMENT) == (tab == NOTES)


static func _t(text: String) -> String:
	return String(TranslationServer.translate(text)) if not text.is_empty() else ""


## The unread mark's cell, which draws the ring round its dot.
class NewMarkCell extends Control:
	var ringed: bool = false

	func _draw() -> void:
		if ringed:
			PaperArt.ring(self, Vector2(5, 9), NEW_RING_RADIUS, PaperInk.RED_INK)
