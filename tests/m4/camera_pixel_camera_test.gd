extends GdUnitTestSuite
## PixelCamera: the whole-pixel camera maths (TDD §2.2 camera rules; M4 plan D7).

const DT: float = 1.0 / 60.0
const VIEW: Vector2 = Vector2(640.0, 360.0)
const HALF: Vector2 = Vector2(320.0, 180.0)
const STREET: Rect2i = Rect2i(0, 0, 1000, 600)  # camera centre limits: x 320..680, y 180..420


func _camera(bounds: Rect2i = Rect2i()) -> PixelCamera:
	var cam: PixelCamera = PixelCamera.new()
	cam.view_size = VIEW
	cam.set_bounds(bounds)
	return cam


func _is_whole(v: Vector2) -> bool:
	return v == v.floor()


func _assert_view_inside(cam_pos: Vector2, bounds: Rect2i, frame: int) -> void:
	var view: Rect2 = Rect2(cam_pos - HALF, VIEW)
	assert_bool(Rect2(bounds).encloses(view)).override_failure_message(
			"frame %d: view %s leaves bounds %s" % [frame, view, bounds]).is_true()


func test_px_rounds_halves_up_like_the_renderer() -> void:
	assert_float(PixelCamera.pxf(0.5)).is_equal(1.0)
	assert_float(PixelCamera.pxf(-0.5)).is_equal(0.0)  # round() would give -1
	assert_float(PixelCamera.pxf(1.5)).is_equal(2.0)
	assert_float(PixelCamera.pxf(-1.5)).is_equal(-1.0)  # round() would give -2
	assert_float(PixelCamera.pxf(-0.49)).is_equal(0.0)
	assert_vector(PixelCamera.px(Vector2(-0.5, -1.5))).is_equal(Vector2(0.0, -1.0))


func test_smoothing_output_is_always_whole_pixels() -> void:
	var cam: PixelCamera = _camera()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4
	var target: Vector2 = Vector2(0.3, -0.7)
	cam.snap(target)
	for frame: int in 600:
		target += Vector2(rng.randf_range(-2.3, 2.3), rng.randf_range(-2.3, 2.3))
		var pos: Vector2 = cam.update(target, rng.randf_range(0.004, 0.034))
		assert_bool(_is_whole(pos)).override_failure_message("frame %d: %s" % [frame, pos]).is_true()


## A walk at 1.07 px per frame (not a whole number) with turns, a diagonal, a stop and an edge of the
## bounds. Between consecutive frames the player's screen offset must never step one way and straight
## back (the 1 px shake TDD §2.2 measured), and it must equal px(target − s) (rule 2).
func test_walk_never_reverses_the_player_on_screen() -> void:
	var cam: PixelCamera = _camera(STREET)
	var target: Vector2 = Vector2(500.3, 300.6)
	cam.snap(target)
	var offsets: Array[Vector2] = []
	var pinned_frames: int = 0
	for frame: int in 600:
		target += _walk_velocity(frame) * 1.07
		var pos: Vector2 = cam.update(target, DT)
		var offset: Vector2 = PixelCamera.px(target) - pos
		assert_bool(_is_whole(pos)).override_failure_message("frame %d: %s" % [frame, pos]).is_true()
		_assert_view_inside(pos, STREET, frame)
		assert_vector(offset).override_failure_message("frame %d: offset %s, lag %s" % [
				frame, offset, target - cam.smoothed]).is_equal(PixelCamera.px(target - cam.smoothed))
		if pos.x == cam.get_limit_max().x:
			pinned_frames += 1
		offsets.append(offset)
	assert_int(pinned_frames).override_failure_message("the walk never reached the edge").is_greater(20)
	for i: int in range(1, offsets.size() - 1):
		var before: Vector2 = offsets[i] - offsets[i - 1]
		var after: Vector2 = offsets[i + 1] - offsets[i]
		for axis: int in 2:
			var reversed: bool = before[axis] != 0.0 and after[axis] == -before[axis]
			assert_bool(reversed).override_failure_message("frame %d axis %d: offsets %s, %s, %s" % [
					i, axis, offsets[i - 1], offsets[i], offsets[i + 1]]).is_false()


func test_clamps_at_every_edge() -> void:
	var cam: PixelCamera = _camera(STREET)
	assert_vector(cam.get_limit_min()).is_equal(Vector2(320.0, 180.0))
	assert_vector(cam.get_limit_max()).is_equal(Vector2(680.0, 420.0))
	var cases: Array[Array] = [
		[Vector2(-50.4, 300.0), Vector2(320.0, 300.0)],  # left
		[Vector2(1200.6, 300.0), Vector2(680.0, 300.0)],  # right
		[Vector2(500.0, -80.5), Vector2(500.0, 180.0)],  # top
		[Vector2(500.0, 900.5), Vector2(500.0, 420.0)],  # bottom
		[Vector2(-9.0, 999.0), Vector2(320.0, 420.0)],  # bottom-left corner
	]
	for c: Array in cases:
		var far: Vector2 = c[0]
		assert_vector(cam.snap(far)).is_equal(c[1])
		# Walking further past the edge keeps the camera pinned, smoothing or not.
		for frame: int in 120:
			far += (far - Vector2(500.0, 300.0)).normalized() * 1.07
			var pos: Vector2 = cam.update(far, DT)
			_assert_view_inside(pos, STREET, frame)
		assert_vector(cam.update(far, DT)).is_equal(c[1])


func test_centres_a_room_smaller_than_the_view() -> void:
	# 301 × 200: smaller than 640 × 360 on both axes, odd width. Centre (160.5, 120) lands on (161, 120).
	var cam: PixelCamera = _camera(Rect2i(10, 20, 301, 200))
	for target: Vector2 in [Vector2(10.0, 20.0), Vector2(300.7, 210.2), Vector2(-500.0, 900.0)]:
		assert_vector(cam.snap(target)).is_equal(Vector2(161.0, 120.0))
		assert_vector(cam.update(target + Vector2(37.3, -12.9), DT)).is_equal(Vector2(161.0, 120.0))
	# Narrow only on y: x follows the target, y stays centred.
	var corridor: PixelCamera = _camera(Rect2i(0, 0, 2000, 100))
	assert_vector(corridor.snap(Vector2(900.4, 3.0))).is_equal(Vector2(900.0, 50.0))


func test_snap_lands_on_the_target_with_no_lag() -> void:
	var cam: PixelCamera = _camera()
	cam.snap(Vector2.ZERO)
	cam.update(Vector2(50.0, 0.0), DT)  # build up some lag
	var target: Vector2 = Vector2(100.4, -50.5)
	assert_vector(cam.snap(target)).is_equal(Vector2(100.0, -50.0))
	assert_vector(cam.smoothed).is_equal(target)
	# The next frame with the same target does not move: there is no lag left to catch up.
	assert_vector(cam.update(target, DT)).is_equal(Vector2(100.0, -50.0))


func test_no_bounds_means_unclamped() -> void:
	var cam: PixelCamera = _camera(Rect2i())
	assert_bool(cam.has_bounds()).is_false()
	assert_vector(cam.snap(Vector2(-90000.0, 70000.0))).is_equal(Vector2(-90000.0, 70000.0))


## Direction per frame: right, diagonal down-right into the right edge, stand still, left, up.
func _walk_velocity(frame: int) -> Vector2:
	if frame < 150:
		return Vector2.RIGHT
	if frame < 300:
		return Vector2(1.0, 1.0).normalized()
	if frame < 360:
		return Vector2.ZERO
	if frame < 500:
		return Vector2.LEFT
	return Vector2.UP
