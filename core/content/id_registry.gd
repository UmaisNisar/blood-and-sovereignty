class_name IdRegistry
extends Resource
## A list of allowed ids with no data of their own, such as story flags and choice tags (M5 plan D7), so
## the content lint can catch a misspelt id. Read-only at runtime (TDD §5.4).

const FLAGS_PATH := "res://content/story/flag_registry.tres"
const CHOICE_TAGS_PATH := "res://content/story/choice_tag_registry.tres"

@export var ids: Array[StringName] = []


## A listed id. Listing one twice is an authoring error: reported, and the id still counts.
func has(id: StringName) -> bool:
	var count: int = ids.count(id)
	if count > 1:
		push_error("IdRegistry: id '%s' appears %d times%s."
				% [id, count, "" if resource_path.is_empty() else " in " + resource_path])
	return count > 0
