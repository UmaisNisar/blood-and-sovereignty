class_name OperationsBoardStation
extends Interactable
## The HQ's operations board (GDD §12.1, TDD §8.3; M9 plan D5, D14, D16). Using it asks the UI for the board
## screen through `EventBus.operations_board_requested`; the screen (ui/hq/) plans tonight, or only shows it
## outside dusk. The verb says which: "Plan" at dusk, "Look" otherwise, following `NightCycle.phase_changed`.
##
## Without the NightCycle autoload (some unit tests) it reports once and stays disabled. Tests may set
## `night_cycle` before the node enters the tree.

const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const PLAN_VERB := "Plan"
const LOOK_VERB := "Look"

## The `NightCycle` autoload, found on entering the tree unless a test set it first.
var night_cycle: NightCycleScript = null


func _init() -> void:
	verb = LOOK_VERB


func _ready() -> void:
	super()
	if night_cycle == null:
		night_cycle = get_node_or_null(^"/root/NightCycle") as NightCycleScript
	if night_cycle == null:
		push_warning("OperationsBoardStation '%s': there is no NightCycle; disabled." % name)
		enabled = false
		return
	night_cycle.phase_changed.connect(_on_phase_changed)
	_on_phase_changed(night_cycle.get_phase())


func _on_phase_changed(phase: StringName) -> void:
	verb = PLAN_VERB if phase == NightPhase.DUSK else LOOK_VERB


func _on_interacted(_actor: Node2D) -> void:
	EventBus.operations_board_requested.emit()
