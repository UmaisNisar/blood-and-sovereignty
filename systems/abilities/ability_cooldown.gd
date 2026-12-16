class_name AbilityCooldown
extends RefCounted
## A pure countdown for a cooldown (M8 plan D5, D6): Blood Veil (M14) holds one (Blood Bolt did until M14 §4C) and tick it
## with physics time, so it is deterministic and tested headless.

var seconds: float = 0.0

var _left: float = 0.0


func _init(cooldown_seconds: float = 0.0) -> void:
	seconds = cooldown_seconds


## Starts the full cooldown.
func start() -> void:
	_left = maxf(0.0, seconds)


func tick(delta: float) -> void:
	_left = maxf(0.0, _left - delta)


func is_ready() -> bool:
	return _left <= 0.0


func remaining() -> float:
	return _left


func clear() -> void:
	_left = 0.0
