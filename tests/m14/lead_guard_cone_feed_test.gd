extends GdUnitTestSuite
## M14 §4B (lead review of the feeding captures): a guard seized for a feed stops drawing his sight cone, and a
## cancelled feed (he broke free) draws it again. Only the drawing; his sight logic is the brain's.

const GUARD_SCENE := preload("res://actors/enemies/guard.tscn")

var _world: Node2D


func before_test() -> void:
	_world = auto_free(Node2D.new()) as Node2D
	add_child(_world)


func _feedable(guard: Guard) -> Feedable:
	return guard.find_children("*", "Feedable", true, false)[0] as Feedable


func test_the_cone_hides_while_he_is_fed_on_and_returns_if_the_feed_is_cancelled() -> void:
	var guard := GUARD_SCENE.instantiate() as Guard
	_world.add_child(guard)
	var feeder := auto_free(Node2D.new()) as Node2D
	var cone := guard.get_sight_cone()
	assert_bool(cone.visible).is_true()
	_feedable(guard).feeding_started.emit(feeder)
	assert_bool(cone.visible).override_failure_message("the cone still shows on a seized guard").is_false()
	_feedable(guard).feeding_cancelled.emit(feeder)
	assert_bool(cone.visible).override_failure_message("a guard who broke free shows no cone").is_true()
