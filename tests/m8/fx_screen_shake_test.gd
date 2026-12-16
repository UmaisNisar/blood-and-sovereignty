extends GdUnitTestSuite
## Screen shake (Art Bible §8.3; M8 plan D15; TDD §2.2): ScreenShake's offsets are whole pixels, decay to
## exactly (0, 0) and never stack; WorldCamera adds them after the pixel snap, stays on whole pixels and
## inside the bounds, and with shake idle or off its output is exactly PixelCamera's (the M4 maths).

const DT: float = 1.0 / 60.0
const TICK: float = 1.0 / 60.0


## Moves right by a non-whole step every physics tick, like the player's move_and_slide (as tests/m4).
class Mover:
	extends Node2D

	func _physics_process(_delta: float) -> void:
		position.x += 1.07


func _is_whole(v: Vector2) -> bool:
	return v == v.floor()


# --- ScreenShake ----------------------------------------------------------------------------------------

func test_a_shake_is_whole_pixels_and_decays_to_exactly_zero() -> void:
	var shake := ScreenShake.new()
	shake.start(2, 0.2)
	var amplitudes: Array[int] = []
	for i: int in 30:
		var offset := shake.advance(TICK)
		assert_bool(_is_whole(offset)).override_failure_message("step %d: %s" % [i, offset]).is_true()
		var size: int = int(maxf(absf(offset.x), absf(offset.y)))
		assert_int(size).is_less_equal(2)
		amplitudes.append(size)
	assert_bool(shake.is_active()).is_false()
	assert_vector(shake.get_offset()).is_equal(Vector2.ZERO)
	assert_vector(shake.advance(TICK)).is_equal(Vector2.ZERO)
	assert_int(amplitudes[0]).is_equal(2)
	assert_int(amplitudes.count(2)).is_greater(0)
	assert_int(amplitudes.count(1)).is_greater(0)
	# It never grows again on its way down, and once at 0 it stays there.
	for i: int in range(1, amplitudes.size()):
		assert_int(amplitudes[i]).override_failure_message("grew at step %d" % i).is_less_equal(amplitudes[i - 1])
	assert_int(amplitudes.find(0)).is_between(10, 14)  # 0.2 s at 60 ticks/s: 12 steps of shake


func test_the_offset_moves_every_step_while_shaking() -> void:
	var shake := ScreenShake.new()
	shake.start(1, 0.1)
	var seen: Array[Vector2] = []
	while shake.is_active():
		var offset := shake.advance(TICK)
		if offset != Vector2.ZERO:
			seen.append(offset)
	assert_int(seen.size()).is_greater(3)
	for i: int in range(1, seen.size()):
		assert_vector(seen[i]).is_not_equal(seen[i - 1])


func test_shakes_never_stack_and_a_weaker_one_does_not_cut_a_stronger_one_short() -> void:
	var shake := ScreenShake.new()
	shake.start(2, 0.2)
	shake.advance(TICK)
	shake.start(1, 0.05)  # weaker: ignored
	assert_int(shake.get_amplitude()).is_equal(2)
	shake.start(2, 0.2)  # as strong: restarts, never adds
	for i: int in 40:
		var offset := shake.advance(TICK)
		assert_float(maxf(absf(offset.x), absf(offset.y))).is_less_equal(2.0)
	assert_bool(shake.is_active()).is_false()


func test_off_gives_no_offset_and_ends_a_running_shake() -> void:
	var shake := ScreenShake.new()
	shake.start(2, 0.2)
	shake.advance(TICK)
	shake.enabled = false
	assert_bool(shake.is_active()).is_false()
	assert_vector(shake.get_offset()).is_equal(Vector2.ZERO)
	shake.start(2, 0.2)
	assert_bool(shake.is_active()).is_false()
	assert_vector(shake.advance(TICK)).is_equal(Vector2.ZERO)


func test_nonsense_values_start_nothing() -> void:
	var shake := ScreenShake.new()
	shake.start(0, 0.2)
	shake.start(2, 0.0)
	shake.start(-1, 1.0)
	assert_bool(shake.is_active()).is_false()


# --- WorldCamera ----------------------------------------------------------------------------------------

func _rig(bounds: Rect2i = Rect2i()) -> Array[Node2D]:
	var root: Node2D = auto_free(Node2D.new())
	add_child(root)
	var camera: WorldCamera = WorldCamera.new()
	root.add_child(camera)
	var mover: Mover = Mover.new()
	mover.position = Vector2(400.3, 300.6)
	root.add_child(mover)
	camera.follow(mover)
	camera.set_bounds(bounds)
	camera.snap_to_target()
	return [camera, mover]


