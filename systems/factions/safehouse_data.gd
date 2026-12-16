class_name SafehouseData
extends Resource
## A place Adrian holds as a safehouse (M14 §4G, F5): real value, never a map pin. Held while its story conditions hold
## (nothing saved of its own). What it gives is wired where it acts: an informant in its district is sheltered instead
## of exposed (InformantDangerData); operations on the board need it (content/operations); its door opens a
## conversation (tools/world/layers/city_layer.gd). `[PROPOSED]` content.

## The map place (`place_…`, MapPlaceData.id).
@export var place: StringName
@export var district: StringName
@export var conditions: Array[ConditionData] = []
## What it gives, in a line (the map's info panel may show it).
@export_multiline var note: String = ""
