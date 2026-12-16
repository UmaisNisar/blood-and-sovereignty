extends GdUnitTestSuite
## QA M8: the arena (loc_demo_arena) in the real game (core/main/main.tscn with the real SceneRouter, player,
## brawlers, HUD, combat feedback and debug menu), played with injected key events (tests/m8/qa_driver_m8.gd).
## The roadmap's arena Done-when, melee hit detection, the brawler's behaviour, the combat clock and the hitbox
## overlay, and frame times with both brawlers engaged. `place_at` puts Adrian beside a target between steps
## (as QA M5–M7 did); locations change only through real doors. Enemies are never moved, except in the line of
## sight test, which says so. Saves: user://test_saves/qa_m8_arena (never user://saves).

const Session := preload("res://tests/m8/qa_session_m8.gd")
const Driver := preload("res://tests/m8/qa_driver_m8.gd")
const S := EnemyBrain.State
const SAVE_DIR := "user://test_saves/qa_m8_arena"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(_d.error.is_empty())
	_ok(await _d.street_to_arena())


func after_test() -> void:
	await _s.stop()


# --- The Done-when ----------------------------------------------------------------------------------------

func test_the_arena_done_when_defeat_both_with_melee_dash_and_bolt_and_feed_on_one() -> void:
	var near := _d.enemy("Brawler")  # (160, 296)
	var far := _d.enemy("Brawler2")  # (480, 296)
	assert_int(_d.tree.get_nodes_in_group(Enemy.GROUP).size()).is_equal(2)
	assert_int(_d.health().current).is_equal(100)
	assert_array(_d.engaged()).is_empty()
	_d.watch_bounds(Driver.ARENA_FLOOR)

	# A hit of 25 on the far brawler from 100 px (outside the 96 px aggro). Until M14 §4C this was a Blood Bolt (20
	# Blood, 25 damage); the Bolt and Adrian's Blood are gone, so a direct hit of the same 25 stands in for it.
	_d.player().place_at(far.global_position + Vector2(-100, 0), Vector2i.RIGHT)
	_ranged_hit(far, 25, Vector2.RIGHT)
	_ok(await _d.wait_until(func() -> bool: return far.get_health().current < 50, "the hit to land", 3000))
	assert_int(far.get_health().current).is_equal(25)
	assert_int(far.get_state()).is_equal(S.HURT)
	assert_bool(far.is_in_group(Enemy.ENGAGED_GROUP)).is_true()
	_assert_hud()

	# It comes for him and winds up; a dash away (L, aim left) takes him out of the strike.
	_ok(await _d.wait_state(far, S.WIND_UP, 6000))
	var before: int = _d.health().current
	_d.key(KEY_A, true)
	await _d.tap(Driver.KEY_DASH)
	_d.key(KEY_A, false)
	_ok(await _d.wait_state(far, S.RECOVER, 3000))
	assert_int(_d.health().current).override_failure_message("the dash did not avoid the strike").is_equal(before)

	# The combo finishes it: 25 -> 15 (staggered, at the threshold) -> 5 -> 0.
	_ok(await _combo_until(far, far.is_defeated, Vector2i.RIGHT))
	assert_bool(far.is_defeated()).is_true()
	assert_bool(far.is_in_group(Enemy.ENGAGED_GROUP) or far.is_in_group(Enemy.GROUP)).is_false()

	# The near brawler: Adrian stands and takes two strikes (100 -> 70), bolts it (Blood 80 -> 60: the veil above is
	# free since M14 F2; it cost 15 before; 50 -> 25),
	# one swing staggers it (15, the threshold), then feeding (a press of F since M14 F4) defeats it: +40 Blood,
	# +25 Health.
	_d.player().place_at(near.global_position + Vector2(60, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return near.get_state() == S.CHASE, "the near brawler to aggro"))
	_ok(await _d.wait_until(func() -> bool: return _d.health().current <= 70, "two strikes", 8000))
	assert_int(_d.health().current).is_equal(70)
	_ok(await _d.wait_state(near, S.RECOVER, 2000))
	_d.player().place_at(near.global_position + Vector2(20, 0), Vector2i.LEFT)
	_ranged_hit(near, 25, Vector2.LEFT)  # the second Blood Bolt until M14
	_ok(await _d.wait_until(func() -> bool: return near.get_health().current == 25, "the second hit", 2000))
	_ok(await _combo_until(near, func() -> bool: return near.get_state() == S.STAGGERED, Vector2i.LEFT))
	assert_int(near.get_health().current).is_equal(15)
	await _d.physics_frames(2)  # the enemy refreshes `available` in its own next physics step
	assert_bool(near.get_feedable().available).is_true()
	assert_bool(GameState.has_flag(Driver.FED_FLAG)).is_false()
	var hp: int = _d.health().current
	_ok(await _walk_into_reach(near))
	_ok(await _d.feed_on(near))
	assert_int(_d.health().current).is_equal(hp + 25)
	assert_bool(GameState.has_flag(Driver.FED_FLAG)).is_true()
	assert_bool(near.is_defeated()).is_true()
	assert_int(near.get_state()).is_equal(S.DEFEATED)

	# Both down, nobody engaged, the HUD shows the Health and Blood now.
	assert_array(_d.tree.get_nodes_in_group(Enemy.GROUP)).is_empty()
	await _d.physics_frames(2)
	assert_array(_d.engaged()).is_empty()
	_assert_hud()
	assert_array(Array(_d.out_of_bounds)).is_empty()


