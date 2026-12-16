class_name FacilityRegistry
extends Resource
## Every FacilityData, looked up by id (TDD §5.3).

const PATH := "res://content/facilities/facility_registry.tres"

@export var facilities: Array[FacilityData] = []


func has(id: StringName) -> bool:
	return find(id) != null


## The facility with `id`, or null. The first match wins; the content lint rejects duplicates.
func find(id: StringName) -> FacilityData:
	for facility: FacilityData in facilities:
		if facility != null and facility.id == id:
			return facility
	return null
