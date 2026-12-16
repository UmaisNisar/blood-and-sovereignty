class_name ConsequenceRegistry
extends Resource
## Every ConsequenceData, looked up by id (TDD §5.3). Read-only at runtime (TDD §5.4). A linear search:
## the list stays in the hundreds, and lookups happen once per choice, not per frame.

const PATH := "res://content/consequences/consequence_registry.tres"

@export var consequences: Array[ConsequenceData] = []


func has(id: StringName) -> bool:
	return find(id) != null


## The consequence with `id`, or null. A second entry with the same id is an authoring error: reported,
## and the first one wins.
func find(id: StringName) -> ConsequenceData:
	var found: ConsequenceData = null
	for consequence: ConsequenceData in consequences:
		if consequence == null or consequence.id != id:
			continue
		if found != null:
			push_error("ConsequenceRegistry: id '%s' appears more than once%s; the first is used."
					% [id, "" if resource_path.is_empty() else " in " + resource_path])
			break
		found = consequence
	return found
