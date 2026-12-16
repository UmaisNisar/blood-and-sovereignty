class_name InformantPostData
extends Resource
## One district a recruit can be sent to listen in (M14 §4G, F5): a standing assignment, never a nightly click. Every
## text is words for the player (no numbers, Q-51); `{who}` becomes the informant's name. `[PROPOSED]` content.

## The map district (`dist_…`, MapDistrictData.id).
@export var district: StringName
## Whose ground it is (Politics.FAMILIES). Each dawn an informant reports from here is an intelligence operation against
## that family (PoliticalEffectData.RECORD_INTEL), so Adrian's intelligence on it is reliable while they report and for
## a few nights after.
@export var family: StringName
## How the post is named in a line ("the Lowtown quay").
@export var place_name: String = ""
## What the assignment is for, in a sentence (the dossier).
@export_multiline var purpose: String = ""
## All must hold for the post to be offered (empty: always). Slice posts include `flag_slice_active`.
@export var open_conditions: Array[ConditionData] = []
## Why it can't be chosen while `open_conditions` don't hold.
@export var closed_text: String = ""
## The recruit roles (RecruitData.role) suited to it; empty: anyone.
@export var suited_roles: Array[StringName] = []
@export var unsuited_text: String = ""
## The risk in words before posting while no danger holds; per recruit (recruit id → text) where written.
@export_multiline var risk_text: String = ""
@export var recruit_risk: Dictionary[StringName, String] = {}
## What can go wrong, first match wins. Its warning comes a dawn before any exposure (warn first, as betrayal's W3).
@export var dangers: Array[InformantDangerData] = []
## The dossier line while posted and safe: before the first dawn, and after it.
@export var listening_text: String = ""
@export var reporting_text: String = ""
## The dossier line after an exposure, while the post is closed to them.
@export var exposed_status: String = ""
## informant_problem() while the post is closed to them after an exposure.
@export var cooldown_text: String = ""
