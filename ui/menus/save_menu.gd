class_name SaveMenu
extends SlotMenu
## The save menu (M6 plan D6, D7): opens when the player uses a save point (`EventBus.save_point_used`) and
## lists slots 1–3 (the autosave is written by the save point itself). Choosing a slot that holds anything
## (a save, a backup, a damaged or a newer file) asks to confirm the overwrite first; an empty slot saves at
## once. It saves at the save point's checkpoint, says "Saved." or "Couldn't save." with the reason, and
## redraws the rows. `cancel` (or `pause`) closes it.
##
## It doesn't pause the tree: the player's Interactor blocks the player's input with `&"menu_save"` while
## it is open, as for dialogue. If the autosave the save point made just before failed, the menu opens
## saying so on its message line.
##
## The overwrite question is drawn over the panel, which stays where it is and only dims (MenuStyle.dim):
## nothing moves or resizes (QA S4). It may cover rows; the question names the slot and what it holds.

const MENU_ID := &"save"

var _location_id: StringName = &""
var _spawn_id: StringName = &""
## The slot waiting for the overwrite confirmation, or -1.
var _pending_slot: int = -1

@onready var _confirm: ConfirmBox = $Confirm


func _ready() -> void:
	super()
	EventBus.save_point_used.connect(open_at)


## Opens the menu for the checkpoint at `location_id`/`spawn_id` (EventBus.save_point_used).
## `autosave_error` is the save point's autosave result; anything but OK is shown in words. Ignored while
## already open.
func open_at(location_id: StringName, spawn_id: StringName, autosave_error: Error = OK) -> void:
	if _open:
		return
	_location_id = location_id
	_spawn_id = spawn_id
	open()
	if autosave_error != OK:
		_message.text = "%s %s" % [tr("Autosave failed."), error_text(autosave_error, true)]


func is_confirming() -> bool:
	return _confirm.is_asking()


func get_confirm() -> ConfirmBox:
	return _confirm


func _menu_id() -> StringName:
	return MENU_ID


func _slots() -> Array[int]:
	var slots: Array[int] = []
	slots.append_array(SaveManager.MANUAL_SLOTS)
	return slots


func _title_text() -> String:
	return tr("Save")


func _choose(index: int) -> void:
	var summary: SaveSlotSummary = _summaries[index]
	if summary.status == SaveSlotSummary.Status.EMPTY:
		_save(summary.slot)
		return
	_pending_slot = summary.slot
	_message.text = ""
	MenuStyle.dim(_box, true)
	var question: String = tr("Overwrite %s?") % slot_name(summary.slot)
	_confirm.ask("%s\n%s" % [question, _rows[index].describe()], tr("Overwrite"), tr("Cancel"),
			_keys.hint(tr("Choose"), tr("Back")))


func _on_action(action: StringName) -> void:
	if not _confirm.is_asking():
		super(action)
		return
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_confirm.move(-1 if action == MenuInput.UP else 1)
		MenuInput.ACCEPT:
			var slot: int = _pending_slot
			var confirmed: bool = _confirm.is_confirm_selected()
			_end_confirm()
			if confirmed:
				_save(slot)
		MenuInput.BACK:
			_end_confirm()


## The row, and the overwrite question's choice while it asks.
func _ui_cursor() -> Variant:
	return [_selected, _confirm.is_asking(), _confirm.get_selected()]


func _on_closing() -> void:
	_end_confirm()
	_location_id = &""
	_spawn_id = &""


func _refresh_hint() -> void:
	super()
	if _confirm != null and _confirm.is_asking():
		_confirm.set_hint(_hint.text)


func _end_confirm() -> void:
	_pending_slot = -1
	_confirm.dismiss()
	MenuStyle.dim(_box, false)


func _save(slot: int) -> void:
	var saves: Node = _saves()
	var error: Error = ERR_UNAVAILABLE
	if saves != null:
		error = saves.call(&"save_checkpoint", slot, _location_id, _spawn_id)
	refresh_rows()
	if error == OK:
		_message.text = tr("Saved.")
	else:
		_message.text = "%s %s" % [tr("Couldn't save."), error_text(error, true)]
