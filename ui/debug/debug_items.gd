class_name DebugItems
extends RefCounted
## The debug menu's item column (M6 plan D8; M7 plan D9). Two modes, chosen when the menu first opens:
## - **Registry** (the item registry has items): one button per registered item, "[x] id" when held, "[-] id"
##   when not; a press gives or takes it. Held ids the registry doesn't know (an old save, a renamed id) are
##   listed after them, marked "(unregistered)", and a press removes them. The typed-id field is hidden.
## - **Fallback** (no registry, or an empty one): the M6 column, unchanged: type an id to add or remove it,
##   and the held items are listed; pressing one removes it.
## Items change through GameState.add_item / remove_item, as in M6.

const CHECKED := "[x] "
const UNCHECKED := "[-] "
const UNREGISTERED := " (unregistered)"

## Injected by the menu (tests inject theirs). Unset: loaded from ItemRegistry.PATH.
var registry: ItemRegistry = null

var _menu: Control
var _list: VBoxContainer
var _scroll: ScrollContainer
var _field: LineEdit
var _add: Button
var _remove: Button
var _status: Label
var _set_up: bool = false
var _registry_mode: bool = false
## Registry mode: the button of each registered item.
var _buttons: Dictionary[StringName, Button] = {}
var _queued: bool = false


func _init(menu: Control) -> void:
	_menu = menu
	_list = menu.get_node(^"ItemScroll/List") as VBoxContainer
	_scroll = menu.get_node(^"ItemScroll") as ScrollContainer
	_field = menu.get_node(^"ItemId") as LineEdit
	_add = menu.get_node(^"AddItem") as Button
	_remove = menu.get_node(^"RemoveItem") as Button
	_status = menu.get_node(^"Status") as Label
	_add.pressed.connect(func() -> void: add(_field.text))
	_remove.pressed.connect(func() -> void: remove(_field.text))
	_field.text_submitted.connect(func(text: String) -> void: add(text))


## Picks the mode and builds the registry buttons, once.
func setup() -> void:
	if _set_up:
		return
	_set_up = true
	if registry == null and ResourceLoader.exists(ItemRegistry.PATH):
		registry = load(ItemRegistry.PATH) as ItemRegistry
	_registry_mode = registry != null and not registry.items.is_empty()
	if not _registry_mode:
		return
	for node: Control in [_field, _add, _remove]:
		node.visible = false
	_scroll.offset_top = _field.offset_top
	for item: ItemData in registry.items:
		if item != null and not _buttons.has(item.id):
			_buttons[item.id] = DebugLists.add_button(_list, "", toggle.bind(item.id))


func uses_registry() -> bool:
	return _registry_mode


## Whether the typed-id field is in use (fallback mode).
func field_has_focus() -> bool:
	return _field.visible and _field.has_focus()


## Gives the item if it isn't held, takes it if it is.
func toggle(id: StringName) -> void:
	if GameState.has_item(id):
		remove(String(id))
	else:
		add(String(id))


func add(text: String) -> bool:
	var id := _parse_id(text)
	if id == &"":
		return false
	GameState.add_item(id)
	_status.text = "Added %s" % id
	return true


func remove(text: String) -> bool:
	var id := _parse_id(text)
	if id == &"":
		return false
	if not GameState.has_item(id):
		_status.text = "Not held: %s" % id
		return false
	GameState.remove_item(id)
	_status.text = "Removed %s" % id
	return true


## The held item ids, sorted.
func held() -> PackedStringArray:
	return PackedStringArray(GameState.to_save_data()[GameState.KEY_ITEMS])


## Rebuilt at the end of the frame: the change may come from pressing a button the rebuild frees.
func queue_refresh() -> void:
	if not _queued:
		_queued = true
		refresh.call_deferred()


func refresh() -> void:
	_queued = false
	if not is_instance_valid(_menu) or not (_menu as DebugMenu).is_open():
		return
	for child: Node in _list.get_children():
		if not child is Button or not _buttons.values().has(child):
			_list.remove_child(child)
			child.queue_free()
	var items := held()
	if _registry_mode:
		for id: StringName in _buttons:
			_buttons[id].text = (CHECKED if GameState.has_item(id) else UNCHECKED) + String(id)
		for item: String in items:
			if not registry.has(StringName(item)):
				DebugLists.add_button(_list, CHECKED + item + UNREGISTERED, remove.bind(item))
		return
	if items.is_empty():
		DebugLists.add_note(_list, "(none)")
	for item: String in items:
		DebugLists.add_button(_list, "- " + item, remove.bind(item))


## An id: no spaces inside, not empty. Empty StringName (and a status line) if not.
func _parse_id(text: String) -> StringName:
	var id := text.strip_edges()
	if id.is_empty() or id.contains(" ") or id.contains("\t"):
		_status.text = "Type an item id (no spaces)."
		return &""
	return StringName(id)
