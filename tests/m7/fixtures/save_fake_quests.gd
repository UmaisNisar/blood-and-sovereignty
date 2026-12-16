extends Node
## Stands in for the Quests autoload at /root/Quests, to test SaveManager's rule on its own (M7 plan D5):
## every manager's validate_save_data() is asked before any manager's load_save_data() runs, and a refusal
## changes nothing. It records each call and answers validate_save_data() with `answer`.

## What validate_save_data() returns: "" accepts, text refuses; anything else is a broken check.
var answer: Variant = ""
var validated: Array[Dictionary] = []
var loaded: Array[Dictionary] = []


func validate_save_data(data: Dictionary) -> Variant:
	validated.append(data.duplicate(true))
	return answer


func to_save_data() -> Dictionary:
	return {}


func load_save_data(data: Dictionary) -> void:
	loaded.append(data.duplicate(true))
