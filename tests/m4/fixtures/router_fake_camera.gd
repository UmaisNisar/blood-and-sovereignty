extends WorldCamera
## Test double for SceneRouter's tests: records what the router asks of the camera, in order, and moves
## nothing, so the tests don't depend on the camera workstream's behaviour.

var calls: PackedStringArray = []
var last_bounds: Rect2i = Rect2i()
var last_target: Node2D = null


func follow(target: Node2D) -> void:
	calls.append("follow")
	last_target = target


func set_bounds(bounds: Rect2i) -> void:
	calls.append("set_bounds")
	last_bounds = bounds


func snap_to_target() -> void:
	calls.append("snap_to_target")
