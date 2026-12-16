extends GdUnitTestSuite
## Adrian's combat with the real player scene and real physics (M8 plan D5, D10, D14): the scene's combat
## parts, Health on the EventBus, the melee combo against a real Hurtbox, being hurt, death, revive, and
## being untargetable while blocked (a block also ends Blood Veil, which replaced the dash in M14). Inputs go through the real actions.

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")

var _f: Fixtures
var _health_sent: Array[Vector2i] = []
var _deaths: int = 0


func before_test() -> void:
	_f = Fixtures.new(self)
	_health_sent.clear()
	_deaths = 0
	EventBus.player_health_changed.connect(_on_health_sent)
	EventBus.player_died.connect(_on_died)


func after_test() -> void:
	EventBus.player_health_changed.disconnect(_on_health_sent)
	EventBus.player_died.disconnect(_on_died)
	_f.clear()


func _on_health_sent(current: int, maximum: int) -> void:
	_health_sent.append(Vector2i(current, maximum))


func _on_died() -> void:
	_deaths += 1


# --- The scene ---------------------------------------------------------------------------------------------

func test_the_scene_has_its_combat_parts() -> void:
	var adrian := _f.player()
	assert_bool(adrian.is_in_group(Player.GROUP)).is_true()
	assert_int(adrian.collision_mask).is_equal(CombatLayers.PLAYER_BODY_MASK)
	assert_int(adrian.get_health().maximum).is_equal(100)
	assert_int(adrian.get_health().current).is_equal(100)
	var hurtbox := adrian.get_node(^"Hurtbox") as Hurtbox
	assert_int(hurtbox.collision_mask).is_equal(CombatLayers.ENEMY_HIT)
	assert_object(hurtbox.health).is_same(adrian.get_health())
	assert_object(hurtbox.get_flash_visual()).is_same(adrian.get_node(^"Sprite"))
	var hitbox := (adrian.get_node(^"Melee") as PlayerMelee).get_hitbox()
	assert_int(hitbox.collision_layer).is_equal(CombatLayers.PLAYER_HIT)
	assert_object(hitbox.source).is_same(adrian)
	assert_bool(hitbox.is_active()).is_false()


func test_health_is_sent_on_entering_the_tree_and_on_every_change() -> void:
	var adrian := _f.player()
	assert_array(_health_sent).is_equal([Vector2i(100, 100)])
	adrian.get_health().take_damage(DamageInfo.make(30, Vector2.RIGHT, 0.0, DamageInfo.ENEMY_MELEE))
	adrian.get_health().heal(10)
	assert_array(_health_sent).is_equal([Vector2i(100, 100), Vector2i(70, 100), Vector2i(80, 100)])
	remove_child(adrian)  # a location change re-parents the player
	add_child(adrian)
	assert_that(_health_sent.back()).is_equal(Vector2i(80, 100))
	assert_int(_health_sent.size()).is_equal(4)


func test_the_aim_is_the_held_direction_in_eight_ways_or_the_facing() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.LEFT)
	await _f.frames(2)
	assert_vector(adrian.get_aim()).is_equal(Vector2.LEFT)
	Input.action_press(&"move_up")
	Input.action_press(&"move_right")
	await _f.frames(3)
	assert_vector(adrian.get_aim()).is_equal_approx(Vector2(1, -1).normalized(), Vector2(0.0001, 0.0001))


# --- Melee -------------------------------------------------------------------------------------------------

func test_a_swing_hits_a_target_in_front_once() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var target := _f.target(Vector2(114, 100))
	var behind := _f.target(Vector2(86, 100))
	var hits: Array[DamageInfo] = []
	Fixtures.hurtbox_of(target).hit_received.connect(func(info: DamageInfo) -> void: hits.append(info))
	await _f.frames(2)
	await _f.tap(&"attack")
	assert_int(adrian.get_state()).is_equal(Player.State.ATTACK)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.IDLE, 60)
	assert_int(hits.size()).is_equal(1)
	assert_int(hits[0].amount).is_equal(10)
	assert_bool(hits[0].heavy).is_false()
	assert_str(String(hits[0].kind)).is_equal(String(DamageInfo.MELEE))
	assert_object(hits[0].source).is_same(adrian)
	assert_int(Fixtures.health_of(target).current).is_equal(90)
	assert_int(Fixtures.health_of(behind).current).is_equal(100)


