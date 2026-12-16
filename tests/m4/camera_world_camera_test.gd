extends GdUnitTestSuite
## WorldCamera, the node: update order against a target that moves in _physics_process, snapping and
## bounds (TDD §2.2; M4 plan D7).


## Moves right by a non-whole step every physics tick, like the player's move_and_slide.
class Mover:
	extends Node2D

	func _physics_process(_delta: float) -> void:
		position.x += 1.07


func _rig() -> Array[Node2D]:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var camera: WorldCamera = WorldCamera.new()
	root.add_child(camera)  # added first, so tree order alone would run the camera before the mover
	var mover: Mover = Mover.new()
	mover.position = Vector2(100.0, 50.0)
	root.add_child(mover)
	return [camera, mover]


func test_built_in_smoothing_is_off() -> void:
	var rig: Array[Node2D] = _rig()
	var camera: WorldCamera = rig[0] as WorldCamera
	assert_bool(camera.position_smoothing_enabled).is_false()
	assert_float(camera.smoothing_speed).is_equal(5.0)


## The camera must read the target after the target's own physics step in the same tick. With the lag
## removed (speed high enough that s reaches the target every tick) the camera then sits exactly on
## px(target) after every tick; reading before the move would leave it one tick behind.
func test_reads_the_target_after_it_moves_in_the_same_tick() -> void:
	var rig: Array[Node2D] = _rig()
	var camera: WorldCamera = rig[0] as WorldCamera
	var mover: Node2D = rig[1]
	camera.smoothing_speed = 60.0  # the setting's maximum; min(1, 60 * 1/60) = 1: no lag
	camera.follow(mover)
	camera.snap_to_target()
	for tick: int in 30:
		await get_tree().physics_frame
		assert_vector(camera.global_position).override_failure_message("tick %d: camera %s, target %s" % [
				tick, camera.global_position, mover.global_position]).is_equal(PixelCamera.px(mover.global_position))


func test_snap_and_bounds() -> void:
	var rig: Array[Node2D] = _rig()
	var camera: WorldCamera = rig[0] as WorldCamera
	var mover: Node2D = rig[1]
	mover.set_physics_process(false)
	mover.global_position = Vector2(30.4, 20.5)
	camera.follow(mover)
	var view: Vector2 = camera.get_viewport_rect().size
	camera.set_bounds(Rect2i(0, 0, 2000, 1000))
	camera.snap_to_target()
	assert_vector(camera.global_position).is_equal((view * 0.5).floor())  # pinned in the top-left corner
	camera.set_bounds(Rect2i())
	camera.snap_to_target()
	assert_vector(camera.global_position).is_equal(Vector2(30.0, 21.0))
