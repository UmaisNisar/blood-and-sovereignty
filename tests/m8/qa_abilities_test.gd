extends GdUnitTestSuite
## QA M8: Adrian's dash and abilities in the real game (the arena, entered through the yard's door), with
## injected key events and, in the controller test, simulated gamepad events (InputEventJoypadButton and
## InputEventJoypadMotion through Input.parse_input_event; no physical controller is connected or claimed).
## Blood Veil (M14: it replaced the dash and Shadow Step), Enhanced Senses (free since M14 F2) and its combat rims,
## input latency in physics frames, and the same actions from the gamepad bindings. (Blood Bolt and Adrian's Blood
## went with M14 §4C, G2 and G3.) Saves: user://test_saves/qa_m8_abilities.

const Session := preload("res://tests/m8/qa_session_m8.gd")
const Driver := preload("res://tests/m8/qa_driver_m8.gd")
const S := EnemyBrain.State
const SAVE_DIR := "user://test_saves/qa_m8_abilities"
## The west pillar (2 x 2 tiles) and the brawler below-left of it.
const PILLAR_LEFT := 160.0

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(_d.error.is_empty())
	_ok(await _d.street_to_arena())


func after_test() -> void:
	await _s.stop()


# --- Blood Bolt -------------------------------------------------------------------------------------------

# --- Blood Veil (M14 plan E1: it replaced the dash and Shadow Step) ---------------------------------------

func test_blood_veil_passes_a_brawler_not_a_pillar_is_free_and_waits_its_cooldown() -> void:
	var near := _d.enemy("Brawler")
	_d.player().place_at(near.global_position + Vector2(-20, 0), Vector2i.RIGHT)
	var start: Vector2 = _d.player().global_position
	var brawler_start: Vector2 = near.global_position
	await _d.tap(Driver.KEY_DASH)
	assert_array(_d.health().invulnerable_reasons()).contains([BloodVeil.INVULNERABILITY])
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() != Player.State.DASH, "the veil to end"))
	await _d.physics_frames(3)
	assert_float(_d.player().global_position.x - start.x).is_between(64.0, 73.0)
	var passed: float = _d.player().global_position.x - near.global_position.x
	assert_float(passed).override_failure_message("the brawler was carried ahead of the veil").is_greater(10.0)
	assert_float(near.global_position.distance_to(brawler_start)).is_less(8.0)
	assert_bool(_d.feet_overlap(CombatLayers.PLAYER_BODY_MASK)).is_false()
	# Inside its 2.5 s cooldown (M14 F2): no veil.
	await _d.tap(Driver.KEY_DASH)
	assert_int(_d.player().get_state()).is_not_equal(Player.State.DASH)
	# A veil that would end on the brawler chooses free floor short of it. The brawler is chasing by now and may
	# step onto that spot during the 0.22 s travel (Shadow Step was instant): then he reforms passing through it
	# (the body ignores enemies until clear), never stuck.
	_ok(await _d.wait_until(_veil().is_ready, "the cooldown", 4000))
	_d.player().place_at(near.global_position + Vector2(-72, 0), Vector2i.RIGHT)
	var chosen: Array[bool] = []
	var on_veiled := func(from: Vector2, to: Vector2) -> void:
		chosen.append(to.x < near.global_position.x and not BodyQuery.overlaps(_d.player(),
				_d.player().get_feet_shape(), to - from, CombatLayers.PLAYER_BODY_MASK))
	_veil().veiled.connect(on_veiled)
	await _d.tap(Driver.KEY_DASH)
	_veil().veiled.disconnect(on_veiled)
	assert_array(chosen).is_equal([true])
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() != Player.State.DASH, "the veil to end"))
	assert_bool(_d.feet_overlap(CombatLayers.PLAYER_BODY_MASK)
			and _d.player().collision_mask != BloodVeil.MIST_MASK).override_failure_message("stuck in the brawler") \
			.is_false()
	# At the west pillar (x 160-192): never through it to the floor beyond, never inside it.
	_ok(await _d.wait_until(_veil().is_ready, "the cooldown", 4000))
	_d.player().place_at(Vector2(140, 208), Vector2i.RIGHT)
	await _d.physics_frames(1)
	await _d.tap(Driver.KEY_DASH)
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() != Player.State.DASH, "the veil to end"))
	assert_float(_d.player().global_position.x).is_less(PILLAR_LEFT)
	assert_bool(_d.feet_overlap(CombatLayers.WORLD)).is_false()
	_ok(await _d.wait_until(func() -> bool: return _d.player().collision_mask == CombatLayers.PLAYER_BODY_MASK,
			"the body to collide with enemies again", 2000))
	# At 0 Blood it still veils (M14 F2), and spends nothing.
	_ok(await _d.wait_until(_veil().is_ready, "the cooldown", 4000))
	_d.player().place_at(start, Vector2i.RIGHT)  # free floor ahead, as at the first veil
	await _d.physics_frames(1)
	var free_veils: Array[Vector2] = []
	var on_free := func(_from: Vector2, to: Vector2) -> void: free_veils.append(to)
	_veil().veiled.connect(on_free)
	await _d.tap(Driver.KEY_DASH)
	_veil().veiled.disconnect(on_free)
	assert_int(free_veils.size()).override_failure_message("no veil at 0 Blood").is_equal(1)
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() != Player.State.DASH, "the veil to end"))


