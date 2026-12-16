class_name MapPlaceData
extends Resource
## One place on the Gravenholm map (M14 plan E8): a known building, a game location or a mission destination.
## Authored content, read-only at run time. Shown only once Adrian knows it (MapKnowledge.is_place_known).

## `place_…`, unique in the map.
@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
## The MapDistrictData id it stands in.
@export var district: StringName = &""
## In map pixels, inside its district (on the mask): where the keyboard cursor stops on it.
@export var position: Vector2 = Vector2.ZERO
## The building or stretch of quay it is, in map pixels, for a place the plate draws as an ordinary building: inked
## once visited, dotted while only heard of. Empty: a small mark round `position` (or nothing, when `drawn`).
@export var footprint: Rect2 = Rect2()
## The game location it is (LocationRegistry id), or empty. Visiting it sets `flag_visited_<location_id>`, which
## makes it known and marks it visited.
@export var location_id: StringName = &""
## A story flag after which Adrian knows of it; empty: always known.
@export var known_flag: StringName = &""
## The plate already singles it out (a landmark inked in plan): no mark over it, unless a mission rings it.
@export var drawn: bool = false
## Adrian's home (the HQ): its footprint in candle colour.
@export var home: bool = false