# --- Melee hit detection ----------------------------------------------------------------------------------

func test_a_swing_out_of_reach_misses_and_a_full_chain_deals_10_10_20() -> void:
	var far := _d.enemy("Brawler2")
	# 40 px away: the first swing's active window ends long before the brawler walks into reach (25 px).
	_d.player().place_at(far.global_position + Vector2(-40, 0), Vector2i.RIGHT)
	await _d.tap(Driver.KEY_ATTACK)
	_ok(await _d.wait_until(func() -> bool: return not _d.melee().combo.is_swinging(), "the swing to end", 2000))
	assert_int(far.get_health().current).override_failure_message("a swing at 40 px landed").is_equal(50)
	assert_array(_hits_on("Brawler2")).is_empty()
	# In the punish window after its strike (the 0.55 s wind-up beats a 3-swing chain started with it), one
	# press per swing, each buffered during the one before: 50 -> 40 -> 30 -> 10 (staggered).
	_ok(await _d.wait_state(far, S.RECOVER, 6000))
	_d.player().place_at(far.global_position + Vector2(-14, 0), Vector2i.RIGHT)
	_d.hits.clear()
	for step: int in 3:
		_ok(await _d.wait_until(func() -> bool: return _d.melee().combo.step == step, "swing %d" % step, 1000))
		await _d.physics_frames(4)
		await _d.tap(Driver.KEY_ATTACK)
	_ok(await _d.wait_until(func() -> bool: return not _d.melee().combo.is_swinging(), "the chain to end", 3000))
	assert_array(_hits_on("Brawler2")).is_equal([[10, false], [10, false], [20, true]])
	assert_int(far.get_health().current).is_equal(10)
	assert_int(far.get_state()).is_equal(S.STAGGERED)


func test_the_heavy_third_interrupts_a_wind_up_and_a_light_hit_does_not() -> void:
	var near := _d.enemy("Brawler")
	_d.player().place_at(near.global_position + Vector2(60, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return near.get_state() == S.CHASE and _d.gap(near) <= 32.0,
			"the brawler 32 px away"))
	# Swings 1 and 2 aimed up (W held) hit nothing; the third, aimed at it (A held), lands in its wind-up.
	_d.key(KEY_W, true)
	await _d.tap(Driver.KEY_ATTACK)
	await _d.physics_frames(5)
	await _d.tap(Driver.KEY_ATTACK)
	_ok(await _d.wait_until(func() -> bool: return _d.melee().combo.step == 2, "the second swing", 1000))
	_d.key(KEY_W, false)
	_d.key(KEY_A, true)
	await _d.physics_frames(4)
	await _d.tap(Driver.KEY_ATTACK)
	_ok(await _d.wait_until(func() -> bool: return _d.melee().combo.step == 3, "the third swing", 1000))
	_d.key(KEY_A, false)
	var state_at_heavy: Array[S] = [S.IDLE]
	_ok(await _d.wait_until(func() -> bool:
		if near.get_health().current == 50:
			state_at_heavy[0] = near.get_state()
		return near.get_health().current < 50, "the heavy hit", 2000))
	assert_int(state_at_heavy[0]).override_failure_message("the heavy hit did not land during a wind-up") \
			.is_equal(S.WIND_UP)
	assert_array(_hits_on("Brawler")).is_equal([[20, true]])
	assert_int(near.get_health().current).is_equal(30)
	assert_int(near.get_state()).is_equal(S.HURT)

	# The next wind-up: one light swing lands (30 -> 20) and the wind-up goes on to its strike.
	_ok(await _d.wait_state(near, S.WIND_UP, 4000))
	_d.player().place_at(near.global_position + Vector2(16, 0), Vector2i.LEFT)
	await _d.tap(Driver.KEY_ATTACK)
	_ok(await _d.wait_until(func() -> bool: return near.get_health().current < 30, "the light hit", 1000))
	assert_int(near.get_health().current).is_equal(20)
	assert_int(near.get_state()).is_equal(S.WIND_UP)
	var feet: Vector2 = _d.player().global_position
	_ok(await _d.wait_until(func() -> bool: return _d.health().current < 100, "the strike after the light hit", 2000))
	# Taking a hit: 15 off, knocked back away from the brawler, briefly HURT.
	assert_int(_d.health().current).is_equal(85)
	assert_int(_d.player().get_state()).is_equal(Player.State.HURT)
	_ok(await _d.wait_until(func() -> bool: return _d.player().get_state() != Player.State.HURT, "the hitstun"))
	assert_float(_d.player().global_position.x - feet.x).override_failure_message("no knockback").is_greater(3.0)
	# Each swing landed once, however many frames its hitbox overlapped.
	assert_array(_hits_on("Brawler")).is_equal([[20, true], [10, false]])


