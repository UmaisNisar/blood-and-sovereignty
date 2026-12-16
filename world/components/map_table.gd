class_name MapTable
extends Interactable
## The HQ's chart table (M11 plan F10; M14 plan E8; GDD §1A.5 "an in-world map table covered in notes",
## §12.4.8). Using it asks the UI for the map of Gravenholm through `EventBus.map_requested`; the map screen
## (ui/map/map_screen.gd) shows the districts, places and missions as Adrian knows them, and opens the family
## reports (the M11 politics screen, ui/hq/politics_screen.gd) on `interact`. Words only. The verb is always
## "Study". Not the Map room's FacilityVisual, which is a facility and only appears once built.

const VERB := "Study"


func _init() -> void:
	verb = VERB


func _on_interacted(_actor: Node2D) -> void:
	EventBus.map_requested.emit()