func test_three_presses_chain_into_the_heavy_third() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var target := _f.target(Vector2(114, 100))
	var hits: Array[DamageInfo] = []
	Fixtures.hurtbox_of(target).hit_received.connect(func(info: DamageInfo) -> void: hits.append(info))
	await _f.frames(2)
	for i: int in 3:
		await _f.tap(&"attack")  # the second and third land during the swing before: buffered
		await _f.until(func() -> bool: return hits.size() > i, 60)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.IDLE, 60)
	var amounts: Array[int] = []
	var heavy: Array[bool] = []
	for hit: DamageInfo in hits:
		amounts.append(hit.amount)
		heavy.append(hit.heavy)
	assert_array(amounts).is_equal([10, 10, 20])
	assert_array(heavy).is_equal([false, false, true])
	assert_float(hits[2].knockback).is_greater(hits[0].knockback)
	assert_int(Fixtures.health_of(target).current).is_equal(60)


func test_a_swing_follows_the_aim() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var above := _f.target(Vector2(100, 84))
	var right := _f.target(Vector2(120, 100))
	await _f.frames(2)
	Input.action_press(&"move_up")
	await _f.tap(&"attack")
	Input.action_release(&"move_up")
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.IDLE, 60)
	assert_int(Fixtures.health_of(above).current).is_equal(90)
	assert_int(Fixtures.health_of(right).current).is_equal(100)
	assert_object(adrian.facing).is_equal(Vector2i.UP)


# The M8 dash's scene tests (distance, i-frames, through enemies, walls) moved with Blood Veil, which replaced
# it in M14 (plan E1): tests/m14/combat_veil_scene_test.gd.


# --- Hurt, death and revive --------------------------------------------------------------------------------

func test_a_hit_knocks_back_stuns_briefly_and_cancels_a_swing() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	await _f.frames(2)
	await _f.tap(&"attack")
	_f.enemy_hit(Rect2(94, 80, 12, 24), 15, Vector2.LEFT, 120.0)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	assert_int(adrian.get_state()).is_equal(Player.State.HURT)
	assert_int(adrian.get_health().current).is_equal(85)
	assert_bool((adrian.get_node(^"Melee") as PlayerMelee).get_hitbox().is_active()).is_false()
	Input.action_press(&"move_right")  # ignored during the hitstun
	await _f.frames(6)
	assert_float(adrian.position.x).is_less(97.0)
	await _f.until(func() -> bool: return adrian.get_state() != Player.State.HURT, 30)
	assert_int(adrian.get_state()).is_not_equal(Player.State.HURT)


func test_death_blocks_input_and_sends_player_died_once() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	adrian.get_health().take_damage(DamageInfo.make(90, Vector2.RIGHT, 0.0, DamageInfo.ENEMY_MELEE))
	await _f.frames(1)
	_f.enemy_hit(Rect2(94, 80, 12, 24), 15)
	await _f.until(func() -> bool: return adrian.is_dead(), 10)
	assert_int(adrian.get_state()).is_equal(Player.State.DEAD)
	assert_bool(adrian.is_input_enabled()).is_false()
	assert_bool(adrian.is_targetable()).is_false()
	assert_object((adrian.get_node(^"Sprite") as CanvasItem).self_modulate).is_equal(PlayerAnimator.DEFEATED_TINT)
	_f.enemy_hit(Rect2(94, 80, 12, 24), 15)
	adrian.block_input(&"transition")
	adrian.place_at(Vector2(50, 50), Vector2i.DOWN)  # the trip back: still dead until revived
	await _f.frames(5)
	assert_int(adrian.get_state()).is_equal(Player.State.DEAD)
	assert_int(_deaths).is_equal(1)


