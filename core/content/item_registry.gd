class_name ItemRegistry
extends Resource
## Every ItemData, looked up by id (TDD §5.3).

const PATH := "res://content/items/item_registry.tres"

@export var items: Array[ItemData] = []


func has(id: StringName) -> bool:
	return find(id) != null


## The item with `id`, or null. The first match wins; the content lint rejects duplicates.
func find(id: StringName) -> ItemData:
	for item: ItemData in items:
		if item != null and item.id == id:
			return item
	return null
