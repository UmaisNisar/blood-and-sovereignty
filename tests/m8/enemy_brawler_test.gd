extends GdUnitTestSuite
## The brawler scene with real physics (M8 plan D3, D6, D7, D11, D13, D14): its layers and parts; it aggroes
## only with line of sight, in range and on a targetable player; it winds up with a visible tell, hits the
## player's Hurtbox once per attack and abandons the wind-up when he stops being targetable; it takes hits
## from a player-team Hitbox, reacts light or heavy, staggers once and becomes feedable; it is defeated by
## damage and by feeding and leaves every group; it leashes home; the Senses rim follows the wind-up and the
## stagger. No fixed sleeps: physics frames with caps.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const S := EnemyBrain.State
const HOME := Vector2(200, 200)
## The brawler's hurtbox centre (BodyShape at y -14).
const BODY := Vector2(0, -14)

var _world: World
var _senses: EnhancedSenses = null


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()
	if is_instance_valid(_senses):
		_senses.free()
	_senses = null


func _state_is(enemy: Enemy, state: EnemyBrain.State) -> Callable:
	return func() -> bool: return enemy.get_state() == state


# --- The scene ------------------------------------------------------------------------------------------

func test_the_scene_has_the_contracted_layers_and_parts() -> void:
	var enemy := _world.add_brawler(HOME, {"feed_consequence": &"csq_demo_test"})
	assert_int(enemy.collision_layer).is_equal(CombatLayers.ENEMY)
	assert_int(enemy.collision_mask).is_equal(CombatLayers.ENEMY_BODY_MASK)
	assert_bool(enemy.is_in_group(Enemy.GROUP)).is_true()
	assert_bool(enemy.is_in_group(Enemy.ENGAGED_GROUP)).is_false()
	assert_int(enemy.get_health().maximum).is_equal(50)
	assert_int(enemy.get_health().current).is_equal(50)
	var hurtbox := enemy.get_hurtbox()
	assert_int(hurtbox.hit_mask).is_equal(CombatLayers.PLAYER_HIT)
	assert_int(hurtbox.collision_mask).is_equal(CombatLayers.PLAYER_HIT)
	assert_object(hurtbox.get_flash_visual()).is_same(enemy.get_sprite())
	assert_object(hurtbox.health).is_same(enemy.get_health())
	var hitbox := enemy.get_hitbox()
	assert_int(hitbox.collision_layer).is_equal(CombatLayers.ENEMY_HIT)
	assert_int(hitbox.damage).is_equal(15)
	assert_str(String(hitbox.kind)).is_equal(String(DamageInfo.ENEMY_MELEE))
	assert_bool(hitbox.is_active()).is_false()
	assert_object(hitbox.source).is_same(enemy)
	var strike := (hitbox.get_node(^"StrikeShape") as CollisionShape2D).shape as RectangleShape2D
	assert_object(strike.size).is_equal(Vector2(Enemy.STRIKE_SIZE))
	assert_str(String(enemy.get_feedable().consequence)).is_equal("csq_demo_test")
	assert_bool(enemy.get_feedable().is_in_group(Feedable.GROUP)).is_true()
	var sprite := enemy.get_sprite()
	assert_object(sprite.texture.get_size()).is_equal(Vector2(32, 32))
	assert_object(sprite.get_rect()).is_equal(Rect2(-16, -32, 32, 32))
	assert_int(enemy.get_state()).is_equal(S.IDLE)
	assert_bool(enemy.get_brain().is_aware()).is_false()


# --- Aggro ----------------------------------------------------------------------------------------------

func test_it_aggroes_only_with_line_of_sight() -> void:
	var wall := _world.add_wall(Rect2(225, 180, 10, 40))
	_world.add_player(HOME + Vector2(60, 0))
	var enemy := _world.add_brawler(HOME)
	await _world.frames(20)
	assert_int(enemy.get_state()).override_failure_message("aggroed through a wall").is_equal(S.IDLE)
	assert_bool(enemy.is_in_group(Enemy.ENGAGED_GROUP)).is_false()
	wall.free()
	await _world.frames_until(_state_is(enemy, S.CHASE), 10)
	assert_int(enemy.get_state()).override_failure_message("no aggro in clear sight").is_equal(S.CHASE)
	assert_bool(enemy.is_in_group(Enemy.ENGAGED_GROUP)).is_true()


