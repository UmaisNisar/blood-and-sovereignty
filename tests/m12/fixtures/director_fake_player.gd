extends Node2D
## A stand-in for Adrian (M12): the AudioDirector reads only `get_state()` and `max_speed`.

var state: Player.State = Player.State.IDLE
var max_speed: float = 56.0


func get_state() -> Player.State:
	return state
