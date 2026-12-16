class_name HintRegistry
extends Resource
## Every HintData (M14 plan E4), looked up by id. Content, read-only at runtime.

const PATH := "res://content/hints/hint_registry.tres"

@export var hints: Array[HintData] = []


## The hint with `id`, or null. The first match wins; the hint lint rejects duplicates.
func find(id: StringName) -> HintData:
	for hint: HintData in hints:
		if hint != null and hint.id == id:
			return hint
	return null


## The EVENT hints for `event`, in registry order.
func for_event(event: StringName) -> Array[HintData]:
	var found: Array[HintData] = []
	for hint: HintData in hints:
		if hint != null and hint.trigger == HintData.Trigger.EVENT and hint.event == event:
			found.append(hint)
	return found