func test_it_aggroes_only_in_range() -> void:
	var player := _world.add_player(HOME + Vector2(100, 0))
	var enemy := _world.add_brawler(HOME)
	await _world.frames(20)
	assert_int(enemy.get_state()).override_failure_message("aggroed at 100 px").is_equal(S.IDLE)
	player.position = HOME + Vector2(90, 0)
	await _world.frames_until(_state_is(enemy, S.CHASE), 10)
	assert_int(enemy.get_state()).is_equal(S.CHASE)


func test_it_does_not_aggro_on_an_untargetable_player() -> void:
	var player := _world.add_player(HOME + Vector2(40, 0))
	player.targetable = false
	var enemy := _world.add_brawler(HOME)
	await _world.frames(20)
	assert_int(enemy.get_state()).is_equal(S.IDLE)
	player.targetable = true
	await _world.frames_until(_state_is(enemy, S.CHASE), 10)
	assert_int(enemy.get_state()).is_equal(S.CHASE)


func test_it_chases_and_leashes_home() -> void:
	var player := _world.add_player(HOME + Vector2(60, 0))
	var enemy := _world.add_brawler(HOME, {"leash_range": 30.0})
	await _world.frames_until(_state_is(enemy, S.CHASE), 10)
	player.position = HOME + Vector2(400, 0)
	await _world.frames_until(_state_is(enemy, S.RETURN), 120)
	assert_int(enemy.get_state()).is_equal(S.RETURN)
	# It turned past the 30 px leash and has already taken one step (40 px/s) back.
	assert_float(enemy.global_position.distance_to(HOME)).is_greater(30.0 - 40.0 / 60.0 - 0.01)
	assert_bool(enemy.is_in_group(Enemy.ENGAGED_GROUP)).override_failure_message("engaged until home").is_true()
	await _world.frames_until(_state_is(enemy, S.IDLE), 120)
	assert_int(enemy.get_state()).is_equal(S.IDLE)
	assert_float(enemy.global_position.distance_to(HOME)).is_less_equal(2.0)
	assert_bool(enemy.is_in_group(Enemy.ENGAGED_GROUP)).is_false()


# --- The attack -----------------------------------------------------------------------------------------

func test_it_winds_up_visibly_then_hits_the_player_once_per_attack() -> void:
	var player := _world.add_player(HOME + Vector2(16, 0))
	var enemy := _world.add_brawler(HOME)
	var attacks: Array[int] = [0]
	enemy.state_changed.connect(func(state: EnemyBrain.State) -> void:
		if state == S.ATTACK:
			attacks[0] += 1)
	await _world.frames_until(_state_is(enemy, S.WIND_UP), 10)
	assert_int(enemy.get_state()).is_equal(S.WIND_UP)
	var looks := EnemyLook.textures(enemy.head_colour, enemy.body_colour, enemy.hand_colour)
	assert_object(enemy.get_sprite().texture).is_same(looks[EnemyLook.WIND_UP])
	assert_bool(enemy.get_telegraph().visible).is_true()
	assert_object(enemy.get_telegraph().area).is_equal(enemy.get_strike_area())
	assert_int(enemy.get_strike_area().position.x).override_failure_message("strike toward the player").is_greater(0)
	assert_bool(enemy.get_hitbox().is_active()).is_false()
	var wind_up := await _world.frames_until(_state_is(enemy, S.ATTACK), 60)
	assert_int(wind_up).override_failure_message("0.55 s wind-up took %d frames" % wind_up).is_between(31, 35)
	assert_array(player.hits).override_failure_message("hit before the strike").is_empty()
	await _world.frames_until(_state_is(enemy, S.RECOVER), 20)
	assert_int(player.hits.size()).is_equal(1)
	assert_int(player.hits[0].amount).is_equal(15)
	assert_str(String(player.hits[0].kind)).is_equal(String(DamageInfo.ENEMY_MELEE))
	assert_int(player.health.current).is_equal(85)
	assert_bool(enemy.get_telegraph().visible).is_false()
	assert_bool(enemy.get_hitbox().is_active()).is_false()
	await _world.frames_until(func() -> bool: return attacks[0] == 2 and enemy.get_state() == S.RECOVER, 150)
	assert_int(attacks[0]).is_equal(2)
	assert_int(player.hits.size()).override_failure_message("one hit per attack").is_equal(2)


