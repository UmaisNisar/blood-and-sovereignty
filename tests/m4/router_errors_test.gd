extends GdUnitTestSuite
## SceneRouter errors (plan §6): each one is reported with push_error and leaves the current location,
## the player and the screen exactly as they were, still playable.

const RouterScript := preload("res://core/autoload/scene_router.gd")
const Harness := preload("res://tests/m4/fixtures/router_harness.gd")

var _router: RouterScript
var _h: Harness


func before_test() -> void:
	_router = auto_free(RouterScript.new())
	add_child(_router)
	_h = auto_free(Harness.new())
	add_child(_h)
	_h.attach(_router)


func _arrive_in_room_a() -> Location:
	_router.go_to(&"loc_router_a", &"start")
	await await_signal_on(_router, "transition_finished", [], 2000)
	return _router.current_location()


## Room A is still loaded, the player still stands in it with control, and the screen is clear.
func _assert_unchanged(room: Location) -> void:
	assert_object(_router.current_location()).is_same(room)
	assert_array(_h.world_root.get_children()).is_equal([room])
	assert_object(_h.player.get_parent()).is_same(room.get_sorted_root())
	assert_vector(_h.player.global_position).is_equal(Vector2(40, 90))
	assert_bool(_router.is_transitioning()).is_false()
	assert_bool(_h.player.is_input_enabled()).is_true()
	assert_float(_h.fade.color.a).is_equal(0.0)


func test_unknown_location_is_reported_and_changes_nothing() -> void:
	var room := await _arrive_in_room_a()

	await assert_error(func() -> void: _router.go_to(&"loc_nowhere", &"start")) \
			.is_push_error("SceneRouter: unknown location 'loc_nowhere' (not in the location registry).")

	_assert_unchanged(room)


func test_missing_spawn_is_reported_and_changes_nothing() -> void:
	var room := await _arrive_in_room_a()

	await assert_error(func() -> void: _router.go_to(&"loc_router_b", &"no_such_spawn")) \
			.is_push_error("SceneRouter: location 'loc_router_b' has no spawn point 'no_such_spawn'.")

	_assert_unchanged(room)


func test_scene_that_is_not_a_location_is_reported_and_changes_nothing() -> void:
	var room := await _arrive_in_room_a()

	await assert_error(func() -> void: _router.go_to(&"loc_router_not_location", &"start")) \
			.is_push_error("SceneRouter: the scene for 'loc_router_not_location' "
			+ "(res://tests/m4/fixtures/router_not_location.tscn) is not a Location.")

	_assert_unchanged(room)


func test_missing_scene_file_is_reported_and_changes_nothing() -> void:
	var room := await _arrive_in_room_a()

	await assert_error(func() -> void: _router.go_to(&"loc_router_no_file", &"start")) \
			.is_push_error("SceneRouter: location 'loc_router_no_file' has no loadable scene at "
			+ "'res://tests/m4/fixtures/router_does_not_exist.tscn'.")

	_assert_unchanged(room)


func test_bad_first_location_can_be_followed_by_a_good_one() -> void:
	await assert_error(func() -> void: _router.go_to(&"loc_nowhere", &"start")) \
			.is_push_error("SceneRouter: unknown location 'loc_nowhere' (not in the location registry).")
	assert_object(_router.current_location()).is_null()
	assert_bool(_router.is_transitioning()).is_false()

	var room := await _arrive_in_room_a()

	assert_str(String(room.location_id)).is_equal("loc_router_a")
	assert_bool(_h.player.is_input_enabled()).is_true()


func test_go_to_before_setup_is_reported() -> void:
	var fresh: RouterScript = auto_free(RouterScript.new())
	add_child(fresh)

	await assert_error(func() -> void: fresh.go_to(&"loc_router_a", &"start")) \
			.is_push_error("SceneRouter.go_to(loc_router_a): setup() has not been called.")

	assert_bool(fresh.is_transitioning()).is_false()
	assert_object(fresh.current_location()).is_null()
