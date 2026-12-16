extends GdUnitTestSuite
## Door and Exit (plan §6, TDD §4.2): each sends the player through the SceneRouter autoload to its own
## target. The autoload is set up with the test harness for each test and reset afterwards.

const Harness := preload("res://tests/m4/fixtures/router_harness.gd")

const EXIT_POSITION := Vector2(312, 90)

var _h: Harness
var _saved_registry: LocationRegistry
var _saved_durations: Array[float] = []


func before_test() -> void:
	_saved_registry = SceneRouter.registry
	_saved_durations = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds,
			SceneRouter.first_fade_in_seconds]
	_h = auto_free(Harness.new())
	add_child(_h)
	_h.attach(SceneRouter)
	SceneRouter.go_to(&"loc_router_a", &"start")
	await await_signal_on(SceneRouter, "transition_finished", [], 2000)


func after_test() -> void:
	SceneRouter.setup(null, null, null, null)
	SceneRouter.registry = _saved_registry
	SceneRouter.fade_out_seconds = _saved_durations[0]
	SceneRouter.fade_in_seconds = _saved_durations[1]
	SceneRouter.first_fade_in_seconds = _saved_durations[2]


func test_door_verb_defaults_to_open() -> void:
	var door: Door = auto_free(Door.new())

	assert_str(door.verb).is_equal("Open")


func test_door_sends_the_player_to_its_target() -> void:
	var door := SceneRouter.current_location().get_node(^"Sorted/DoorToB") as Door

	door.interact(_h.player)
	assert_bool(door.can_interact()).is_false()  # No second use while the transition runs.
	await await_signal_on(SceneRouter, "transition_finished", [], 2000)

	_assert_player_at(&"loc_router_b", &"from_a_door", Vector2i.UP)


func test_exit_sends_the_player_to_its_target_on_entry() -> void:
	# The real player scene supplies the body's layer and feet shape (no test-only setup, code review M4).
	_h.player.global_position = EXIT_POSITION
	await await_signal_on(SceneRouter, "transition_finished", [], 2000)

	_assert_player_at(&"loc_router_b", &"from_a_edge", Vector2i.RIGHT)


func test_exit_ignores_bodies_that_are_not_the_player() -> void:
	var exit := SceneRouter.current_location().get_node(^"Exits/EastExit") as Exit
	var crate: StaticBody2D = auto_free(StaticBody2D.new())

	exit.body_entered.emit(crate)

	assert_bool(SceneRouter.is_transitioning()).is_false()
	assert_str(String(SceneRouter.current_location().location_id)).is_equal("loc_router_a")


func test_exit_is_on_the_trigger_layer_and_watches_the_player_layer() -> void:
	var exit := SceneRouter.current_location().get_node(^"Exits/EastExit") as Exit

	assert_int(exit.collision_layer).is_equal(1 << 7)
	assert_int(exit.collision_mask).is_equal(1 << 1)


func _assert_player_at(location_id: StringName, spawn_id: StringName, facing: Vector2i) -> void:
	var room := SceneRouter.current_location()
	assert_str(String(room.location_id)).is_equal(String(location_id))
	assert_object(_h.player.get_parent()).is_same(room.get_sorted_root())
	assert_vector(_h.player.global_position).is_equal(room.get_spawn(spawn_id).global_position)
	assert_vector(Vector2(_h.player.facing)).is_equal(Vector2(facing))
