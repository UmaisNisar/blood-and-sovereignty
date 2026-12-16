class_name DocumentReader
extends Control
## Reading a document in the world (M14 addendum 3, G5): when Adrian reads a document object (an Inspectable whose
## document is an ItemData.Kind.DOCUMENT), its actual text opens here on the document page (DocumentPage), the same
## presentation the journal's Notes use to reopen it. One sheet in the middle of the screen over a dimmed world,
## with one quiet key line under it; no nested menus.
##
## - **Input:** `interact` turns to the next page and, on the last, puts the sheet down; `move_right`/`move_down`
##   and `move_left`/`move_up` turn pages either way without closing; `cancel`/`pause` (and `journal`) put it down
##   at once. The key line names only what a key does now ("Next page" or "Put down", never "Read").
## - **A menu while open,** with menu id `document`: it pauses the tree and sends `EventBus.menu_opened`/`menu_closed`,
##   so the player, the hint cards, the journal and the pause menu wait (their existing menu blocks). The press that
##   opened it is ignored, as the M6 menus do.
## - **Read marks:** putting it down after `read_after_seconds` on show, or after turning to its last page, sets its
##   registered `flag_read_<item_id>` (JournalItemsView.mark_read): read in the world, it shows as read in Notes.
## Found by the Inspectable through the group GROUP; without one in the tree, Inspectables fall back to the inspect
## notice.

signal closed(item_id: StringName)

const GROUP := &"document_reader"
const MENU_ID := &"document"
## The same sheet, at the same size, as the journal's Notes pin it (JournalLayout.DOCUMENT): one presentation, the
## same pages in both places.
const PAGE_SIZE := Vector2(282, 272)
const PAGE_TOP := 34
const HINT_GAP := 4
const BACKDROP := Color(0.043137256, 0.05490196, 0.101960786, 0.72)
const NEXT_WORD := "Next page"
const DOWN_WORD := "Put down"
const BACK_WORD := "Put down"

## Injected by tests. Unset: loaded from ItemRegistry.PATH.
var item_registry: ItemRegistry = null
## Injected by tests. Unset: loaded from IdRegistry.FLAGS_PATH.
var flag_registry: IdRegistry = null
## How long a document must be on show before putting it down counts as reading it (the journal's 1 s rule).
var read_after_seconds: float = 1.0
var ui_sounds := UiSounds.new(func() -> Variant: return _page.get_page() if _page != null else 0)

var _open: bool = false
var _item_id: StringName = &""
var _opened_frame: int = -1
var _opened_msec: int = 0
var _reached_end: bool = false
var _paused_tree: bool = false
var _keys := MenuInput.new()
var _page: DocumentPage
var _hint: Label


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_page = DocumentPage.new()
	_page.name = "Page"
	add_child(_page)
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	PixelUi.shade(_hint)
	add_child(_hint)
	_page.page_changed.connect(_on_page_changed.unbind(1))
	visible = false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)


func _input(event: InputEvent) -> void:
	if _keys.track_device(event) and _open:
		_page.set_device(_keys.device)
		_refresh_hint()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	var action: StringName = _action_of(event)
	if action.is_empty():
		return
	get_viewport().set_input_as_handled()
	if event.is_echo() or Engine.get_process_frames() == _opened_frame:
		return
	ui_sounds.run(action, _on_action)


## Opens document `item_id` on its first page. False (nothing opens) when it is not a document with words.
func open_item(item_id: StringName) -> bool:
	var item: ItemData = _items().find(item_id) if _items() != null else null
	if item == null or item.kind != ItemData.Kind.DOCUMENT \
			or (item.body.strip_edges().is_empty() and item.description.strip_edges().is_empty()):
		return false
	if _open:
		close()
	_open = true
	_item_id = item_id
	_opened_frame = Engine.get_process_frames()
	_opened_msec = Time.get_ticks_msec()
	_keys.reset()
	_layout()
	_page.animate = true
	_page.show_item(item, _keys.device)
	_reached_end = false
	_refresh_hint()
	visible = true
	ui_sounds.opened()
	_paused_tree = not get_tree().paused
	get_tree().paused = true
	EventBus.menu_opened.emit(MENU_ID)
	return true


## Puts the document down: the read mark (see the class notes), unpauses, sends menu_closed and `closed`.
func close() -> void:
	if not _open:
		return
	_open = false
	var seen: bool = _reached_end or Time.get_ticks_msec() - _opened_msec >= int(read_after_seconds * 1000.0)
	if seen:
		JournalItemsView.mark_read(_item_id, _flags())
	visible = false
	if _paused_tree:
		get_tree().paused = false
	_paused_tree = false
	EventBus.menu_closed.emit(MENU_ID)
	var item_id: StringName = _item_id
	_item_id = &""
	closed.emit(item_id)


func is_open() -> bool:
	return _open


func get_item_id() -> StringName:
	return _item_id


func get_page() -> DocumentPage:
	return _page


func get_hint() -> String:
	return _hint.text


func _on_action(action: StringName) -> void:
	match action:
		MenuInput.ACCEPT:
			if not _page.next_page():
				close()
		&"next":
			_page.next_page()
		&"previous":
			_page.previous_page()
		MenuInput.BACK:
			close()


func _on_page_changed() -> void:
	_reached_end = _reached_end or (_open and _page.is_last_page())
	_refresh_hint()


func _refresh_hint() -> void:
	var accept: String = NEXT_WORD if not _page.is_last_page() else DOWN_WORD
	var parts := PackedStringArray([InputGlyphs.prompt_text(MenuInput.ACCEPT, _keys.device, tr(accept))])
	if not _page.is_last_page():
		parts.append(InputGlyphs.prompt_text(MenuInput.CANCEL, _keys.device, tr(BACK_WORD)))
	_hint.text = "  ".join(parts)


func _layout() -> void:
	var view: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(640, 360)
	_page.position = Vector2(floorf((view.x - PAGE_SIZE.x) / 2.0), PAGE_TOP)
	_page.size = PAGE_SIZE
	var top: float = PAGE_TOP + PAGE_SIZE.y + HINT_GAP
	_hint.position = Vector2(0, top)
	_hint.size = Vector2(view.x, maxf(view.y - top - 2, 0.0))
	queue_redraw()


func _action_of(event: InputEvent) -> StringName:
	if InputMap.has_action(&"journal") and event.is_action_pressed(&"journal", true):
		return MenuInput.BACK
	for pair: Array in [[&"move_right", &"next"], [&"move_down", &"next"], [&"move_left", &"previous"],
			[&"move_up", &"previous"]]:
		if InputMap.has_action(pair[0]) and event.is_action_pressed(pair[0], true):
			return pair[1]
	var action: StringName = _keys.pressed_action(event)
	return action if action == MenuInput.ACCEPT or action == MenuInput.BACK else &""


func _items() -> ItemRegistry:
	if item_registry == null and ResourceLoader.exists(ItemRegistry.PATH):
		item_registry = load(ItemRegistry.PATH) as ItemRegistry
	return item_registry


func _flags() -> IdRegistry:
	if flag_registry == null and ResourceLoader.exists(IdRegistry.FLAGS_PATH):
		flag_registry = load(IdRegistry.FLAGS_PATH) as IdRegistry
	return flag_registry
