class_name DawnNoticeData
extends Resource
## M14 QA (S3, F5): a one-time line in the dawn report's "The town" for something Adrian did during the night that
## otherwise shows nothing at dawn (a lead's or a night event's outcome). Given at the first dawn its story conditions
## hold, then never again (Factions saves the ids told). Conditions are Adrian's own doings (their flags), so nothing is
## told that he doesn't know. Words only (Q-51). `[PROPOSED]` content.

## `dn_…`, unique in the city content.
@export var id: StringName
@export var conditions: Array[ConditionData] = []
@export_multiline var text: String = ""
