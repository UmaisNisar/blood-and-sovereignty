class_name FamilyEventData
extends Resource
## One authored family event (GDD §12.4.5; TDD §5.1). At dawn FamilyTurn picks at most
## Politics.MAX_EVENTS_PER_DAWN whose conditions hold, by priority, deterministically (no randomness).

## `fe_…`.
@export var id: StringName
## Politics.FAMILIES, or &"" for a shared event (it never counts as one family's event).
@export var family: StringName
## Politics.CATEGORIES.
@export var category: StringName
## Higher first.
@export var priority: int = 0
## Story conditions (flags, choices, quests…), all must hold.
@export var conditions: Array[ConditionData] = []
## Political conditions, all must hold.
@export var political_conditions: Array[PoliticalConditionData] = []
## Applied directly during the family turn.
@export var effects: Array[PoliticalEffectData] = []
## Optional `csq_…` with story effects only (flags that open opportunities); the lint forbids political parts.
@export var consequence: StringName
## Dawns before it can fire again; 0 = once only.
@export var cooldown_nights: int = 0
## Allowed while its family is in a succession crisis (its normal events are suspended).
@export var during_succession: bool = false
## The dawn report's line, in words, no numbers.
@export_multiline var report_text: String = ""
