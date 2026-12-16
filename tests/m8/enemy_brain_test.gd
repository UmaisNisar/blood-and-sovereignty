extends GdUnitTestSuite
## The brawler's pure rules (M8 plan D11, D13, D14; `EnemyBrain`): the transition table, aggro and leash, the
## wind-up, strike and recovery timing, the stagger threshold crossing once, heavy and light hit reactions,
## feeding and defeat. Tables, driven by explicit time steps; no scene.

const S := EnemyBrain.State
const NAMES := ["IDLE", "CHASE", "WIND_UP", "ATTACK", "RECOVER", "HURT", "STAGGERED", "DEFEATED", "RETURN"]


## The player targetable and noticed, at `distance`, `from_home` px from home.
static func _seen(distance: float = 50.0, from_home: float = 0.0, targetable: bool = true,
		noticed: bool = true) -> EnemyBrain.Perception:
	return EnemyBrain.Perception.make(targetable, noticed, distance, from_home)


## A fresh brain driven into `state` through the rules themselves.
static func _brain_in(state: EnemyBrain.State) -> EnemyBrain:
	var brain := EnemyBrain.new()
	match state:
		EnemyBrain.State.CHASE:
			brain.tick(0.01, _seen())
		EnemyBrain.State.WIND_UP:
			brain.tick(0.01, _seen())
			brain.tick(0.01, _seen(10.0))
		EnemyBrain.State.ATTACK:
			brain = _brain_in(S.WIND_UP)
			brain.tick(0.56, _seen(10.0))
		EnemyBrain.State.RECOVER:
			brain = _brain_in(S.ATTACK)
			brain.tick(0.11, _seen(10.0))
		EnemyBrain.State.HURT:
			brain.on_hit(true, 40)
		EnemyBrain.State.STAGGERED:
			brain.on_hit(false, 15)
		EnemyBrain.State.RETURN:
			brain.tick(0.01, _seen())
			brain.tick(0.01, _seen(50.0, 250.0))
		EnemyBrain.State.DEFEATED:
			brain.defeat()
	assert(brain.get_state() == state, "could not reach %s" % NAMES[state])
	return brain


func _expect(brain: EnemyBrain, state: EnemyBrain.State, why: String) -> void:
	assert_str(NAMES[brain.get_state()]).override_failure_message("%s: got %s, wanted %s" % [why,
			NAMES[brain.get_state()], NAMES[state]]).is_equal(NAMES[state])


# --- The table ------------------------------------------------------------------------------------------

func test_every_state_has_transitions_and_defeat_is_final() -> void:
	for state: int in S.values():
		assert_bool(EnemyBrain.TRANSITIONS.has(state)).override_failure_message(NAMES[state]).is_true()
		if state != S.DEFEATED:
			assert_bool(S.DEFEATED in EnemyBrain.TRANSITIONS[state]).override_failure_message(NAMES[state]).is_true()
	assert_array(EnemyBrain.TRANSITIONS[S.DEFEATED]).is_empty()


func test_the_defaults_are_the_plan_numbers() -> void:
	var brain := EnemyBrain.new()
	assert_float(brain.aggro_range).is_equal(96.0)
	assert_float(brain.leash_range).is_equal(200.0)
	assert_float(brain.attack_range).is_equal(18.0)
	assert_float(brain.wind_up_seconds).is_equal(0.55)
	assert_float(brain.strike_seconds).is_equal(0.1)
	assert_float(brain.recover_seconds).is_equal(0.6)
	assert_float(brain.hurt_seconds).is_equal(0.25)
	assert_float(brain.stagger_seconds).is_equal(2.5)
	assert_int(brain.stagger_health).is_equal(15)


# --- Aggro and leash ------------------------------------------------------------------------------------

func test_aggro_needs_targetable_range_and_line_of_sight() -> void:
	# [targetable, distance, line of sight, expected]
	var rows: Array = [
		[true, 50.0, true, true], [true, 96.0, true, true], [true, 96.5, true, false],
		[true, 50.0, false, false], [false, 50.0, true, false], [false, 200.0, false, false],
	]
	var brain := EnemyBrain.new()
	for row: Array in rows:
		assert_bool(brain.notices(row[0], row[1], row[2])).override_failure_message(str(row)).is_equal(row[3])


