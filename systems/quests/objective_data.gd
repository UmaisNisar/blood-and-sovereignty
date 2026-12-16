class_name ObjectiveData
extends Resource
## One objective of a quest (TDD §5.1, §8.2). Completed only by an explicit COMPLETE_OBJECTIVE effect.

## `obj_…`, unique within its quest and stable once saves exist.
@export var id: StringName
## What the journal shows.
@export var description: String = ""
## Optional objectives never block completion.
@export var optional: bool = false
## M14 §4G: the map place (MapPlaceData.id) this objective points at, when the map's own objective_places table has
## no entry for it. Lets lead content carry its place without editing the map data. Empty: none.
@export var map_place: StringName = &""
