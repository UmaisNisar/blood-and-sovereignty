class_name SavePoint
extends Interactable
## A checkpoint (TDD §6.2, M6 plan D6): using it autosaves, then opens the save menu through
## `EventBus.save_point_used`, passing the autosave's result. A load puts the player at `spawn_id` in this location. M6's stand-in until the
## HQ (M9) and chapter starts (M14) become the real checkpoints; they will call SaveManager the same way.
##
## The checkpoint is the enclosing Location's `location_id` and `spawn_id`. Without either, or when the
## location has no such spawn point, it is a content error: it warns and does nothing, since a save there
## could never be loaded. A failed autosave still opens the menu: `save_point_used` carries the error
## (`autosave_error`, OK on success) so the menu can tell the player, and the manual slots stay on offer.
## An autosave that returns something other than an Error counts as FAILED.

## The SpawnPoint (in the same location) a load of this checkpoint arrives at.
@export var spawn_id: StringName

## Saves the checkpoint: `func(location_id: StringName, spawn_id: StringName) -> Error`. Unset means
## `SaveManager.autosave`. Tests supply a double.
var autosave_call: Callable = Callable()


func _init() -> void:
	verb = "Rest"


func _on_interacted(_actor: Node2D) -> void:
	var location := find_location()
	if location == null:
		push_warning("SavePoint '%s' is not inside a Location; nothing saved." % name)
		return
	if spawn_id == &"":
		push_warning("SavePoint '%s' (%s) has no spawn_id; nothing saved." % [name, location.location_id])
		return
	if location.get_spawn(spawn_id) == null:
		push_warning("SavePoint '%s': location %s has no spawn point '%s'; nothing saved."
				% [name, location.location_id, spawn_id])
		return
	var save: Callable = autosave_call if autosave_call.is_valid() else SaveManager.autosave
	var result: Variant = save.call(location.location_id, spawn_id)
	var error: Error = FAILED
	if result is int:
		error = result
	EventBus.save_point_used.emit(location.location_id, spawn_id, error)


## The nearest Location ancestor, or null.
func find_location() -> Location:
	var node := get_parent()
	while node != null and not node is Location:
		node = node.get_parent()
	return node as Location