# --- The brawler's behaviour ------------------------------------------------------------------------------

func test_every_strike_follows_a_visible_wind_up_and_a_dash_in_the_wind_up_avoids_it() -> void:
	var near := _d.enemy("Brawler")
	var log: Array[Array] = []
	near.state_changed.connect(func(state: S) -> void:
		log.append([state, Engine.get_physics_frames(), near.get_telegraph().visible]))
	_d.player().place_at(near.global_position + Vector2(60, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return _d.health().current <= 70, "two strikes", 8000))
	# A veil (M14: Blood Veil replaced the dash) in the last frames of the next wind-up, left through the brawler:
	# the strike misses, and on any frame the strike overlapped him he was invulnerable. M8 also required that the
	# strike overlapped the dashing player (the dash's 36 px at a constant speed stayed in it); the veil leaves the
	# strike area before the strike is live (an M14 run going left had no overlapping frame), so the
	# i-frames under an overlapping real Hitbox are proven in tests/m14/combat_veil_scene_test.gd instead.
	_ok(await _d.wait_until(func() -> bool:
		return near.get_state() == S.WIND_UP and near.get_brain().time_left() <= 0.05, "a wind-up's end", 4000))
	var exposed: Array[bool] = [false]
	var check := func() -> void:
		if near.get_state() == S.ATTACK and (_d.player().get_node(^"Hurtbox") as Area2D).overlaps_area(near.get_hitbox()):
			exposed[0] = exposed[0] or not _d.health().is_invulnerable()
	_d.tree.physics_frame.connect(check)
	var hits_before: int = _d.hits.size()
	_d.key(KEY_A, true)
	await _d.tap(Driver.KEY_DASH)
	_ok(await _d.wait_state(near, S.RECOVER, 2000))
	_d.key(KEY_A, false)
	_d.tree.physics_frame.disconnect(check)
	assert_bool(exposed[0]).override_failure_message("the strike overlapped him while hittable").is_false()
	assert_int(_d.health().current).override_failure_message("the veil did not avoid the strike").is_equal(70)
	# No hit is reported either (no flash, shake or knockback on an invulnerable player).
	assert_array(_d.hits.slice(hits_before)).is_empty()
	# Every ATTACK came straight after a WIND_UP of 0.55 s (33 frames), with the telegraph shown.
	var strikes: int = 0
	for i: int in log.size():
		if log[i][0] == S.ATTACK:
			strikes += 1
			assert_int(log[i - 1][0] if i > 0 else -1).is_equal(S.WIND_UP)
			assert_bool(log[i - 1][2]).override_failure_message("no telegraph during the wind-up").is_true()
			assert_int(log[i][1] - log[i - 1][1]).is_between(31, 36)
	assert_int(strikes).is_greater_equal(3)