func test_revive_restores_health_control_and_the_look() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	adrian.get_health().take_damage(DamageInfo.make(100, Vector2.RIGHT, 0.0, DamageInfo.ENEMY_MELEE))
	assert_bool(adrian.is_dead()).is_true()
	adrian.revive()
	assert_int(adrian.get_state()).is_equal(Player.State.IDLE)
	assert_int(adrian.get_health().current).is_equal(100)
	assert_bool(adrian.is_input_enabled()).is_true()
	assert_bool(adrian.is_targetable()).is_true()
	assert_that(_health_sent.back()).is_equal(Vector2i(100, 100))
	await _f.frames(1)
	assert_object((adrian.get_node(^"Sprite") as CanvasItem).self_modulate).is_equal(Color.WHITE)
	Input.action_press(&"move_right")
	await _f.frames(10)
	assert_float(adrian.position.x).is_greater(101.0)
	adrian.get_health().take_damage(DamageInfo.make(100, Vector2.RIGHT, 0.0, DamageInfo.ENEMY_MELEE))
	assert_int(_deaths).is_equal(2)  # a second death is sent again


# --- Blocked -----------------------------------------------------------------------------------------------

func test_a_blocked_player_is_untargetable_invulnerable_and_ignores_combat_input() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var target := _f.target(Vector2(114, 100))
	await _f.frames(2)
	for reason: StringName in [&"transition", &"dialogue", &"inspect", &"menu_pause"]:
		adrian.block_input(reason)
		assert_bool(adrian.is_targetable()).override_failure_message(String(reason)).is_false()
		assert_bool(adrian.get_health().invulnerable_reasons().has(Player.BLOCKED)).is_true()
		await _f.tap(&"attack")
		await _f.tap(&"feed")  # the Blood Bolt until M14 §4C
		await _f.tap(&"dash")
		assert_int(adrian.get_state()).is_equal(Player.State.INTERACTING)
		adrian.unblock_input(reason)
		assert_bool(adrian.get_health().is_invulnerable()).is_false()
		assert_bool(adrian.is_targetable()).is_true()
		await _f.frames(1)
	assert_int(Fixtures.health_of(target).current).is_equal(100)


func test_a_blocked_player_takes_no_hit_until_released() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	adrian.block_input(&"dialogue")
	_f.enemy_hit(Rect2(94, 80, 12, 24), 15)
	await _f.frames(5)
	assert_int(adrian.get_health().current).is_equal(100)
	adrian.unblock_input(&"dialogue")
	await _f.until(func() -> bool: return adrian.get_health().current < 100, 10)
	assert_int(adrian.get_health().current).is_equal(85)


func test_a_block_interrupts_a_swing_and_a_dash() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	await _f.frames(2)
	await _f.tap(&"attack")
	await _f.frames(3)
	adrian.block_input(&"inspect")
	assert_int(adrian.get_state()).is_equal(Player.State.INTERACTING)
	assert_bool((adrian.get_node(^"Melee") as PlayerMelee).get_hitbox().is_active()).is_false()
	adrian.unblock_input(&"inspect")
	await _f.frames(2)
	await _f.tap(&"dash")  # Blood Veil since M14
	assert_int(adrian.get_state()).is_equal(Player.State.DASH)
	adrian.block_input(&"inspect")
	assert_bool(adrian.get_health().invulnerable_reasons().has(BloodVeil.INVULNERABILITY)).is_false()
	await _f.frames(1)
	assert_str(String((adrian.get_node(^"Sprite") as AnimatedSprite2D).animation)).override_failure_message(
			"a veil frame left on the figure").is_equal("idle_right")
	var stopped := adrian.position
	await _f.frames(5)
	assert_vector(adrian.position).is_equal(stopped)
	adrian.unblock_input(&"inspect")


func test_walking_speed_and_acceleration_are_unchanged() -> void:
	var adrian := _f.player()
	assert_float(adrian.max_speed).is_equal(56.0)
	assert_float(adrian.acceleration).is_equal(750.0)
	assert_float(adrian.deceleration).is_equal(1120.0)
