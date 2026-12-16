extends GdUnitTestSuite
## SceneRouter transitions (plan §6, TDD §4.2), on a router instance of its own and the fixture locations
## under tests/m4/fixtures/. The camera is a recording double; the player is the real player scene.

const RouterScript := preload("res://core/autoload/scene_router.gd")
const Harness := preload("res://tests/m4/fixtures/router_harness.gd")

const ROOM_A := &"loc_router_a"
const ROOM_B := &"loc_router_b"

var _router: RouterScript
var _h: Harness


func before_test() -> void:
	_router = auto_free(RouterScript.new())
	add_child(_router)
	_h = auto_free(Harness.new())
	add_child(_h)
	_h.attach(_router)


func _travel(location_id: StringName, spawn_id: StringName) -> void:
	_router.go_to(location_id, spawn_id)
	await await_signal_on(_router, "transition_finished", [], 2000)


func test_first_arrival_starts_black_and_fades_in() -> void:
	_h.fade.color.a = 0.0  # A new ScreenFade starts opaque; make sure the router is what covers the screen.
	var opaque_on_arrival: Array[bool] = []
	_router.location_changed.connect(func(_id: StringName) -> void: opaque_on_arrival.append(_h.fade.is_opaque()))

	await _travel(ROOM_A, &"start")

	assert_array(opaque_on_arrival).is_equal([true])
	assert_float(_h.fade.color.a).is_equal(0.0)
	var room := _router.current_location()
	assert_str(String(room.location_id)).is_equal("loc_router_a")
	assert_object(_h.player.get_parent()).is_same(room.get_sorted_root())
	assert_vector(_h.player.global_position).is_equal(Vector2(40, 90))
	assert_vector(Vector2(_h.player.facing)).is_equal(Vector2(Vector2i.DOWN))


func test_go_to_swaps_location_and_places_player_at_spawn_facing() -> void:
	await _travel(ROOM_A, &"start")

	await _travel(ROOM_B, &"from_a_door")

	var room := _router.current_location()
	assert_str(String(room.location_id)).is_equal("loc_router_b")
	assert_array(_h.world_root.get_children()).is_equal([room])
	assert_object(_h.player.get_parent()).is_same(room.get_sorted_root())
	# Room B offsets SpawnPoints and Sorted differently, so this also checks the coordinate conversion.
	assert_vector(_h.player.global_position).is_equal(room.get_spawn(&"from_a_door").global_position)
	assert_vector(_h.player.global_position).is_equal(Vector2(216, 120))
	assert_vector(Vector2(_h.player.facing)).is_equal(Vector2(Vector2i.UP))


func test_camera_gets_bounds_then_follows_and_snaps() -> void:
	await _travel(ROOM_A, &"start")
	_h.camera.calls.clear()

	await _travel(ROOM_B, &"from_a_edge")

	assert_array(Array(_h.camera.calls)).is_equal(["set_bounds", "follow", "snap_to_target"])
	assert_object(_h.camera.last_target).is_same(_h.player)
	assert_bool(_h.camera.last_bounds == Rect2i(0, 0, 480, 270)).is_true()


## Location.bounds is in the location's coordinates; the camera gets them in global ones (code review M4).
func test_camera_bounds_follow_the_location_s_global_position() -> void:
	_h.world_root.position = Vector2(96, 40)
	await _travel(ROOM_B, &"from_a_edge")

	assert_bool(_h.camera.last_bounds == Rect2i(96, 40, 480, 270)).is_true()


func test_old_location_is_freed() -> void:
	await _travel(ROOM_A, &"start")
	var old := _router.current_location()

	await _travel(ROOM_B, &"from_a_door")

	assert_bool(is_instance_valid(old)).is_false()
	assert_int(_h.world_root.get_child_count()).is_equal(1)


func test_go_to_during_a_transition_is_ignored() -> void:
	await _travel(ROOM_A, &"start")
	var started: Array[int] = [0]
	_router.transition_started.connect(func() -> void: started[0] += 1)

	_router.go_to(ROOM_B, &"from_a_door")
	_router.go_to(ROOM_A, &"from_b")
	await await_signal_on(_router, "transition_finished", [], 2000)

	assert_int(started[0]).is_equal(1)
	assert_str(String(_router.current_location().location_id)).is_equal("loc_router_b")
	assert_vector(Vector2(_h.player.facing)).is_equal(Vector2(Vector2i.UP))


func test_input_is_blocked_during_the_transition_and_released_after() -> void:
	await _travel(ROOM_A, &"start")
	var enabled_on_arrival: Array[bool] = []
	_router.location_changed.connect(func(_id: StringName) -> void: enabled_on_arrival.append(_h.player.is_input_enabled()))

	_router.go_to(ROOM_B, &"from_a_door")
	assert_bool(_router.is_transitioning()).is_true()
	assert_bool(_h.player.is_input_enabled()).is_false()
	await await_signal_on(_router, "transition_finished", [], 2000)

	assert_array(enabled_on_arrival).is_equal([false])
	assert_bool(_router.is_transitioning()).is_false()
	assert_bool(_h.player.is_input_enabled()).is_true()


func test_transition_releases_only_its_own_input_block() -> void:
	await _travel(ROOM_A, &"start")
	_h.player.block_input(&"inspect")

	await _travel(ROOM_B, &"from_a_door")

	assert_bool(_h.player.is_input_enabled()).is_false()
	_h.player.unblock_input(&"inspect")
	assert_bool(_h.player.is_input_enabled()).is_true()


func test_signals_fire_in_order() -> void:
	await _travel(ROOM_A, &"start")
	var events: PackedStringArray = []
	_router.transition_started.connect(func() -> void: events.append("started"))
	_router.location_changed.connect(func(id: StringName) -> void: events.append("changed:" + id))
	_router.transition_finished.connect(func() -> void: events.append("finished"))

	await _travel(ROOM_B, &"from_a_door")

	assert_array(Array(events)).is_equal(["started", "changed:loc_router_b", "finished"])