func test_idle_chases_only_when_noticed_and_targetable() -> void:
	var brain := EnemyBrain.new()
	brain.tick(0.1, _seen(50.0, 0.0, true, false))
	_expect(brain, S.IDLE, "not noticed")
	brain.tick(0.1, _seen(50.0, 0.0, false, true))
	_expect(brain, S.IDLE, "not targetable")
	assert_bool(brain.is_aware()).is_false()
	brain.tick(0.1, _seen())
	_expect(brain, S.CHASE, "noticed")
	assert_bool(brain.is_aware()).is_true()
	assert_bool(brain.is_engaged()).is_true()


func test_chase_winds_up_only_in_range_and_targetable() -> void:
	# [distance, targetable, expected]
	var rows: Array = [[18.0, true, S.WIND_UP], [18.5, true, S.CHASE], [5.0, false, S.CHASE]]
	for row: Array in rows:
		var brain := _brain_in(S.CHASE)
		brain.tick(0.01, _seen(row[0], 0.0, row[1]))
		_expect(brain, row[2], str(row))


func test_past_the_leash_it_returns_and_disengages_at_home() -> void:
	var brain := _brain_in(S.CHASE)
	brain.tick(0.01, _seen(50.0, 200.0))
	_expect(brain, S.CHASE, "at the leash")
	brain.tick(0.01, _seen(50.0, 200.5))
	_expect(brain, S.RETURN, "past the leash")
	brain.tick(0.01, _seen(10.0, 100.0))
	_expect(brain, S.RETURN, "no re-aggro on the way home")
	assert_bool(brain.is_engaged()).is_true()
	brain.tick(0.01, _seen(150.0, 1.5))
	_expect(brain, S.IDLE, "home")
	assert_bool(brain.is_engaged()).is_false()
	assert_bool(brain.is_aware()).override_failure_message("stays aware for good").is_true()
	brain.tick(0.01, _seen())
	_expect(brain, S.CHASE, "aggroes again from home")


# --- Attack timing --------------------------------------------------------------------------------------

func test_wind_up_strike_and_recovery_take_their_times() -> void:
	var brain := _brain_in(S.WIND_UP)
	assert_float(brain.time_left()).is_equal(0.55)
	brain.tick(0.54, _seen(10.0))
	_expect(brain, S.WIND_UP, "0.54 s into the wind-up")
	brain.tick(0.02, _seen(10.0))
	_expect(brain, S.ATTACK, "after 0.55 s")
	brain.tick(0.09, _seen(10.0))
	_expect(brain, S.ATTACK, "0.09 s into the strike")
	brain.tick(0.02, _seen(10.0))
	_expect(brain, S.RECOVER, "after the 0.1 s strike")
	brain.tick(0.59, _seen(10.0))
	_expect(brain, S.RECOVER, "0.59 s into recovery")
	brain.tick(0.02, _seen(10.0))
	_expect(brain, S.CHASE, "after the 0.6 s recovery")
	brain.tick(0.01, _seen(10.0))
	_expect(brain, S.WIND_UP, "the next attack begins with a wind-up")


func test_an_untargetable_player_abandons_the_wind_up_and_cuts_the_strike() -> void:
	var brain := _brain_in(S.WIND_UP)
	brain.tick(0.3, _seen(10.0, 0.0, false))
	_expect(brain, S.CHASE, "wind-up abandoned")
	brain.tick(1.0, _seen(10.0, 0.0, false))
	_expect(brain, S.CHASE, "no wind-up while untargetable")
	brain = _brain_in(S.ATTACK)
	brain.tick(0.01, _seen(10.0, 0.0, false))
	_expect(brain, S.RECOVER, "strike cut short")


func test_the_strike_goes_the_nearest_of_four_ways() -> void:
	# [toward the target, expected]
	var rows: Array = [
		[Vector2(10, 3), Vector2.RIGHT], [Vector2(-10, 3), Vector2.LEFT], [Vector2(3, -10), Vector2.UP],
		[Vector2(-3, 10), Vector2.DOWN], [Vector2(5, 5), Vector2.RIGHT], [Vector2(-5, -5), Vector2.LEFT],
		[Vector2.ZERO, Vector2.RIGHT],
	]
	for row: Array in rows:
		assert_object(EnemyBrain.strike_direction(row[0])).override_failure_message(str(row)).is_equal(row[1])