# --- Enhanced Senses --------------------------------------------------------------------------------------

func test_senses_are_free_turn_on_at_zero_and_stay_on_until_toggled_off() -> void:
	# M14 F2 (owner): no Blood cost, no drain, no time limit (M8's drain of 1 Blood a second is gone).
	await _d.press(Driver.KEY_SENSES)
	assert_bool(_d.senses().is_active()).override_failure_message("Senses refused at 0 Blood").is_true()
	await _d.frames(240)  # four seconds on
	assert_bool(_d.senses().is_active()).is_true()
	await _d.press(Driver.KEY_SENSES)
	assert_bool(_d.senses().is_active()).is_false()
	assert_array(_d.senses_events).is_equal([true, false])


func test_with_senses_on_a_wind_up_and_a_stagger_are_rimmed() -> void:
	var near := _d.enemy("Brawler")
	await _d.press(Driver.KEY_SENSES)
	assert_bool(_d.senses().is_active()).is_true()
	_d.player().place_at(near.global_position + Vector2(40, 0), Vector2i.LEFT)
	assert_array(_d.senses().get_rims(near)).is_empty()
	_ok(await _d.wait_state(near, S.WIND_UP, 4000))
	assert_int(_d.senses().get_rims(near).size()).is_equal(1)
	_ok(await _d.wait_state(near, S.ATTACK, 2000))
	assert_array(_d.senses().get_rims(near)).override_failure_message("a rim left after the wind-up").is_empty()
	# Staggered (a hit, 50 -> 25, then one swing, 15): rimmed while it lasts. (The hit was a Blood Bolt until M14
	# §4C removed it; a direct hit of the same 25 stands in for it.)
	_ok(await _d.wait_state(near, S.RECOVER, 2000))
	_d.player().place_at(near.global_position + Vector2(16, 0), Vector2i.LEFT)
	near.get_health().take_damage(DamageInfo.make(25, Vector2.LEFT, 0.0, DamageInfo.MELEE))
	_ok(await _d.wait_until(func() -> bool: return near.get_health().current == 25, "the hit", 2000))
	_d.player().place_at(near.global_position + Vector2(14, 0), Vector2i.LEFT)
	await _d.tap(Driver.KEY_ATTACK)
	_ok(await _d.wait_state(near, S.STAGGERED, 2000))
	assert_int(_d.senses().get_rims(near).size()).is_equal(1)
	assert_bool(_d.senses().is_active()).is_true()
	# Shown while Adrian stands over the figure (enemy tells are not hidden by characters, unlike clues).
	_d.player().place_at(near.global_position + Vector2(0, 8), Vector2i.UP)  # in front of it, drawn over it
	_ok(await _d.senses_settled(1.0))
	await _d.frames(2)
	var rim: SensesRim = _d.senses().get_rims(near)[0]
	assert_bool(rim.is_covered(_d.senses().character_rects())).override_failure_message("Adrian does not overlap it") \
			.is_true()
	assert_bool(rim.rim.visible).override_failure_message("the stagger's rim is hidden under Adrian").is_true()


# --- Responsiveness ---------------------------------------------------------------------------------------

