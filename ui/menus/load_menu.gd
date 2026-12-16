class_name LoadMenu
extends SlotMenu
## The load menu (M6 plan D7), opened from the pause menu: the autosave first, then slots 1–3. Rows that
## have a save to load (READY, or BACKUP, which says so) can be chosen; EMPTY, DAMAGED and TOO_NEW rows
## can't, and choosing one only says so on the message line.
##
## Choosing a loadable row unpauses the tree (the fade and the arrival must run) and asks SaveManager to
## load it. If the load starts, the menu closes with `closed(true)`, and the pause menu closes too. If it
## is refused, the tree goes back to how it was (paused under the pause menu) and the menu stays open with
## the reason in words. Either way no game frame passes unpaused while the menu is up.

const MENU_ID := &"load"


func _menu_id() -> StringName:
	return MENU_ID


func _slots() -> Array[int]:
	var slots: Array[int] = [SaveManager.AUTOSAVE_SLOT]
	slots.append_array(SaveManager.MANUAL_SLOTS)
	return slots


func _title_text() -> String:
	return tr("Load")


func _choose(index: int) -> void:
	var summary: SaveSlotSummary = _summaries[index]
	if not SlotRow.can_load(summary.status):
		_message.text = tr("That slot can't be loaded.")
		return
	var saves: Node = _saves()
	var tree: SceneTree = get_tree()
	var was_paused: bool = tree.paused
	tree.paused = false
	var error: Error = saves.call(&"load_slot", summary.slot) if saves != null else ERR_UNAVAILABLE
	if error == OK:
		close(true)
		return
	tree.paused = was_paused
	refresh_rows()
	_message.text = "%s %s" % [tr("Couldn't load."), error_text(error, false)]