func test_the_strike_goes_the_way_of_the_player() -> void:
	# [player offset, check on the strike area]
	for offset: Vector2 in [Vector2(16, 0), Vector2(-16, 0), Vector2(0, -16), Vector2(0, 16)]:
		var player := _world.add_player(HOME + offset)
		var enemy := _world.add_brawler(HOME, {"wind_up_seconds": 0.05})
		await _world.frames_until(func() -> bool: return player.hits.size() == 1, 40)
		assert_int(player.hits.size()).override_failure_message("no hit at %s" % offset).is_equal(1)
		var centre := Vector2(enemy.get_strike_area().get_center()) - Enemy.STRIKE_ANCHOR
		assert_float(centre.normalized().dot(offset.normalized())).override_failure_message(str(offset)).is_equal_approx(1.0, 0.001)
		assert_bool(enemy.get_sprite().flip_h).is_equal(offset.x < 0.0)
		player.free()
		enemy.free()


func test_the_wind_up_is_abandoned_when_the_player_stops_being_targetable() -> void:
	var player := _world.add_player(HOME + Vector2(16, 0))
	var enemy := _world.add_brawler(HOME)
	await _world.frames_until(_state_is(enemy, S.WIND_UP), 10)
	await _world.frames(10)
	player.targetable = false
	await _world.frames(2)
	assert_int(enemy.get_state()).is_equal(S.CHASE)
	assert_bool(enemy.get_telegraph().visible).is_false()
	await _world.frames(60)
	assert_int(enemy.get_state()).override_failure_message("winds up on an untargetable player").is_equal(S.CHASE)
	assert_array(player.hits).is_empty()


# --- Taking hits ----------------------------------------------------------------------------------------

func test_light_hits_push_heavy_hits_interrupt_the_wind_up() -> void:
	_world.add_player(HOME + Vector2(16, 0))
	var enemy := _world.add_brawler(HOME)
	var hitbox := _world.add_hitbox(HOME + BODY)
	await _world.frames_until(_state_is(enemy, S.WIND_UP), 10)
	assert_bool(await _world.swing(hitbox, 5)).is_true()
	assert_int(enemy.get_state()).override_failure_message("a light hit stopped the wind-up").is_equal(S.WIND_UP)
	assert_bool(await _world.swing(hitbox, 5, true)).is_true()
	assert_int(enemy.get_state()).is_equal(S.HURT)
	assert_bool(enemy.get_telegraph().visible).is_false()
	assert_int(enemy.get_health().current).is_equal(40)


func test_it_takes_hits_staggers_once_and_is_feedable_while_staggered() -> void:
	var enemy := _world.add_brawler(HOME, {"stagger_seconds": 0.3})
	var hitbox := _world.add_hitbox(HOME + BODY)
	await _world.frames(2)
	assert_bool(await _world.swing(hitbox, 10)).is_true()
	assert_int(enemy.get_health().current).is_equal(40)
	assert_int(enemy.get_state()).override_failure_message("a hit wakes it").is_equal(S.CHASE)
	assert_bool(enemy.is_in_group(Enemy.ENGAGED_GROUP)).is_true()
	await _world.frames(2)
	assert_bool(enemy.get_feedable().available).override_failure_message("aware: not feedable").is_false()
	await _world.swing(hitbox, 10)
	await _world.swing(hitbox, 10)
	assert_int(enemy.get_state()).is_equal(S.CHASE)
	await _world.swing(hitbox, 10)
	assert_int(enemy.get_health().current).is_equal(10)
	assert_int(enemy.get_state()).is_equal(S.STAGGERED)
	var looks := EnemyLook.textures(enemy.head_colour, enemy.body_colour, enemy.hand_colour)
	# M14 §4D H6: the staggered look leaned by whole-pixel rows (a texture made from it), never the lying pose.
	assert_str(String(enemy.get_visuals().get_pose())).is_equal(String(EnemyLook.STAGGERED))
	assert_dict(enemy.get_visuals().get_stagger_pose()).is_not_empty()
	assert_object(enemy.get_sprite().texture).is_not_same(looks[EnemyLook.DEFEATED])
	assert_vector(Vector2(enemy.get_sprite().texture.get_size())).is_equal(Vector2(looks[EnemyLook.STAGGERED].get_size()))
	await _world.frames(2)
	assert_bool(enemy.get_feedable().available).is_true()
	await _world.frames_until(_state_is(enemy, S.CHASE), 40)
	assert_int(enemy.get_state()).is_equal(S.CHASE)
	await _world.frames(2)
	assert_bool(enemy.get_feedable().available).is_false()
	await _world.swing(hitbox, 5)
	assert_int(enemy.get_state()).override_failure_message("staggered twice").is_equal(S.CHASE)


