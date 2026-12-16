class_name KeyFigureData
extends Resource
## One key figure (GDD §12.5, Q-45; TDD §5.1). M11 has one **greybox, non-canon test figure**; the eight real
## figures' identities stay open (Q-50). No bespoke mechanics: approaches are operations.

## `kf_…`.
@export var id: StringName
## Politics.FAMILIES.
@export var family: StringName
## How the player reads them, with no name ("the test lieutenant").
@export var title: String = ""
## Politics.ATTRIBUTES → how much the figure holds up (1–2). Killing them takes it away, plus Stability −1.
@export var supports: Dictionary[StringName, int] = {}
## Nights before a replacement takes the post (GDD: about 3–5).
@export var replacement_delay_nights: int = 3
## Shown only with excellent intelligence on the family (GDD §12.4.8).
@export_multiline var vulnerability_text: String = ""
## The operations (`op_…`) that approach them, at least 3 (Q-45).
@export var approaches: Array[StringName] = []
