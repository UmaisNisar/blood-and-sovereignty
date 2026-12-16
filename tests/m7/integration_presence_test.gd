extends GdUnitTestSuite
## PresenceCondition re-checks on Quests.changed as well as GameState.changed (M7): a figure that waits
## for a quest appears when the quest starts and goes when it fails, even when no story state changed,
## and leaving the tree disconnects both signals. Uses the real autoloads and the fixture registries.

const Fixtures := preload("res://tests/m7/integration_fixtures.gd")
const CASE := Fixtures.CASE

var _fixtures := Fixtures.new()
var _world: Node2D


func before_test() -> void:
	_fixtures.install()
	_world = Node2D.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	_world.free()
	_fixtures.restore()


## A greybox figure that is present only while `conditions` hold.
func _figure(conditions: Array[ConditionData]) -> Node2D:
	var figure := Node2D.new()
	var presence := PresenceCondition.new()
	presence.name = "PresenceCondition"
	presence.conditions = conditions
	figure.add_child(presence)
	return figure


func _presence(figure: Node2D) -> PresenceCondition:
	return figure.get_node(^"PresenceCondition") as PresenceCondition


func _while_case_is_active() -> Array[ConditionData]:
	var active: Array[StringName] = [QuestStatus.ACTIVE]
	var conditions: Array[ConditionData] = [Fixtures.condition(ConditionData.Type.QUEST_STATUS_IN, CASE, active)]
	return conditions


func _apply(type: StoryEffectData.Type) -> void:
	var effects: Array[StoryEffectData] = [Fixtures.effect(type, CASE)]
	GameState.apply_effects(effects, Fixtures.SOURCE)


func test_appears_when_the_quest_starts_and_goes_when_it_fails() -> void:
	var figure := _figure(_while_case_is_active())
	_world.add_child(figure)
	assert_bool(figure.visible).is_false()

	var story_before := GameState.to_save_data()
	_apply(StoryEffectData.Type.START_QUEST)  # Changes only the quest book: no GameState.changed.
	assert_dict(GameState.to_save_data()).is_equal(story_before)
	assert_bool(figure.visible).override_failure_message("did not appear on Quests.changed").is_true()
	assert_bool(_presence(figure).is_present()).is_true()

	_apply(StoryEffectData.Type.FAIL_QUEST)
	assert_bool(figure.visible).is_false()
	assert_bool(_presence(figure).is_present()).is_false()


func test_present_at_ready_when_the_quest_is_already_active() -> void:
	_apply(StoryEffectData.Type.START_QUEST)
	var figure := _figure(_while_case_is_active())
	_world.add_child(figure)
	assert_bool(figure.visible).is_true()


func test_an_item_condition_reacts_to_game_state() -> void:
	var conditions: Array[ConditionData] = [Fixtures.condition(ConditionData.Type.ITEM_HELD, Fixtures.ITEM)]
	var figure := _figure(conditions)
	_world.add_child(figure)
	assert_bool(figure.visible).is_false()
	var effects: Array[StoryEffectData] = [Fixtures.effect(StoryEffectData.Type.GIVE_ITEM, Fixtures.ITEM)]
	GameState.apply_effects(effects, Fixtures.SOURCE)
	assert_bool(figure.visible).is_true()


func test_leaving_the_tree_disconnects_from_quests_and_coming_back_catches_up() -> void:
	var figure := _figure(_while_case_is_active())
	_world.add_child(figure)
	var presence := _presence(figure)
	assert_bool(Quests.changed.is_connected(presence.refresh)).is_true()
	_world.remove_child(figure)
	assert_bool(Quests.changed.is_connected(presence.refresh)).is_false()
	assert_bool(GameState.changed.is_connected(presence.refresh)).is_false()
	_apply(StoryEffectData.Type.START_QUEST)
	assert_bool(presence.is_present()).is_false()  # Not listening while out of the tree.
	_world.add_child(figure)
	assert_bool(Quests.changed.is_connected(presence.refresh)).is_true()
	assert_bool(presence.is_present()).is_true()
	assert_bool(figure.visible).is_true()
