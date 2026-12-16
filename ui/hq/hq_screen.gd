class_name HqScreen
extends Control
## What the HQ's three screens share (M9 plan D16): the operations board, the build prompt and the dawn
## report. Each is a menu: it sends `EventBus.menu_opened(id)` on open and `menu_closed(id)` on close, once
## each, so the player's Interactor blocks input with `&"menu_<id>"` and NightCycle holds the clock while it
## is up. It does not pause the tree (as the save menu): the HQ screen timer (TDD §11) counts unpaused time.
## Runs while paused.
##
## Input as the M6 menus (MenuInput): named actions only, one step per press, the press that opened it
## (same frame) ignored, every press of a menu action consumed. `move_left`/`move_right` are reported too.
## Freed while open, it closes properly, so `menu_closed` is still sent once.
##
## Testing seams, read when used: `night_cycle` and `headquarters` are the autoloads unless a test sets a
## Node with the same methods and signals.

## Sent after the screen closed.
signal closed

const LEFT := &"move_left"
const RIGHT := &"move_right"

## Injected by tests. Unset: the `NightCycle` autoload.
var night_cycle: Node = null
## Injected by tests. Unset: the `Headquarters` autoload.
var headquarters: Node = null
## UI sounds (M12): move, confirm, back, open.
var ui_sounds := UiSounds.new(Callable(self, &"_ui_cursor"))

var _keys := MenuInput.new()
var _open: bool = false
## The frame it opened in. The press that opened it arrives in the same frame and is ignored.
var _opened_frame: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _exit_tree() -> void:
	if _open:
		close()


func _input(event: InputEvent) -> void:
	if _keys.track_device(event) and _open:
		_refresh_hint()


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	var action: StringName = _keys.pressed_action(event)
	if action.is_empty():
		for side: StringName in [LEFT, RIGHT]:
			if InputMap.has_action(side) and event.is_action_pressed(side, true):
				action = side
	if action.is_empty():
		return
	get_viewport().set_input_as_handled()
	if _keys.is_repeat(event, action) or Engine.get_process_frames() == _opened_frame:
		return
	ui_sounds.run(action, _on_action)


func is_open() -> bool:
	return _open


## Closes and sends `menu_closed`, then `closed`. Ignored while closed.
func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_on_closing()
	EventBus.menu_closed.emit(_menu_id())
	closed.emit()


## Every non-empty label's text under this screen, top to bottom in tree order (tests, captures).
func get_texts() -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in find_children("*", "Label", true, false):
		var label := node as Label
		if not label.is_queued_for_deletion() and label.is_visible_in_tree() and not label.text.is_empty():
			found.append(label.text)
	return found


# --- For subclasses -----------------------------------------------------------------------------------

## Shows the screen and sends `menu_opened`. Subclasses fill their content first.
func _show_screen() -> void:
	_open = true
	_opened_frame = Engine.get_process_frames()
	_keys.reset()
	visible = true
	_refresh_hint()
	ui_sounds.opened()
	EventBus.menu_opened.emit(_menu_id())


func _menu_id() -> StringName:
	return &""


## A fresh press of ACCEPT, UP, DOWN, BACK, LEFT or RIGHT.
func _on_action(_action: StringName) -> void:
	pass


func _refresh_hint() -> void:
	pass


## What a UI move sound compares (UiSounds): the screen's cursor. Null (the default): it has none, so up
## and down only scroll and are silent.
func _ui_cursor() -> Variant:
	return null


## Runs as the screen closes, before `menu_closed` is sent.
func _on_closing() -> void:
	pass


func _cycle() -> Node:
	return night_cycle if night_cycle != null else get_node_or_null(^"/root/NightCycle")


func _hq() -> Node:
	return headquarters if headquarters != null else get_node_or_null(^"/root/Headquarters")


## A wrapped label of up to `lines` lines at `rect`, clipped with an ellipsis (the confirm box's 15 px rows).
static func wrapped_label(parent: Control, node_name: String, rect: Rect2, color: Color, lines: int) -> Label:
	var made := MenuStyle.label(parent, node_name, rect, color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.max_lines_visible = lines
	made.add_theme_constant_override(&"line_spacing", ConfirmBox.LINE_SPACING)
	return made


## "+12", "-5": a resource change as a signed number.
static func signed(value: int) -> String:
	return "+%d" % value if value > 0 else "%d" % value
