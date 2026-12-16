class_name LocationRegistry
extends Resource
## Maps location ids to scene paths (TDD §4.2, §5.3): an explicit list, because scanning folders breaks
## in exported builds.

## `loc_…` id → `res://` path of the location scene.
@export var scenes: Dictionary[StringName, String] = {}
## `loc_…` id → the player-facing name, translated with tr() where shown (M6: save slots name their place).
@export var names: Dictionary[StringName, String] = {}


func has_location(location_id: StringName) -> bool:
	return scenes.has(location_id)


## The scene path for `location_id`, or "" when it is not registered.
func scene_path(location_id: StringName) -> String:
	return scenes.get(location_id, "")


## The untranslated display name for `location_id`, or the id itself when it has none.
func display_name(location_id: StringName) -> String:
	return names.get(location_id, String(location_id))
