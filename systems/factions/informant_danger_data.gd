class_name InformantDangerData
extends Resource
## One thing that endangers an informant at a post (M14 §4G, F5). Never random (Q-21): it holds while its authored
## conditions hold. At the first dawn it holds, the informant is warned (`warning_text`); at a later dawn it still
## holds, they are exposed (`exposure_text`): they come home alive and unhurt (Q-16), and the post is closed to them for
## a few nights. A safehouse in the district shelters them instead (`shelter_text`), and they keep listening. `{who}`
## is the informant's name. Political conditions read only the post's family: the informant is there and sees it.

@export var conditions: Array[ConditionData] = []
@export var political_conditions: Array[PoliticalConditionData] = []
## Before posting, while it holds (Roster.informant_risk).
@export_multiline var risk_text: String = ""
## Dawn: the first warning.
@export_multiline var warning_text: String = ""
## The dossier line while warned and not sheltered.
@export var warned_status: String = ""
## Dawn: exposed, and home.
@export_multiline var exposure_text: String = ""
## Dawn: sheltered by a safehouse in the district (shown once); and the dossier line while sheltered.
@export_multiline var shelter_text: String = ""
@export var sheltered_status: String = ""
