class_name RosterStation
extends Interactable
## The HQ's roster station (GDD §10.2, M10 plan §3). Using it asks the UI for the roster panel through
## `EventBus.roster_requested`; the panel (ui/hq/roster_panel.gd) shows the recruits and offers recruiting and
## turning, which only the recruitment flow carries out. The verb is always "Roster": the panel says itself
## when an action has to wait for dusk.

const VERB := "Roster"


func _init() -> void:
	verb = VERB


func _on_interacted(_actor: Node2D) -> void:
	EventBus.roster_requested.emit()
