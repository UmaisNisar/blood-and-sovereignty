extends GdUnitTestSuite
## M9 review W1: a guard defeated in combat applies its `defeat_consequence` (the corridor guard's takes it
## down for op_demo_quiet_guard), and feeding on it does not (feeding records `feed_consequence`). Real guard
## scene and physics (the M8 enemy test world), the real consequence registry. No fixed sleeps.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const POST := Vector2(200, 200)
const TAKEN_DOWN := &"flag_demo_guard_taken_down"
const FED := &"flag_demo_fed_on_enemy"

var _world: World


func before_test() -> void:
	GameState.reset()
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()
	GameState.reset()


## Hits `guard` with a heavy swing until it is defeated (or the cap). True when it was.
func _beat(guard: Guard) -> bool:
	var hitbox := _world.add_hitbox(guard.global_position + Vector2(0, -14))
	for swing: int in 12:
		if guard.is_defeated():
			break
		await _world.swing(hitbox, 25, true)
		await _world.frames(12)  # Its hurt pause ends before the next swing.
	return guard.is_defeated()


func test_a_guard_beaten_in_combat_applies_its_defeat_consequence_only() -> void:
	var guard := _world.add_guard(POST, {"start_facing": Vector2.RIGHT,
			"defeat_consequence": &"csq_demo_guard_defeated"})
	await _world.frames(2)
	assert_bool(await _beat(guard)).is_true()
	assert_bool(GameState.has_flag(TAKEN_DOWN)).is_true()
	assert_bool(GameState.has_flag(FED)).override_failure_message("a kill is not a feeding").is_false()


func test_without_a_defeat_consequence_a_defeat_records_nothing() -> void:
	var guard := _world.add_guard(POST, {"start_facing": Vector2.RIGHT})
	await _world.frames(2)
	assert_bool(await _beat(guard)).is_true()
	assert_bool(GameState.has_flag(TAKEN_DOWN)).is_false()


func test_the_corridor_guard_is_built_with_both_consequences() -> void:
	var corridor := (load("res://world/locations/demo/corridor.tscn") as PackedScene).instantiate()
	var guard := corridor.find_child("Guard", true, false) as Guard
	assert_object(guard).is_not_null()
	assert_str(String(guard.feed_consequence)).is_equal("csq_demo_guard_taken_down")
	assert_str(String(guard.defeat_consequence)).is_equal("csq_demo_guard_defeated")
	for enemy: Node in corridor.find_children("*", "Enemy", true, false):
		if enemy != guard:
			assert_str(String((enemy as Enemy).defeat_consequence)).is_empty()
	corridor.free()
	var registry := load(ConsequenceRegistry.PATH) as ConsequenceRegistry
	var defeated := registry.find(&"csq_demo_guard_defeated")
	assert_object(defeated).is_not_null()
	assert_int(defeated.story_effects.size()).is_equal(1)
	assert_str(String(defeated.story_effects[0].subject)).is_equal(String(TAKEN_DOWN))
