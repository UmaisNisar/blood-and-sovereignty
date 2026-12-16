extends GdUnitTestSuite
## InteractionTargeting: range, the facing preference, nearest, and the deterministic tie-break.
## (Disabled targets are filtered by the Interactor; see interaction_interactor_test.gd.)

const FEET := Vector2(100, 100)
const REACH := 24.0


func _pick(facing: Vector2i, offsets: Array[Vector2]) -> int:
	var positions := PackedVector2Array()
	for offset: Vector2 in offsets:
		positions.append(FEET + offset)
	return InteractionTargeting.pick(FEET, facing, positions, REACH)


func test_nothing_in_reach_gives_no_target() -> void:
	assert_int(_pick(Vector2i.DOWN, [])).is_equal(-1)
	assert_int(_pick(Vector2i.DOWN, [Vector2(0, 25), Vector2(-20, -20)])).is_equal(-1)


func test_reach_is_inclusive() -> void:
	assert_int(_pick(Vector2i.DOWN, [Vector2(0, 30), Vector2(0, 24)])).is_equal(1)


func test_default_reach_covers_a_diagonal_tile_but_not_two_tiles() -> void:
	var positions := PackedVector2Array([FEET + Vector2(16, 16)])
	assert_int(InteractionTargeting.pick(FEET, Vector2i.DOWN, positions)).is_equal(0)
	positions = PackedVector2Array([FEET + Vector2(0, 32)])
	assert_int(InteractionTargeting.pick(FEET, Vector2i.DOWN, positions)).is_equal(-1)


func test_a_target_in_front_beats_a_nearer_one_behind() -> void:
	# Facing up: the one 20 px ahead wins over the one 4 px behind.
	assert_int(_pick(Vector2i.UP, [Vector2(0, 4), Vector2(0, -20)])).is_equal(1)
	# Facing down, the same pair goes the other way.
	assert_int(_pick(Vector2i.DOWN, [Vector2(0, 4), Vector2(0, -20)])).is_equal(0)


func test_a_target_behind_is_used_when_nothing_is_in_front() -> void:
	assert_int(_pick(Vector2i.RIGHT, [Vector2(-10, 0), Vector2(-5, 3)])).is_equal(1)


func test_directly_beside_counts_as_in_front() -> void:
	# Facing up, something exactly to the left beats something nearer below.
	assert_int(_pick(Vector2i.UP, [Vector2(0, 2), Vector2(-12, 0)])).is_equal(1)


func test_the_nearest_in_front_wins() -> void:
	assert_int(_pick(Vector2i.LEFT, [Vector2(-20, 0), Vector2(-6, 8), Vector2(-15, -2)])).is_equal(1)


func test_equal_distance_prefers_the_smaller_y() -> void:
	# Facing right, both 10 px away and in front; the higher one (smaller y) wins in either order.
	assert_int(_pick(Vector2i.RIGHT, [Vector2(6, 8), Vector2(6, -8)])).is_equal(1)
	assert_int(_pick(Vector2i.RIGHT, [Vector2(6, -8), Vector2(6, 8)])).is_equal(0)


func test_equal_distance_and_y_prefers_the_smaller_x() -> void:
	assert_int(_pick(Vector2i.DOWN, [Vector2(8, 6), Vector2(-8, 6)])).is_equal(1)
	assert_int(_pick(Vector2i.DOWN, [Vector2(-8, 6), Vector2(8, 6)])).is_equal(0)


func test_identical_positions_keep_the_earlier_index() -> void:
	assert_int(_pick(Vector2i.DOWN, [Vector2(0, 30), Vector2(3, 3), Vector2(3, 3)])).is_equal(1)
