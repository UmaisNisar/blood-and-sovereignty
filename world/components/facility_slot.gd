class_name FacilitySlot
extends Interactable
## A fixed facility slot in the HQ (GDD §11.1; M9 plan D10, D14). At dusk, while `facility_id` isn't built,
## the verb is "Build" and using it asks the UI for the build prompt through `EventBus.facility_slot_used`;
## the prompt builds it through Headquarters. Otherwise it is looked at, through `EventBus.inspect_requested`:
## once built, the facility's description; before that, outside dusk, a line saying building waits for dusk.
## Its look is a FacilityVisual beside it.
##
## Reads the phase from `NightCycle.get_phase()` and the facility from `Headquarters`, re-checking the verb on
## `NightCycle.phase_changed` and `Headquarters.changed`. Without either autoload (some unit tests), or without
## a facility id, it reports once and stays disabled. Tests may set `night_cycle` and `headquarters` before
## the node enters the tree.

const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const HeadquartersScript := preload("res://systems/headquarters/headquarters.gd")
const BUILD_VERB := "Build"
const LOOK_VERB := "Inspect"
## Demo text, not canon.
const WAIT_LINE := "An empty space, kept clear. Building here has to wait for dusk."

## The `facility_…` built here (a FacilityRegistry id).
@export var facility_id: StringName

var night_cycle: NightCycleScript = null
var headquarters: HeadquartersScript = null


func _init() -> void:
	verb = LOOK_VERB


func _ready() -> void:
	super()
	if night_cycle == null:
		night_cycle = get_node_or_null(^"/root/NightCycle") as NightCycleScript
	if headquarters == null:
		headquarters = get_node_or_null(^"/root/Headquarters") as HeadquartersScript
	var missing: String = ""
	if facility_id == &"":
		missing = "no facility_id"
	elif night_cycle == null or headquarters == null:
		missing = "no NightCycle or Headquarters"
	if not missing.is_empty():
		push_warning("FacilitySlot '%s': %s; disabled." % [name, missing])
		enabled = false
		return
	night_cycle.phase_changed.connect(_on_state_changed.unbind(1))
	headquarters.changed.connect(_on_state_changed)
	_on_state_changed()


## True when using it now opens the build prompt.
func can_build() -> bool:
	return enabled and night_cycle.get_phase() == NightPhase.DUSK and not headquarters.has_facility(facility_id)


func _on_state_changed() -> void:
	verb = BUILD_VERB if can_build() else LOOK_VERB


func _on_interacted(_actor: Node2D) -> void:
	if can_build():
		EventBus.facility_slot_used.emit(facility_id)
		return
	if not headquarters.has_facility(facility_id):
		EventBus.inspect_requested.emit(PackedStringArray([WAIT_LINE]))
		return
	var facility: FacilityData = headquarters.find_facility(facility_id)
	if facility == null or facility.description.is_empty():
		push_warning("FacilitySlot '%s': facility '%s' has no description to show." % [name, facility_id])
		return
	EventBus.inspect_requested.emit(PackedStringArray([facility.description]))