# --- Defeat ---------------------------------------------------------------------------------------------

func test_damage_defeats_it_once_and_takes_it_out_of_every_group() -> void:
	var enemy := _world.add_brawler(HOME)
	var hitbox := _world.add_hitbox(HOME + BODY)
	var sent: Array[int] = [0]
	enemy.defeated.connect(func() -> void: sent[0] += 1)
	await _world.frames(2)
	await _world.swing(hitbox, 25, true)
	assert_int(enemy.get_state()).is_equal(S.HURT)
	await _world.swing(hitbox, 25)
	assert_int(enemy.get_state()).is_equal(S.DEFEATED)
	assert_bool(enemy.is_defeated()).is_true()
	assert_int(sent[0]).is_equal(1)
	await _assert_defeated_and_out(enemy)
	await _world.frames(2)
	assert_bool(enemy.get_hurtbox().monitoring).is_false()
	assert_int(enemy.collision_layer).is_equal(0)
	assert_int(enemy.collision_mask).is_equal(0)
	assert_bool(await _world.swing(hitbox, 10)).override_failure_message("hit while defeated").is_false()
	assert_int(sent[0]).is_equal(1)


func test_feeding_on_a_staggered_enemy_freezes_then_defeats_it() -> void:
	var player := _world.add_player(HOME + Vector2(300, 0))
	player.targetable = false
	var enemy := _world.add_brawler(HOME, {"stagger_seconds": 0.5})
	var hitbox := _world.add_hitbox(HOME + BODY)
	var sent: Array[int] = [0]
	enemy.defeated.connect(func() -> void: sent[0] += 1)
	await _world.frames(2)
	await _world.swing(hitbox, 35)
	assert_int(enemy.get_state()).is_equal(S.STAGGERED)
	await _world.frames(2)
	var feedable := enemy.get_feedable()
	assert_bool(feedable.begin(player)).is_true()
	var left := enemy.get_brain().time_left()
	await _world.frames(40)
	assert_int(enemy.get_state()).override_failure_message("the stagger ran out while being fed").is_equal(S.STAGGERED)
	assert_float(enemy.get_brain().time_left()).is_equal(left)
	assert_bool(feedable.available).override_failure_message("unavailable mid-feeding").is_true()
	assert_bool(feedable.finish()).is_true()
	assert_int(enemy.get_state()).is_equal(S.DEFEATED)
	assert_int(sent[0]).is_equal(1)
	await _assert_defeated_and_out(enemy)


func test_a_cancelled_feeding_leaves_a_stagger_its_remaining_time() -> void:
	var player := _world.add_player(HOME + Vector2(300, 0))
	player.targetable = false
	var enemy := _world.add_brawler(HOME, {"stagger_seconds": 1.0})
	var hitbox := _world.add_hitbox(HOME + BODY)
	await _world.frames(2)
	await _world.swing(hitbox, 40)
	await _world.frames(2)
	enemy.get_feedable().begin(player)
	var left := enemy.get_brain().time_left()
	await _world.frames(30)
	enemy.get_feedable().cancel()
	assert_int(enemy.get_state()).is_equal(S.STAGGERED)
	assert_float(enemy.get_brain().time_left()).is_equal(left)


