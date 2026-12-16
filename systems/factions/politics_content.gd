class_name PoliticsContent
extends Resource
## Everything the family simulation reads (TDD §5.3 explicit registries; M11 plan F2), in one resource so pure
## rules and the balance run take it as one argument.

const PATH := "res://content/factions/politics_content.tres"

@export var families: Array[FamilyData] = []
## Politics.pair_key(a, b) → Politics.RELATIONS: the GDD §12.4.2 starting states, all six pairs.
@export var start_relations: Dictionary[String, StringName] = {}
@export var figures: Array[KeyFigureData] = []
@export var events: Array[FamilyEventData] = []
@export var rumours: Array[RumourData] = []
@export var phrases: Array[AssessmentPhraseData] = []


func find_family(id: StringName) -> FamilyData:
	for family: FamilyData in families:
		if family != null and family.id == id:
			return family
	return null


func find_figure(id: StringName) -> KeyFigureData:
	for figure: KeyFigureData in figures:
		if figure != null and figure.id == id:
			return figure
	return null


func find_event(id: StringName) -> FamilyEventData:
	for event: FamilyEventData in events:
		if event != null and event.id == id:
			return event
	return null


## The family's name, or its id when there is none.
func family_name(id: StringName) -> String:
	var family := find_family(id)
	return family.display_name if family != null and not family.display_name.is_empty() else String(id)
