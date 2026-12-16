class_name HqBed
extends Interactable
## Where Adrian ends the night (M9 plan D4): vampires sleep through the day (Q-09), so sleeping here hands
## the night to dawn. Verb "Sleep", usable only during the night phase; using it calls `NightCycle.end_night()`,
## which runs dawn (it refuses, changing nothing, away from the HQ). The bed's look is greybox shapes the demo
## builder places beside it.
##
## Without the NightCycle autoload (some unit tests) it reports once and stays disabled. Tests may set
## `night_cycle` before the node enters the tree.

const NightCycleScript := preload("res://systems/operations/night_cycle.gd")

var night_cycle: NightCycleScript = null


func _init() -> void:
	verb = "Sleep"


func _ready() -> void:
	super()
	if night_cycle == null:
		night_cycle = get_node_or_null(^"/root/NightCycle") as NightCycleScript
	if night_cycle == null:
		push_warning("HqBed '%s': there is no NightCycle; disabled." % name)
		enabled = false


func can_interact() -> bool:
	return super() and night_cycle != null and night_cycle.get_phase() == NightPhase.NIGHT


func _on_interacted(_actor: Node2D) -> void:
	night_cycle.end_night()
