class_name CharacterRegistry
extends Resource
## Every CharacterData, looked up by id (TDD §5.3). Read-only at runtime (TDD §5.4). A linear search:
## the list stays small, and lookups happen when a conversation or a location starts, not per frame.

const PATH := "res://content/characters/character_registry.tres"

@export var characters: Array[CharacterData] = []


func has(id: StringName) -> bool:
	return find(id) != null


## The character with `id`, or null. A second entry with the same id is an authoring error: reported,
## and the first one wins.
func find(id: StringName) -> CharacterData:
	var found: CharacterData = null
	for character: CharacterData in characters:
		if character == null or character.id != id:
			continue
		if found != null:
			push_error("CharacterRegistry: id '%s' appears more than once%s; the first is used."
					% [id, "" if resource_path.is_empty() else " in " + resource_path])
			break
		found = character
	return found
