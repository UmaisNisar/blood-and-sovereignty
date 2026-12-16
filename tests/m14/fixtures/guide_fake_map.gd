extends Control
## A stand-in for agent M's map control (GravenholmMap's host contract): records `open_for` and `handle_action`.
## It takes the four directions and nothing else, like the real one.

var calls: Array[String] = []


func open_for(context: StringName) -> void:
	calls.append("open_for %s" % context)


func handle_action(action: StringName) -> bool:
	calls.append("handle %s" % action)
	return action in [&"move_up", &"move_down", &"move_left", &"move_right"]
