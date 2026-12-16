class_name FacilityData
extends Resource
## One HQ facility (GDD §11.1, TDD §5.1; M9 plan D10): a fixed slot in the HQ that changes appearance when
## built, and one mechanical effect. Authored content, read-only at run time. M9 builds one (the Map room).

## `facility_…`, unique in the facility registry.
@export var id: StringName
@export var display_name: String = ""
## What building it does, in words, for the build prompt.
@export_multiline var description: String = ""
## Money it costs to build (above 0).
@export var cost: int = 1
## Added to every assignment's score while built (OperationResolver's `intel`): the Map room's "better
## intel" (GDD §11.1).
@export var intel_bonus: int = 0
