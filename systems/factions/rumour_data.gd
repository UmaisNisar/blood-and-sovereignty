class_name RumourData
extends Resource
## One rumour line for the dawn report (GDD §12.6 "Rumours"): how reputation and Civilian Harm reach the
## player without a meter. The highest-priority eligible rumour not shown within its cooldown is shown.

## `rm_…`.
@export var id: StringName
@export var political_conditions: Array[PoliticalConditionData] = []
@export var conditions: Array[ConditionData] = []
## Higher first.
@export var priority: int = 0
## Dawns before it can show again.
@export var cooldown_nights: int = 3
@export_multiline var text: String = ""
## M14 §4G (lead, for F4's leads): a story consequence (`csq_…`, story effects only) applied when this rumour is shown
## for the first time ever (PoliticsDawn), or empty. Never again: not when it shows again after its cooldown, not on a
## load, not when the report is reopened (the report only shows lines; the dawn applies). How a rumour starts a lead.
@export var consequence: StringName
## M14 §4G: the first night whose dawn may show it (0: any). Nights only, never dates (Q-18).
@export var min_night: int = 0
