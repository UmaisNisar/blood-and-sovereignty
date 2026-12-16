extends Node
## A stand-in for the NightCycle autoload in tests/m10/roster_*: the Roster reads only the phase and the
## location (turning only at dusk, at the HQ). Dusk at the HQ by default.

var fake_phase: StringName = NightPhase.DUSK
var fake_location: StringName = &"loc_demo_hq"


func get_phase() -> StringName:
	return fake_phase


func get_location() -> StringName:
	return fake_location
