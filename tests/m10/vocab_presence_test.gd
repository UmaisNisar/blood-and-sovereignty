extends GdUnitTestSuite
## PresenceCondition re-checks on Roster.changed too (M10 review): a figure that waits for a recruit's state
## appears and goes when only the Roster changes (no GameState.changed), leaving the tree disconnects it, and
## without the Roster (outside the tree) it looks up nothing and fails nothing. Real autoloads; the Roster
## runs with the fixture registry and is back to a new game afterwards.

const Fx := preload("res://tests/m10/vocab_fixtures.gd")
const RECRUIT := Fx.RECRUIT

var _saved_registry: RecruitRegistry = null
var _world: Node2D


func before_test() -> void:
	_saved_registry = Roster.recruit_registry
	Roster.recruit_registry = Fx.registry()
	GameState.reset()
	_world = Node2D.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	_world.free()
	GameState.reset()
	Roster.recruit_registry = _saved_registry


func _figure() -> Node2D:
	var met: Array[StringName] = [RecruitState.MET]
	var conditions: Array[ConditionData] = [Fx.condition(ConditionData.Type.RECRUIT_STATE_IN, RECRUIT, met)]
	var figure := Node2D.new()
	var presence := PresenceCondition.new()
	presence.name = "PresenceCondition"
	presence.conditions = conditions
	figure.add_child(presence)
	return figure


func test_appears_and_goes_on_roster_changes_alone() -> void:
	var figure := _figure()
	_world.add_child(figure)
	assert_bool(figure.visible).is_false()
	var story_before := GameState.to_save_data()
	Roster.debug_set_state(RECRUIT, RecruitState.MET)  # Changes only the Roster.
	assert_dict(GameState.to_save_data()).is_equal(story_before)
	assert_bool(figure.visible).override_failure_message("did not appear on Roster.changed").is_true()
	Roster.debug_set_state(RECRUIT, RecruitState.UNKNOWN)
	assert_bool(figure.visible).override_failure_message("did not go on Roster.changed").is_false()


func test_leaving_the_tree_disconnects_the_roster() -> void:
	var figure := _figure()
	_world.add_child(figure)
	var presence := figure.get_node(^"PresenceCondition") as PresenceCondition
	assert_bool(Roster.changed.is_connected(presence.refresh)).is_true()
	_world.remove_child(figure)
	assert_bool(Roster.changed.is_connected(presence.refresh)).is_false()
	Roster.debug_set_state(RECRUIT, RecruitState.MET)
	assert_bool(presence.is_present()).is_false()
	figure.free()


func test_outside_the_tree_there_is_no_roster_to_connect() -> void:
	var presence := PresenceCondition.new()
	assert_object(presence._roster()).is_null()
	presence.free()