# --- Hit reactions --------------------------------------------------------------------------------------

func test_hit_reactions_heavy_interrupts_light_only_pushes() -> void:
	# [start, heavy, health left, expected]
	var rows: Array = [
		[S.IDLE, false, 40, S.CHASE], [S.IDLE, true, 40, S.HURT],
		[S.CHASE, false, 40, S.CHASE], [S.CHASE, true, 40, S.HURT],
		[S.WIND_UP, false, 40, S.WIND_UP], [S.WIND_UP, true, 40, S.HURT],
		[S.ATTACK, false, 40, S.ATTACK], [S.ATTACK, true, 40, S.HURT],
		[S.RECOVER, false, 40, S.RECOVER], [S.RECOVER, true, 40, S.HURT],
		[S.RETURN, false, 40, S.CHASE], [S.RETURN, true, 40, S.HURT],
		[S.HURT, true, 30, S.HURT], [S.STAGGERED, true, 10, S.STAGGERED], [S.STAGGERED, false, 10, S.STAGGERED],
	]
	for row: Array in rows:
		var brain := _brain_in(row[0])
		brain.on_hit(row[1], row[2])
		_expect(brain, row[3], "%s hit %s" % [NAMES[row[0]], "heavy" if row[1] else "light"])
		assert_bool(brain.is_engaged()).override_failure_message(str(row)).is_true()


func test_a_light_hit_does_not_reset_the_wind_up() -> void:
	var brain := _brain_in(S.WIND_UP)
	brain.tick(0.3, _seen(10.0))
	brain.on_hit(false, 40)
	assert_float(brain.time_left()).is_equal_approx(0.25, 0.0001)
	brain.tick(0.26, _seen(10.0))
	_expect(brain, S.ATTACK, "the wind-up finished on time")


func test_hurt_lasts_a_quarter_second_and_a_heavy_hit_restarts_it() -> void:
	var brain := _brain_in(S.HURT)
	brain.tick(0.2, _seen(50.0))
	brain.on_hit(true, 30)
	assert_float(brain.time_left()).is_equal(0.25)
	brain.tick(0.24, _seen(50.0))
	_expect(brain, S.HURT, "0.24 s after the second hit")
	brain.tick(0.02, _seen(50.0))
	_expect(brain, S.CHASE, "hitstun over")


func test_any_hit_to_zero_defeats_it() -> void:
	for start: int in [S.IDLE, S.CHASE, S.WIND_UP, S.ATTACK, S.RECOVER, S.HURT, S.STAGGERED, S.RETURN]:
		var brain := _brain_in(start)
		brain.on_hit(false, 0)
		_expect(brain, S.DEFEATED, NAMES[start])
		assert_bool(brain.is_engaged()).is_false()


# --- Stagger --------------------------------------------------------------------------------------------

func test_the_stagger_threshold_is_crossed_once() -> void:
	var brain := EnemyBrain.new()
	brain.on_hit(false, 30)
	_expect(brain, S.CHASE, "30 left")
	brain.on_hit(false, 16)
	_expect(brain, S.CHASE, "16 left")
	brain.on_hit(false, 15)
	_expect(brain, S.STAGGERED, "15 left")
	assert_float(brain.time_left()).is_equal(2.5)
	brain.tick(2.49, _seen(50.0))
	_expect(brain, S.STAGGERED, "2.49 s in")
	brain.tick(0.02, _seen(50.0))
	_expect(brain, S.CHASE, "stagger over")
	brain.on_hit(false, 10)
	_expect(brain, S.CHASE, "no second stagger")
	brain.on_hit(true, 5)
	_expect(brain, S.HURT, "a heavy hit reacts as usual afterwards")


func test_one_big_hit_from_full_can_stagger() -> void:
	var brain := EnemyBrain.new()
	brain.on_hit(true, 12)
	_expect(brain, S.STAGGERED, "the threshold wins over hitstun")