## A PixelCamera fed the same target every tick as the camera node: the M4 maths the node must reproduce.
func _reference(camera: WorldCamera, bounds: Rect2i) -> PixelCamera:
	var reference := PixelCamera.new()
	reference.view_size = camera.get_viewport_rect().size / camera.zoom
	reference.set_bounds(bounds)
	return reference


func test_idle_the_camera_is_exactly_pixel_camera_every_tick() -> void:
	var bounds := Rect2i(0, 0, 2000, 1200)
	var rig := _rig(bounds)
	var camera := rig[0] as WorldCamera
	var mover: Node2D = rig[1]
	var reference := _reference(camera, bounds)
	reference.snap(mover.global_position)
	for tick: int in 90:
		await get_tree().physics_frame
		var expected := reference.update(mover.global_position, get_physics_process_delta_time())
		assert_vector(camera.global_position).override_failure_message("tick %d" % tick).is_equal(expected)
		assert_vector(camera.get_shake_offset()).is_equal(Vector2.ZERO)


func test_shaking_stays_on_whole_pixels_inside_the_bounds_and_returns_to_pixel_camera() -> void:
	var bounds := Rect2i(0, 0, 2000, 1200)
	var rig := _rig(bounds)
	var camera := rig[0] as WorldCamera
	var mover: Node2D = rig[1]
	var reference := _reference(camera, bounds)
	reference.snap(mover.global_position)
	camera.shake(2, 0.2)
	var shaken_ticks: int = 0
	var ticks: int = 0
	while ticks < 120:
		await get_tree().physics_frame
		ticks += 1
		var expected := reference.update(mover.global_position, get_physics_process_delta_time())
		assert_bool(_is_whole(camera.global_position)).override_failure_message("tick %d: %s" % [ticks,
				camera.global_position]).is_true()
		assert_vector(camera.global_position).is_equal(reference.clamp_center(camera.global_position))
		assert_vector(camera.global_position - expected).is_equal(camera.get_shake_offset())
		if camera.get_shake_offset() != Vector2.ZERO:
			shaken_ticks += 1
	assert_int(shaken_ticks).is_greater(5)
	assert_bool(camera.is_shaking()).is_false()
	assert_vector(camera.get_shake_offset()).is_equal(Vector2.ZERO)
	await get_tree().physics_frame
	assert_vector(camera.global_position).is_equal(reference.update(mover.global_position,
			get_physics_process_delta_time()))


func test_a_shake_pinned_at_an_edge_never_shows_outside_the_bounds() -> void:
	var bounds := Rect2i(0, 0, 2000, 1200)
	var rig := _rig(bounds)
	var camera := rig[0] as WorldCamera
	var mover: Node2D = rig[1]
	mover.set_physics_process(false)
	mover.global_position = Vector2(5.0, 5.0)  # the camera pins in the top-left corner
	camera.snap_to_target()
	var reference := _reference(camera, bounds)
	camera.shake(2, 0.2)
	for tick: int in 20:
		await get_tree().physics_frame
		assert_vector(camera.global_position).is_equal(reference.clamp_center(camera.global_position))
		assert_bool(_is_whole(camera.global_position)).is_true()


func test_with_shake_off_the_camera_never_moves_off_pixel_camera() -> void:
	var bounds := Rect2i(0, 0, 2000, 1200)
	var rig := _rig(bounds)
	var camera := rig[0] as WorldCamera
	var mover: Node2D = rig[1]
	var reference := _reference(camera, bounds)
	reference.snap(mover.global_position)
	camera.shake(2, 0.5)
	camera.shake_enabled = false  # ends the running shake
	camera.shake(2, 0.5)  # and ignores new ones
	assert_bool(camera.is_shaking()).is_false()
	for tick: int in 40:
		await get_tree().physics_frame
		var expected := reference.update(mover.global_position, get_physics_process_delta_time())
		assert_vector(camera.global_position).override_failure_message("tick %d" % tick).is_equal(expected)
	camera.shake_enabled = true
	assert_bool(camera.shake_enabled).is_true()


func test_built_in_smoothing_stays_off() -> void:
	var rig := _rig()
	assert_bool((rig[0] as WorldCamera).position_smoothing_enabled).is_false()
