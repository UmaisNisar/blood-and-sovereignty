extends GdUnitTestSuite
## The stealth takedown cue (M14 plan E10, owner R19) with the real player scene, a real guard and real physics:
## behind an unaware guard within feeding reach the guard gets the crimson rim and the "[F] Feed" prompt, and
## `EventBus.takedown_available` is sent once per opportunity; in front of it (seen), out of reach, blocked,
## or once it is aware, nothing. Holding feed then really feeds: the cue never promises what the button won't do.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const POST := Vector2(200, 200)
## Behind the guard (it faces right), well inside the 20 px feeding reach.
const BEHIND := POST + Vector2(-14, 0)

var _world: World
var _offers: Array[Node2D] = []


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)
	_offers.clear()
	EventBus.takedown_available.connect(_on_offered)


func after_test() -> void:
	EventBus.takedown_available.disconnect(_on_offered)
	Input.action_release(&"feed")
	if is_instance_valid(_world):
		_world.free()


func _on_offered(enemy: Node2D) -> void:
	_offers.append(enemy)


func _setup(adrian_at: Vector2) -> Array:
	var guard := _world.add_guard(POST, {"start_facing": Vector2.RIGHT})
	var adrian: Player = PLAYER_SCENE.instantiate()
	_world.add_child(adrian)
	adrian.place_at(adrian_at, Vector2i.RIGHT)
	await _world.frames(3)
	return [guard, adrian]


func _cue(adrian: Player) -> TakedownCue:
	return adrian.get_node(^"TakedownCue") as TakedownCue


func test_behind_an_unaware_guard_in_reach_the_rim_and_prompt_show_and_the_signal_fires_once() -> void:
	var made: Array = await _setup(BEHIND)
	var guard := made[0] as Guard
	var adrian := made[1] as Player
	var cue := _cue(adrian)
	assert_object(cue.get_target()).is_same(guard)
	assert_bool(guard.get_visuals().is_takedown_shown()).is_true()
	assert_bool(cue.get_prompt().visible).is_true()
	assert_str(cue.get_prompt().text).is_equal("[F] Feed")
	assert_bool(cue.get_glint().visible).is_true()
	assert_vector(cue.global_position).is_equal(guard.global_position)
	await _world.frames(10)
	assert_array(_offers).is_equal([guard])
	# Off and back on: a new opportunity, sent again.
	adrian.place_at(POST + Vector2(-60, 0), Vector2i.RIGHT)
	await _world.frames(2)
	assert_object(cue.get_target()).is_null()
	assert_bool(guard.get_visuals().is_takedown_shown()).is_false()
	assert_bool(cue.get_prompt().visible).is_false()
	assert_bool(cue.get_glint().visible).is_false()
	adrian.place_at(BEHIND, Vector2i.RIGHT)
	await _world.frames(2)
	assert_array(_offers).is_equal([guard, guard])
	# Holding feed now feeds on it.
	Input.action_press(&"feed")
	await _world.frames(2)
	assert_int(adrian.get_state()).is_equal(Player.State.FEED)
	assert_bool(guard.get_visuals().is_takedown_shown()).override_failure_message("rim stays while feeding") \
			.is_false()


func test_no_cue_in_front_out_of_reach_or_while_blocked() -> void:
	var made: Array = await _setup(POST + Vector2(-40, 0))
	var guard := made[0] as Guard
	var adrian := made[1] as Player
	var cue := _cue(adrian)
	assert_object(cue.get_target()).override_failure_message("out of reach").is_null()
	adrian.place_at(BEHIND, Vector2i.RIGHT)
	adrian.block_input(&"dialogue")
	await _world.frames(3)
	assert_object(cue.get_target()).override_failure_message("while blocked").is_null()
	adrian.unblock_input(&"dialogue")
	await _world.frames(2)
	assert_object(cue.get_target()).is_same(guard)
	# In front, close: it sees him and is alarmed at once. Aware for good, so no cue even from behind.
	adrian.place_at(POST + Vector2(14, 0), Vector2i.LEFT)
	await _world.frames_until(func() -> bool: return guard.get_alert() == GuardAlert.Alert.ALARMED, 10)
	assert_object(cue.get_target()).is_null()
	assert_bool(guard.get_visuals().is_takedown_shown()).is_false()
	adrian.place_at(guard.global_position - guard.facing * 14.0, Vector2i.RIGHT)
	await _world.frames(3)
	assert_object(cue.get_target()).override_failure_message("an aware guard").is_null()
	assert_array(_offers).is_equal([guard])


func test_a_staggered_enemy_is_fed_on_in_the_fight_with_no_takedown_cue() -> void:
	var made: Array = await _setup(POST + Vector2(-60, 0))
	var guard := made[0] as Guard
	var adrian := made[1] as Player
	guard.get_brain().on_hit(true, guard.stagger_health)  # aware, engaged and staggered
	adrian.place_at(guard.global_position + Vector2(-14, 0), Vector2i.RIGHT)
	await _world.frames(3)
	assert_bool(guard.get_feedable().can_feed()).is_true()
	assert_object(_cue(adrian).get_target()).is_null()
	assert_array(_offers).is_empty()
