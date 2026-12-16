extends GdUnitTestSuite
## PresenceCondition (TDD §9): absent hides the parent, turns off every body's collision in it and disables
## its Interactables (which keep their layer: see presence_condition.gd); present restores what each had. Checked at `_ready` and live on GameState.changed,
## waiting for the parent's own `_ready`, and disconnected when it leaves the tree. Uses the real
## GameState and ConditionEvaluator; GameState is reset around every test.

const NPC_SCENE := "res://actors/npcs/npc.tscn"
const FLAG := &"flag_test_present"
const BODY_LAYER := 1 << 2
const BODY_MASK := 1
const PROP_LAYER := 1

var _world: Node2D


func before_test() -> void:
	GameState.reset()
	_world = Node2D.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	_world.free()
	GameState.reset()


func _when_flag_set() -> Array[ConditionData]:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = FLAG
	var conditions: Array[ConditionData] = [condition]
	return conditions


func _presence(conditions: Array[ConditionData]) -> PresenceCondition:
	var presence := PresenceCondition.new()
	presence.name = "PresenceCondition"
	presence.conditions = conditions
	return presence


## A body with a talk area, an area that starts disabled, a solid child body and a PresenceCondition,
## not yet in the tree.
func _fixture(conditions: Array[ConditionData]) -> CharacterBody2D:
	var parent := CharacterBody2D.new()
	parent.collision_layer = BODY_LAYER
	parent.collision_mask = BODY_MASK
	for area_name: String in ["Talk", "Spare"]:
		var area := Interactable.new()
		area.name = area_name
		var shape := CollisionShape2D.new()
		shape.shape = CircleShape2D.new()
		area.add_child(shape)
		parent.add_child(area)
	(parent.get_node(^"Spare") as Interactable).enabled = false
	var solid := StaticBody2D.new()
	solid.name = "Solid"
	solid.collision_layer = PROP_LAYER
	solid.collision_mask = 0
	parent.add_child(solid)
	parent.add_child(_presence(conditions))
	return parent


func _assert_absent(parent: CharacterBody2D) -> void:
	assert_bool(parent.visible).is_false()
	assert_int(parent.collision_layer).is_equal(0)
	assert_int(parent.collision_mask).is_equal(0)
	assert_int((parent.get_node(^"Solid") as StaticBody2D).collision_layer).is_equal(0)
	assert_int((parent.get_node(^"Talk") as Interactable).collision_layer) \
			.is_equal(Interactable.INTERACT_LAYER_BIT)
	assert_bool((parent.get_node(^"Talk") as Interactable).enabled).is_false()
	assert_bool((parent.get_node(^"Spare") as Interactable).enabled).is_false()
	assert_bool((parent.get_node(^"PresenceCondition") as PresenceCondition).is_present()).is_false()


## Everything as authored: the spare area stays disabled, because it was before.
func _assert_present(parent: CharacterBody2D) -> void:
	assert_bool(parent.visible).is_true()
	assert_int(parent.collision_layer).is_equal(BODY_LAYER)
	assert_int(parent.collision_mask).is_equal(BODY_MASK)
	assert_int((parent.get_node(^"Solid") as StaticBody2D).collision_layer).is_equal(PROP_LAYER)
	assert_int((parent.get_node(^"Talk") as Interactable).collision_layer) \
			.is_equal(Interactable.INTERACT_LAYER_BIT)
	assert_bool((parent.get_node(^"Talk") as Interactable).enabled).is_true()
	assert_bool((parent.get_node(^"Spare") as Interactable).enabled).is_false()
	assert_bool((parent.get_node(^"PresenceCondition") as PresenceCondition).is_present()).is_true()


func test_absent_at_ready_hides_and_turns_everything_off() -> void:
	var parent := _fixture(_when_flag_set())
	_world.add_child(parent)
	_assert_absent(parent)


func test_present_at_ready_changes_nothing() -> void:
	GameState.set_flag(FLAG)
	var parent := _fixture(_when_flag_set())
	_world.add_child(parent)
	_assert_present(parent)


func test_no_conditions_means_always_present() -> void:
	var parent := _fixture([])
	_world.add_child(parent)
	_assert_present(parent)


func test_appears_and_disappears_live_and_restores_the_original_values() -> void:
	var parent := _fixture(_when_flag_set())
	_world.add_child(parent)
	_assert_absent(parent)
	GameState.set_flag(FLAG)
	_assert_present(parent)
	GameState.clear_flag(FLAG)
	_assert_absent(parent)
	GameState.set_flag(FLAG)
	_assert_present(parent)


## A parent's `_ready` runs after its children's: a Prop adds its footprint body there. Checking before
## the parent is ready would miss that body and leave it solid while the prop is absent.
func test_the_first_check_waits_for_the_parent() -> void:
	var prop := Prop.new()
	prop.index = 1  # a crate
	prop.footprint = Prop.default_footprint(1)
	prop.add_child(_presence(_when_flag_set()))
	_world.add_child(prop)
	var footprint := prop.get_node(^"Footprint") as StaticBody2D
	assert_bool(prop.visible).is_false()
	assert_int(footprint.collision_layer).is_equal(0)
	GameState.set_flag(FLAG)
	assert_bool(prop.visible).is_true()
	assert_int(footprint.collision_layer).is_equal(Prop.WORLD_LAYER_BIT)


func test_an_absent_npc_is_hidden_with_no_body_and_no_hook() -> void:
	var npc := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	npc.add_child(_presence(_when_flag_set()))
	_world.add_child(npc)
	assert_bool(npc.visible).is_false()
	assert_int(npc.collision_layer).is_equal(0)
	assert_bool(npc.get_hook().enabled).is_false()
	GameState.set_flag(FLAG)
	assert_bool(npc.visible).is_true()
	assert_int(npc.collision_layer).is_equal(BODY_LAYER)
	assert_int(npc.collision_mask).is_equal(BODY_MASK)
	assert_bool(npc.get_hook().enabled).is_true()


func test_leaving_the_tree_disconnects_and_coming_back_catches_up() -> void:
	var parent := _fixture(_when_flag_set())
	_world.add_child(parent)
	var presence := parent.get_node(^"PresenceCondition") as PresenceCondition
	assert_bool(GameState.changed.is_connected(presence.refresh)).is_true()
	_world.remove_child(parent)
	assert_bool(GameState.changed.is_connected(presence.refresh)).is_false()
	GameState.set_flag(FLAG)
	assert_bool(presence.is_present()).is_false()  # not listening while out of the tree
	_world.add_child(parent)
	assert_bool(GameState.changed.is_connected(presence.refresh)).is_true()
	_assert_present(parent)