func test_aggro_needs_line_of_sight_through_a_pillar() -> void:
	var near := _d.enemy("Brawler")
	# Setup: the brawler moved (once, before it ever acts) to just below the west pillar (x 160-192, y 192-224).
	near.global_position = Vector2(176, 250)
	_d.player().place_at(Vector2(176, 186), Vector2i.DOWN)
	await _d.physics_frames(2)
	assert_float(_d.gap(near)).is_less(96.0)
	assert_bool(near.has_line_of_sight(_d.player())).is_false()
	await _d.physics_frames(60)
	assert_int(near.get_state()).override_failure_message("it aggroed through the pillar").is_equal(S.IDLE)
	assert_array(_d.engaged()).is_empty()
	# Beside the pillar, about as far away: seen, and it aggroes.
	_d.player().place_at(Vector2(120, 200), Vector2i.DOWN)
	await _d.physics_frames(2)
	assert_bool(near.has_line_of_sight(_d.player())).is_true()
	_ok(await _d.wait_until(func() -> bool: return near.get_state() == S.CHASE, "aggro in sight", 1000))
	assert_bool(near.is_in_group(Enemy.ENGAGED_GROUP)).is_true()


func test_past_its_leash_it_walks_home_and_leaves_the_fight_inside_the_walls() -> void:
	var near := _d.enemy("Brawler")
	_d.watch_bounds(Driver.ARENA_FLOOR)
	_d.player().place_at(near.global_position + Vector2(60, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return near.get_state() == S.CHASE, "aggro"))
	_d.player().place_at(Vector2(600, 140), Vector2i.LEFT)
	_ok(await _d.wait_state(near, S.RETURN, 12000))
	assert_float(near.global_position.distance_to(near.get_home())).is_greater(199.0)
	assert_bool(near.is_in_group(Enemy.ENGAGED_GROUP)).is_true()
	_ok(await _d.wait_state(near, S.IDLE, 12000))
	assert_float(near.global_position.distance_to(near.get_home())).is_less_equal(2.0)
	assert_bool(near.is_in_group(Enemy.ENGAGED_GROUP)).is_false()
	assert_int(_d.enemy("Brawler2").get_state()).is_equal(S.IDLE)
	assert_array(Array(_d.out_of_bounds)).is_empty()


# --- The combat clock and the hitbox overlay (debug) ---------------------------------------------------------

func test_the_debug_combat_clock_counts_while_engaged_and_the_overlay_toggles() -> void:
	var near := _d.enemy("Brawler")
	_ok(await _open_combat_page())
	var idle_combat: int = _clock_seconds()
	assert_int(idle_combat).is_equal(0)
	_ok(await _d.close_debug())
	_d.player().place_at(near.global_position + Vector2(60, 0), Vector2i.LEFT)
	_ok(await _d.wait_until(func() -> bool: return not _d.engaged().is_empty(), "an engaged enemy"))
	_ok(await _open_combat_page())
	# The menu blocks Adrian (no strikes), and the brawler stays engaged: the clock keeps counting real time.
	var start: int = _clock_seconds()
	_ok(await _d.wait_until(func() -> bool: return _clock_seconds() >= start + 2, "two combat seconds", 6000))
	assert_bool(_d.debug_menu().get_combat_section().get_lines()[0].begins_with("Combat ")).is_true()
	assert_bool(_d.overlay().shown).is_false()
	_ok(await _d.press_button(_d.debug_menu().get_combat_section().get_button(&"overlay")))
	assert_bool(_d.overlay().shown).is_true()
	var drawn := _d.overlay().drawn_areas()
	assert_bool(drawn.has(_d.player().get_node(^"Hurtbox"))).is_true()
	assert_bool(drawn.has(near.get_hurtbox())).is_true()
	_ok(await _d.press_button(_d.debug_menu().get_combat_section().get_button(&"overlay")))
	assert_bool(_d.overlay().shown).is_false()
	assert_array(_d.overlay().drawn_areas()).is_empty()
	_ok(await _d.close_debug())


# --- Performance ------------------------------------------------------------------------------------------

