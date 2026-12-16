class_name FamilyData
extends Resource
## One of the four families (Narrative Bible §3; GDD §12.4.1). Authored, read-only at run time; the political
## state lives in Factions. The starting values are GDD §12.4.1's proposed profiles.

## Politics.FAMILIES.
@export var id: StringName
## The family's name as the player reads it ("House Draven").
@export var display_name: String = ""
## Politics.ATTRIBUTES → 0–5. Every attribute is listed (the lint checks).
@export var start_attributes: Dictionary[StringName, int] = {}