func test_an_unaware_enemy_is_feedable_and_a_cancel_makes_it_notice() -> void:
	var player := _world.add_player(HOME + Vector2(14, 0))
	player.targetable = false
	var enemy := _world.add_brawler(HOME)
	await _world.frames(2)
	var feedable := enemy.get_feedable()
	assert_bool(feedable.available).override_failure_message("unaware: feedable").is_true()
	assert_bool(feedable.begin(player)).is_true()
	feedable.cancel()
	assert_int(enemy.get_state()).is_equal(S.CHASE)
	assert_bool(enemy.is_in_group(Enemy.ENGAGED_GROUP)).is_true()
	await _world.frames(2)
	assert_bool(feedable.available).is_false()


func test_feeding_on_an_unaware_enemy_defeats_it() -> void:
	var player := _world.add_player(HOME + Vector2(14, 0))
	player.targetable = false
	var enemy := _world.add_brawler(HOME)
	await _world.frames(2)
	enemy.get_feedable().begin(player)
	await _world.frames(5)
	assert_int(enemy.get_state()).is_equal(S.IDLE)
	enemy.get_feedable().finish()
	assert_bool(enemy.is_defeated()).is_true()
	await _assert_defeated_and_out(enemy)


func _assert_defeated_and_out(enemy: Enemy) -> void:
	var looks := EnemyLook.textures(enemy.head_colour, enemy.body_colour, enemy.hand_colour)
	assert_str(String(enemy.get_visuals().get_pose())).is_equal(String(EnemyLook.DEFEATED))
	# M14 §4G F1: it goes down over a short fall (EnemyFallLook), then lies in the defeated pose.
	await _world.frames_until(func() -> bool: return not enemy.get_visuals().is_falling(), 60)
	if enemy.get_down_kind() == Enemy.DOWN_DRAINED:
		# QA S3: a feed's victim lies in the pale drained palette, the same lying figure.
		assert_bool(enemy.get_visuals().is_drained_look()).is_true()
		assert_vector(enemy.get_sprite().texture.get_size()).is_equal(looks[EnemyLook.DEFEATED].get_size())
	else:
		assert_object(enemy.get_sprite().texture).is_same(looks[EnemyLook.DEFEATED])
	assert_bool(enemy.is_in_group(Enemy.GROUP)).is_false()
	assert_bool(enemy.is_in_group(Enemy.ENGAGED_GROUP)).is_false()
	assert_bool(enemy.get_feedable().is_in_group(Feedable.GROUP)).is_false()
	assert_bool(enemy.get_feedable().available).is_false()
	assert_bool(enemy.get_hitbox().is_active()).is_false()
	assert_bool(enemy.get_telegraph().visible).is_false()
	assert_array(get_tree().get_nodes_in_group(Enemy.GROUP)).not_contains([enemy])


# --- Enhanced Senses ------------------------------------------------------------------------------------

func test_senses_rim_the_wind_up_and_the_stagger_only() -> void:
	_senses = EnhancedSenses.new()
	get_tree().root.add_child(_senses)
	var player := _world.add_player(HOME + Vector2(16, 0))
	var enemy := _world.add_brawler(HOME, {"stagger_seconds": 0.3})
	await _world.frames(2)
	assert_array(_senses.get_rims(enemy)).override_failure_message("rim while idle").is_empty()
	await _world.frames_until(_state_is(enemy, S.WIND_UP), 10)
	var rims := _senses.get_rims(enemy)
	assert_int(rims.size()).is_equal(1)
	var wind_up := EnemyLook.image(EnemyLook.WIND_UP, enemy.head_colour, enemy.body_colour, enemy.hand_colour)
	assert_object(rims[0].drawn_rect.size).override_failure_message("the rim must read the wind-up pose") \
			.is_equal(Vector2(wind_up.get_used_rect().size))
	await _world.frames_until(_state_is(enemy, S.ATTACK), 60)
	assert_array(_senses.get_rims(enemy)).override_failure_message("rim left after the wind-up").is_empty()
	player.targetable = false
	var hitbox := _world.add_hitbox(HOME + BODY)
	await _world.swing(hitbox, 40)
	assert_int(enemy.get_state()).is_equal(S.STAGGERED)
	assert_int(_senses.get_rims(enemy).size()).is_equal(1)
	await _world.frames_until(_state_is(enemy, S.CHASE), 40)
	assert_array(_senses.get_rims(enemy)).override_failure_message("rim left after the stagger").is_empty()
