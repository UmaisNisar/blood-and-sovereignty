class_name DistrictChangeData
extends Resource
## How a district reads after a dawn (M14 §4G, F5; GDD §12.4.6 "lost territory", §12.4.8): chosen at each dawn by
## Factions (the highest priority whose conditions hold) and kept until a later dawn chooses another, so a district
## never changes in the middle of a night. The map reads `holder` and `note` (Factions.district_holder,
## district_note); the dawn report's "The town" gives `report_text` when it is newly chosen.
##
## Knowledge (Q-51): story conditions are what Adrian did, saw or was told. A change with political conditions must also
## require reliable or better intelligence on that family (an INTEL_TIER_IN condition; the city lint), so a district
## never shows what Adrian hasn't learned. `[PROPOSED]` content.

## `dc_…`, unique in the city content (Factions saves the chosen ids).
@export var id: StringName
@export var district: StringName
@export var priority: int = 0
@export var conditions: Array[ConditionData] = []
@export var political_conditions: Array[PoliticalConditionData] = []
## The family that holds the district now (Politics.FAMILIES), or empty: the map's authored holder stands.
@export var holder: StringName
## The map's line on how the district has changed.
@export_multiline var note: String = ""
## The dawn report's line when this becomes the district's state; empty for none.
@export_multiline var report_text: String = ""
