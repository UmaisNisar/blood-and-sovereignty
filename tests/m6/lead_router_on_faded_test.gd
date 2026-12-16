extends GdUnitTestSuite
## SceneRouter.go_to's `on_faded` callback (M6 plan D5): it runs once, with the screen black, before the new
## location enters the tree; and never when the transition is ignored or fails validation. Uses the M4
## router fixtures (tests/m4/fixtures/).

const RouterScript := preload("res://core/autoload/scene_router.gd")
const Harness := preload("res://tests/m4/fixtures/router_harness.gd")

const ROOM_A := &"loc_router_a"
const ROOM_B := &"loc_router_b"

var _router: RouterScript
var _h: Harness
## One entry per callback: [screen opaque?, location id current at the time, new room in the tree?].
var _calls: Array[Array] = []


func before_test() -> void:
	_router = auto_free(RouterScript.new())
	add_child(_router)
	_h = auto_free(Harness.new())
	add_child(_h)
	_h.attach(_router)
	_calls = []


func _record() -> void:
	var current := _router.current_location()
	var current_id: StringName = current.location_id if current != null else &""
	_calls.append([_h.fade.is_opaque(), current_id, _h.world_root.get_child_count()])


func test_on_faded_runs_once_while_black_before_the_swap() -> void:
	_router.go_to(ROOM_A, &"start")
	await await_signal_on(_router, "transition_finished", [], 2000)

	_router.go_to(ROOM_B, &"from_a_door", _record)
	await await_signal_on(_router, "transition_finished", [], 2000)

	# Black, still in room A, and room B not yet added: the callback ran between the fade-out and the swap.
	assert_array(_calls).is_equal([[true, ROOM_A, 1]])
	assert_str(String(_router.current_location().location_id)).is_equal(String(ROOM_B))


func test_on_faded_is_not_called_when_the_target_is_invalid() -> void:
	_router.go_to(&"loc_router_missing", &"start", _record)
	await await_idle_frame()

	assert_array(_calls).is_empty()
	assert_bool(_router.is_transitioning()).is_false()


func test_on_faded_is_not_called_when_a_transition_is_already_running() -> void:
	_router.go_to(ROOM_A, &"start")
	_router.go_to(ROOM_B, &"from_a_door", _record)  # Ignored: the first is still running.
	await await_signal_on(_router, "transition_finished", [], 2000)

	assert_array(_calls).is_empty()
	assert_str(String(_router.current_location().location_id)).is_equal(String(ROOM_A))
