class_name OperationResult
extends RefCounted
## How an operation ended (GDD §12.2, TDD §8.3; M9 plan D7): success, partial success or failure. Saved as
## strings. Fail forward (Q-21): every result has authored consequences, and none is a dead end.

const SUCCESS := &"success"
const PARTIAL := &"partial"
const FAILURE := &"failure"

const ALL: Array[StringName] = [SUCCESS, PARTIAL, FAILURE]


static func is_valid(value: StringName) -> bool:
	return value in ALL
