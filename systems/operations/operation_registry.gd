class_name OperationRegistry
extends Resource
## Every OperationData, looked up by id (TDD §5.3). The order here is the board's order.

const PATH := "res://content/operations/operation_registry.tres"

@export var operations: Array[OperationData] = []


func has(id: StringName) -> bool:
	return find(id) != null


## The operation with `id`, or null. The first match wins; the content lint rejects duplicates.
func find(id: StringName) -> OperationData:
	for operation: OperationData in operations:
		if operation != null and operation.id == id:
			return operation
	return null