func test_a_staggered_enemy_keeps_its_time_through_hits() -> void:
	var brain := _brain_in(S.STAGGERED)
	brain.tick(1.0, _seen())
	brain.on_hit(true, 8)
	assert_float(brain.time_left()).is_equal_approx(1.5, 0.0001)


# --- Feeding --------------------------------------------------------------------------------------------

func test_feedable_while_unaware_or_staggered_only() -> void:
	# [state, expected]
	var rows: Array = [
		[S.IDLE, true], [S.CHASE, false], [S.WIND_UP, false], [S.ATTACK, false], [S.RECOVER, false],
		[S.HURT, false], [S.STAGGERED, true], [S.RETURN, false], [S.DEFEATED, false],
	]
	for row: Array in rows:
		assert_bool(_brain_in(row[0]).is_feedable()).override_failure_message(NAMES[row[0]]).is_equal(row[1])
	var home := _brain_in(S.RETURN)
	home.tick(0.01, _seen(150.0, 0.0))
	_expect(home, S.IDLE, "home")
	assert_bool(home.is_feedable()).override_failure_message("idle again but aware").is_false()


func test_feeding_freezes_it_and_a_cancel_on_the_unaware_engages() -> void:
	var brain := EnemyBrain.new()
	brain.on_feeding_started()
	assert_bool(brain.is_frozen()).is_true()
	brain.tick(1.0, _seen())
	_expect(brain, S.IDLE, "frozen: no aggro")
	brain.on_feeding_cancelled()
	assert_bool(brain.is_frozen()).is_false()
	_expect(brain, S.CHASE, "it noticed")
	assert_bool(brain.is_engaged()).is_true()
	assert_bool(brain.is_feedable()).is_false()


func test_a_cancel_it_did_not_notice_leaves_it_unaware() -> void:
	# M8 review W1: a menu, a conversation or a transition interrupting the hold is not being noticed.
	var brain := EnemyBrain.new()
	brain.on_feeding_started()
	brain.on_feeding_cancelled(false)
	assert_bool(brain.is_frozen()).is_false()
	_expect(brain, S.IDLE, "still unaware")
	assert_bool(brain.is_engaged()).is_false()
	assert_bool(brain.is_feedable()).is_true()


func test_a_cancelled_feeding_leaves_a_stagger_its_remaining_time() -> void:
	var brain := _brain_in(S.STAGGERED)
	brain.tick(1.0, _seen())
	brain.on_feeding_started()
	brain.tick(5.0, _seen())
	_expect(brain, S.STAGGERED, "frozen")
	assert_float(brain.time_left()).is_equal_approx(1.5, 0.0001)
	brain.on_feeding_cancelled()
	_expect(brain, S.STAGGERED, "still staggered")
	brain.tick(1.49, _seen())
	_expect(brain, S.STAGGERED, "1.49 s more")
	brain.tick(0.02, _seen())
	_expect(brain, S.CHASE, "its time ran out")


func test_fed_defeats_it_for_good() -> void:
	for start: int in [S.IDLE, S.STAGGERED]:
		var brain := _brain_in(start)
		brain.on_feeding_started()
		brain.on_fed()
		_expect(brain, S.DEFEATED, NAMES[start])
		assert_bool(brain.is_frozen()).is_false()
		assert_bool(brain.is_engaged()).is_false()
		assert_bool(brain.engage()).is_false()
		brain.on_hit(true, 10)
		brain.tick(5.0, _seen(5.0))
		_expect(brain, S.DEFEATED, "final")


# --- Engaging from outside ------------------------------------------------------------------------------

func test_engage_wakes_the_idle_and_the_returning() -> void:
	var brain := EnemyBrain.new()
	assert_bool(brain.engage()).is_true()
	_expect(brain, S.CHASE, "idle")
	assert_bool(brain.engage()).is_false()
	brain = _brain_in(S.RETURN)
	brain.engage()
	_expect(brain, S.CHASE, "returning")
	brain = _brain_in(S.WIND_UP)
	brain.engage()
	_expect(brain, S.WIND_UP, "a wind-up is not interrupted")
