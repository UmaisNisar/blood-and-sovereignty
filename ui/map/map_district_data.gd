class_name MapDistrictData
extends Resource
## One district of the Gravenholm map (M14 plan E8; Narrative Bible §1 `[PROPOSED]` districts). Authored content,
## read-only at run time (TDD §5.4). Which family holds it is **authored data**, never shown as such: the map shows
## it only as Adrian knows it (MapKnowledge: confirmed, rumoured or unknown).

## `dist_…`, unique in the map.
@export var id: StringName
@export var display_name: String = ""
## The district's character in a plain sentence or two (the info panel).
@export_multiline var description: String = ""
## The boundary, in map pixels, for data without a mask (tests' greybox); the real map's boundaries are its mask.
@export var polygon: PackedVector2Array = PackedVector2Array()
## Its colour in MapData.mask (a lookup key, never shown).
@export var mask_colour: Color = Color.TRANSPARENT
## Where its name is lettered (centred) and the keyboard cursor stops on it, in map pixels; its seal sits to the
## left of the name.
@export var anchor: Vector2 = Vector2.ZERO
## The family whose territory it is (Politics.FAMILIES), or empty when none is authored.
@export var family: StringName = &""
## Contested ground: the family has a hand in it rather than holding it (Old Town).
@export var contested: bool = false
## Street rumour already puts the family here from the start (at limited intelligence it reads "rumoured"
## rather than "unknown").
@export var rumoured: bool = false
## A story flag after which the rumour has reached Adrian (empty: only `rumoured` counts).
@export var rumour_flag: StringName = &""
## A story flag after which Adrian has seen it for himself: confirmed whatever the intelligence tier.
@export var confirm_flag: StringName = &""