func test_input_latency_in_physics_frames_and_a_buffered_combo() -> void:
	var attack: Array[int] = []
	var dash: Array[int] = []
	for i: int in 5:
		_d.player().place_at(Driver.ARENA_ENTRY + Vector2(0, 40), Vector2i.DOWN)
		await _d.physics_frames(30)  # the chain resets and the cooldowns are over
		await _d.tree.physics_frame
		_d.key(Driver.KEY_ATTACK, true)
		attack.append(await _d.physics_frames_until(func() -> bool: return _d.melee().get_hitbox().is_active(), 30))
		_d.key(Driver.KEY_ATTACK, false)
		_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() == Player.State.IDLE, "the swing"))
		_ok(await _d.wait_until(_veil().is_ready, "the veil's cooldown", 3000))  # 1.6 s since M14
		await _d.physics_frames(2)
		var feet: Vector2 = _d.player().global_position
		await _d.tree.physics_frame
		_d.key(Driver.KEY_DASH, true)
		dash.append(await _d.physics_frames_until(func() -> bool: return _d.player().global_position != feet, 30))
		_d.key(Driver.KEY_DASH, false)
		_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() == Player.State.IDLE, "the dash"))
	print("QA_M8_LATENCY attack press -> hitbox active (physics frames): %s; dash press -> moving: %s" % [attack, dash])
	for frames: int in attack:
		assert_int(frames).is_between(0, 5)
	for frames: int in dash:
		assert_int(frames).is_between(0, 2)
	# A press during swing 1 starts swing 2 the frame swing 1 ends (0.28 s, 17 frames): no idle gap.
	await _d.physics_frames(30)
	await _d.tree.physics_frame
	var base: int = _d.melee().combo.swings
	await _d.tap(Driver.KEY_ATTACK)
	var first: int = Engine.get_physics_frames()
	await _d.physics_frames(4)
	await _d.tap(Driver.KEY_ATTACK)
	var second := await _d.physics_frames_until(func() -> bool: return _d.melee().combo.swings >= base + 2, 30)
	var gap: int = Engine.get_physics_frames() - first
	print("QA_M8_LATENCY buffered second swing began %d physics frames after the first press" % gap)
	assert_int(second).is_not_equal(-1)
	assert_int(gap).is_between(14, 19)
	assert_int(_d.player().get_state()).is_equal(Player.State.ATTACK)


# --- Controller (simulated gamepad events) ----------------------------------------------------------------

func test_the_same_actions_from_simulated_gamepad_events() -> void:
	var near := _d.enemy("Brawler")
	# Left stick right: he walks right.
	_d.player().place_at(Driver.ARENA_ENTRY, Vector2i.DOWN)
	var feet: Vector2 = _d.player().global_position
	_d.pad_axis(JOY_AXIS_LEFT_X, 1.0)
	await _d.physics_frames(20)
	_d.pad_axis(JOY_AXIS_LEFT_X, 0.0)
	await _d.physics_frames(4)
	assert_float(_d.player().global_position.x - feet.x).is_greater(10.0)
	assert_int(_d.player().facing.x).is_equal(1)
	# RT (axis 5): Blood Veil, about 72 px along the facing, free since M14 F2 (LB's Shadow Step is gone).
	feet = _d.player().global_position
	await _d.pad_tap_axis(Driver.PAD_DASH_AXIS)
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() == Player.State.IDLE, "the veil"))
	assert_float(_d.player().global_position.x - feet.x).is_between(64.0, 73.0)
	# (RB, button 10, was the Blood Bolt until M14 §4C; a direct hit of its 25 stands in for it.)
	_d.player().place_at(near.global_position + Vector2(-40, 0), Vector2i.RIGHT)
	near.get_health().take_damage(DamageInfo.make(25, Vector2.RIGHT, 0.0, DamageInfo.MELEE))
	_ok(await _d.wait_until(func() -> bool: return near.get_health().current == 25, "the hit", 2000))
	# X (button 2): a swing that lands, 25 -> 15, staggered.
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() == Player.State.IDLE, "idle"))
	_d.player().place_at(near.global_position + Vector2(-14, 0), Vector2i.RIGHT)
	await _d.pad_tap_button(Driver.PAD_ATTACK)
	_ok(await _d.wait_state(near, S.STAGGERED, 2000))
	# LT (axis 4) held: feeding.
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() == Player.State.IDLE, "the swing"))
	_d.player().place_at(near.global_position + Vector2(-12, 0), Vector2i.RIGHT)
	await _d.physics_frames(2)
	_ok(await _d.feed_on(near, true))
	assert_bool(GameState.has_flag(Driver.FED_FLAG)).is_true()


# --- Helpers ----------------------------------------------------------------------------------------------

func _veil() -> BloodVeil:
	return _d.player().get_node(^"BloodVeil") as BloodVeil


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()
