class_name InformantReportData
extends Resource
## What an informant brings back at a dawn (M14 §4G, F5). The highest-priority eligible report not already heard
## (`once`) is given. A report may apply a story consequence (flags only), which is how a report opens a lead or an
## operation on the board. `{who}` is the informant's name. `[PROPOSED]` content.

## `ir_…`, unique in the city content (the roster saves which were heard).
@export var id: StringName
@export var district: StringName
## Only this recruit's (their voice, what they would notice); empty: anyone posted there.
@export var recruit: StringName
@export var conditions: Array[ConditionData] = []
## On the post's family only: the informant is there and sees it.
@export var political_conditions: Array[PoliticalConditionData] = []
## Higher first.
@export var priority: int = 0
## Given once only; false: it can come again (the fallback).
@export var once: bool = true
## Dawns at the post before it can come (1: the first dawn).
@export var min_nights: int = 1
@export_multiline var text: String = ""
## A `csq_…` with story effects only (the city lint), or empty.
@export var consequence: StringName
