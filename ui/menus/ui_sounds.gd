class_name UiSounds
extends RefCounted
## The menus' UI sounds (M12 plan G1): one helper, so every menu sounds alike and adds a line or two, not a
## system. It only plays ids (AudioIds.UI_MOVE, UI_CONFIRM, UI_BACK, UI_OPEN) through the Audio autoload's
## `play_sfx`; it never changes what a menu does.
## - **Move** when the cursor really changed. A press at the edge of a list, or one that only scrolls, is
##   silent: `run` compares the menu's cursor (its `cursor` Callable, any comparable Variant) before and after.
## - **Confirm** on a fresh press of `interact`, **back** on `cancel`/`pause`, **open** when a screen opens.
## - **One UI sound per frame; the first wins.** Choosing an entry that opens another screen plays confirm,
##   not confirm and open together.
##
## Testing seam: `audio` is the `Audio` autoload unless a test sets a Node with `play_sfx(id)`.

## Injected by tests. Unset: the `Audio` autoload.
var audio: Node = null
## Returns the menu's cursor: what `run` compares to decide whether a press moved it. Unset: never a move.
var cursor: Callable = Callable()

## The process frame the last UI sound played in (any menu).
static var _last_frame: int = -1


func _init(cursor_reader: Callable = Callable()) -> void:
	cursor = cursor_reader


func opened() -> void:
	_play(AudioIds.UI_OPEN)


func moved() -> void:
	_play(AudioIds.UI_MOVE)


func confirmed() -> void:
	_play(AudioIds.UI_CONFIRM)


func backed() -> void:
	_play(AudioIds.UI_BACK)


## Runs `handler(action)` for a fresh press of a menu action and plays its sound: confirm for ACCEPT and back
## for BACK (before the handler, so a screen it opens stays quiet), move for any other action that changed
## the cursor (after it).
func run(action: StringName, handler: Callable) -> void:
	var before: Variant = _cursor()
	if action == MenuInput.ACCEPT:
		confirmed()
	elif action == MenuInput.BACK:
		backed()
	handler.call(action)
	if action != MenuInput.ACCEPT and action != MenuInput.BACK and before != _cursor():
		moved()


func _cursor() -> Variant:
	return cursor.call() if cursor.is_valid() else null


func _play(id: StringName) -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _last_frame:
		return
	var target: Node = audio
	if target == null:
		var tree := Engine.get_main_loop() as SceneTree
		target = tree.root.get_node_or_null(^"Audio") if tree != null else null
	if target == null:
		return
	_last_frame = frame
	target.call(&"play_sfx", id)