func test_frame_times_with_both_brawlers_engaged() -> void:
	_d.health().set_invulnerable(&"qa_perf", true)  # so the fight runs for the whole measurement
	for who_name: String in ["Brawler", "Brawler2"]:
		var who := _d.enemy(who_name)
		_d.player().place_at(who.global_position + Vector2(0, -60), Vector2i.DOWN)
		_ok(await _d.wait_until(func() -> bool: return who.is_in_group(Enemy.ENGAGED_GROUP), "%s engaged" % who_name))
	_d.player().place_at(Vector2(320, 300), Vector2i.DOWN)
	var fighting := func() -> bool:
		return _d.enemy("Brawler").get_state() == S.WIND_UP or _d.enemy("Brawler2").get_state() == S.WIND_UP
	_ok(await _d.wait_until(fighting, "the fight", 10000))
	var times := await _measure(300)
	print("QA_M8_PERF arena both engaged: process avg %.3f ms max %.3f ms; physics avg %.3f ms max %.3f ms (%d frames)"
			% times)
	assert_int(_d.engaged().size()).is_equal(2)
	assert_float(times[0] + times[2]).is_less(16.6)


# --- Helpers ----------------------------------------------------------------------------------------------

## [amount, heavy] of every recorded hit on the enemy named `who`.
func _hits_on(who: String) -> Array:
	return _d.hits.filter(func(hit: Array) -> bool: return hit[3] == who).map(
			func(hit: Array) -> Array: return [hit[0], hit[1]])


func _open_combat_page() -> bool:
	await _d.press(KEY_F1)
	if _d.debug_menu() == null or not _d.debug_menu().is_open():
		return _d.fail("F1 did not open the debug menu")
	return await _d.press_button(_d.debug_menu().get_node(^"CombatPage") as Button)


## The combat seconds the Combat page shows ("Combat 42 s of 300 s (14%)").
func _clock_seconds() -> int:
	var line: String = _d.debug_menu().get_combat_section().get_lines()[0]
	var found := RegEx.create_from_string("^Combat (\\d+) s of \\d+ s \\(\\d+%\\)$").search(line)
	return int(found.get_string(1)) if found != null else -1


## [process avg, process max, physics avg, physics max] in ms, and the frame count, over `count` frames.
func _measure(count: int) -> Array:
	var process := PackedFloat64Array()
	var physics := PackedFloat64Array()
	for i: int in count:
		await _d.tree.process_frame
		process.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	return [_avg(process), _max(process), _avg(physics), _max(physics), count]


func _avg(values: PackedFloat64Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / maxf(1.0, values.size())


func _max(values: PackedFloat64Array) -> float:
	var top: float = 0.0
	for v: float in values:
		top = maxf(top, v)
	return top

## Stands beside `target` (14 px on the side `side` points away from), and attacks with real K presses, one
## per swing (buffered), until `done` or 9 swings.
func _combo_until(target: Enemy, done: Callable, side: Vector2i) -> bool:
	for i: int in 9:
		if bool(done.call()):
			return true
		if _d.gap(target) > 16.0:
			_d.player().place_at(target.global_position - Vector2(side) * 14.0, side)
			await _d.physics_frames(1)
		await _d.tap(Driver.KEY_ATTACK)
		await _d.wait_until(func() -> bool: return not _d.melee().combo.is_swinging() or bool(done.call()),
				"the swing to end", 2000)
	return bool(done.call()) or _d.fail("%s: not done after 9 swings (Health %d, state %s)" % [target.name,
			target.get_health().current, S.keys()[target.get_state()]])


## Walks toward `target` until its feet are within 16 px (the feed reach is 20).
func _walk_into_reach(target: Enemy) -> bool:
	if _d.gap(target) <= 16.0:
		return true
	var toward: Vector2 = target.global_position - _d.player().global_position
	var code: Key = KEY_D if toward.x > 0.0 else KEY_A
	return await _d.hold_key_until(code, func() -> bool: return _d.gap(target) <= 16.0, "reach of %s" % target.name,
			3000)


func _assert_hud() -> void:
	# Health only since M14 §4C (G3: no Blood bar).
	assert_int(_d.hud().get_health_fill_width()) 			.is_equal(Hud.fill_width(_d.health().current, _d.health().maximum, Hud.BAR_SIZE.x))


## A 25-damage hit that lands as the Bolt's projectile did, through the target's Hurtbox path (Health, then
## `hit_received`, which makes the enemy react, then `EventBus.hit_landed`). Health alone would leave it unaware.
func _ranged_hit(target: Enemy, amount: int, direction: Vector2) -> void:
	var info := DamageInfo.make(amount, direction, 0.0, DamageInfo.MELEE, true)  # the Bolt interrupted: heavy
	target.get_health().take_damage(info)
	target.get_hurtbox().hit_received.emit(info)
	EventBus.hit_landed.emit(info, target.get_hurtbox())


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()
