extends GdUnitTestSuite
## M14 §4G (F4): patrols react to disturbances, by perception only.
## - **Wariness rules** (GuardWariness, pure): a disturbance counts from the next night, for two nights; one kind makes
##   the district UNEASY, two WATCHFUL; each kind once per night; the oldest night is forgotten; no counters (a
##   version-7 save) is CALM; the words carry no number.
## - **A wary guard** (real physics, the M8 test world): its district's level is read on entering and tunes it (faster
##   suspicion, a wider cone, a partner missed sooner); a WATCHFUL one stops to glance behind it as it walks, and sees
##   someone following it then. A guard with no district is untouched and records nothing.
## - **Witnessed violence:** a comrade seen being fed on (or fighting) in its cone, with a clear ray, sends it hurrying to
##   the comrade (VIOLENCE, investigating at rush speed), never through a wall and never by alarm alone; the point it
##   gets is the comrade's, not Adrian's (Q-51 knowledge limits); and it records the disturbance for its district.
## Physics frames with caps; no fixed sleeps.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const W := preload("res://actors/enemies/guard_wariness.gd")
const A := GuardAlert.Alert
const C := GuardAlert.Cause
const POST := Vector2(200, 200)
const QUICK := {"react_seconds": 0.1, "search_look_seconds": 0.1, "cautious_seconds": 0.5}

var _world: World


## A store double for the counters (GameState's shape).
class Store:
	extends RefCounted
	var counters: Dictionary[StringName, int] = {}
	var night: int = 1

	func get_counter(id: StringName) -> int:
		return counters.get(id, 0)

	func add_to_counter(id: StringName, amount: int) -> void:
		counters[id] = get_counter(id) + amount
		if counters[id] == 0:
			counters.erase(id)

	func get_night() -> int:
		return night


func before_test() -> void:
	GameState.reset()
	_world = World.new()
	get_tree().root.add_child(_world)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()
	GameState.reset()


func _guard(at: Vector2, facing: Vector2, settings: Dictionary = {}) -> Guard:
	var all := {"start_facing": facing}
	all.merge(QUICK, true)
	all.merge(settings, true)
	return _world.add_guard(at, all)


## Lowtown disturbed on `night` by `kinds` (GameState's counters, as guards record them).
func _disturb(night: int, kinds: Array[W.Kind]) -> void:
	var tonight := GameState.get_night()
	GameState.set_night(night)
	for kind: W.Kind in kinds:
		W.record(W.LOWTOWN, kind)
	GameState.set_night(tonight)


# --- The rules ----------------------------------------------------------------------------------------------

func test_a_disturbance_counts_from_the_next_night_for_two_nights() -> void:
	var one: Array[int] = [W.Kind.ALARM]
	assert_int(W.level_for([], [], 3)).is_equal(W.Level.CALM)
	assert_int(W.level_for([3], one, 3)).override_failure_message("tonight's own trouble").is_equal(W.Level.CALM)
	assert_int(W.level_for([2], one, 3)).is_equal(W.Level.UNEASY)
	assert_int(W.level_for([1], one, 3)).is_equal(W.Level.UNEASY)
	assert_int(W.level_for([1], one, 4)).override_failure_message("it dies down").is_equal(W.Level.CALM)


func test_repeated_disturbances_make_it_watchful() -> void:
	var both: Array[int] = [W.Kind.ALARM | W.Kind.BODY]
	assert_int(W.level_for([2], both, 3)).override_failure_message("two kinds in one night") \
			.is_equal(W.Level.WATCHFUL)
	assert_int(W.level_for([2, 1], [W.Kind.VIOLENCE, W.Kind.ALARM], 3)) \
			.override_failure_message("two nights running").is_equal(W.Level.WATCHFUL)
	assert_int(W.level_for([3, 1], [W.Kind.ALARM, W.Kind.ALARM], 4)) \
			.override_failure_message("one of them too old").is_equal(W.Level.UNEASY)


func test_each_kind_counts_once_a_night_and_the_oldest_night_is_forgotten() -> void:
	var store := Store.new()
	store.night = 1
	assert_bool(W.record(W.LOWTOWN, W.Kind.ALARM, store)).is_true()
	assert_bool(W.record(W.LOWTOWN, W.Kind.ALARM, store)).override_failure_message("the same alarm twice").is_false()
	assert_bool(W.record(W.LOWTOWN, W.Kind.BODY, store)).is_true()
	store.night = 2
	assert_int(W.level(W.LOWTOWN, store)).is_equal(W.Level.WATCHFUL)
	for night: int in [2, 3, 4]:
		store.night = night
		W.record(W.LOWTOWN, W.Kind.VIOLENCE, store)
	var remembered: Array[int] = []
	for slot: int in W.SLOTS:
		remembered.append(store.get_counter(StringName(W.NIGHT_COUNTER % [W.LOWTOWN, slot])))
	assert_array(remembered).is_equal([4, 3, 2])
	assert_bool(W.record(&"", W.Kind.ALARM, store)).override_failure_message("no district, no record").is_false()


func test_an_old_save_is_calm_and_the_words_carry_no_number() -> void:
	assert_int(W.level(W.LOWTOWN)).is_equal(W.Level.CALM)
	assert_str(W.words(W.LOWTOWN)).is_empty()
	var digit := RegEx.create_from_string("[0-9]")
	for level: W.Level in W.WORDS:
		assert_object(digit.search(W.WORDS[level])).is_null()
	GameState.set_night(3)
	_disturb(2, [W.Kind.ALARM])
	assert_str(W.words(W.LOWTOWN)).is_equal(W.WORDS[W.Level.UNEASY])


# --- A wary guard ---------------------------------------------------------------------------------------------

func test_a_wary_guard_takes_its_districts_level_when_it_enters() -> void:
	GameState.set_night(3)
	_disturb(2, [W.Kind.ALARM, W.Kind.BODY])
	var calm := _guard(POST, Vector2.RIGHT)
	var wary := _guard(POST + Vector2(0, 200), Vector2.RIGHT, {"district": W.LOWTOWN})
	await _world.frames(2)
	assert_int(calm.get_wariness()).is_equal(W.Level.CALM)
	assert_int(wary.get_wariness()).is_equal(W.Level.WATCHFUL)
	assert_float(wary.suspicion_seconds).is_equal_approx(calm.suspicion_seconds * wary.watchful_suspicion_scale, 0.001)
	assert_float(wary.get_sight_cone().half_angle_degrees) \
			.is_equal_approx(calm.get_sight_cone().half_angle_degrees + wary.watchful_extra_degrees, 0.001)
	assert_float(wary.partner_overdue_seconds).is_equal_approx(wary.watchful_partner_overdue, 0.001)


func test_a_watchful_guard_glances_behind_and_sees_who_follows() -> void:
	GameState.set_night(3)
	_disturb(2, [W.Kind.ALARM, W.Kind.BODY])
	var guard := _guard(POST, Vector2.RIGHT, {"district": W.LOWTOWN, "watchful_glance_every": 0.4, "glance_seconds": 0.6,
			"patrol_points": PackedVector2Array([POST, POST + Vector2(400, 0)]), "patrol_speed": 40.0})
	var follower := _world.add_player(POST + Vector2(-40, 0))
	await _world.frames(2)
	follower.position = guard.global_position + Vector2(-40, 0)
	assert_int(await _world.frames_until(func() -> bool: return guard.is_glancing(), 90)) \
			.override_failure_message("never glanced").is_less(90)
	assert_float(guard.facing.x).override_failure_message("a glance looks back along its walk").is_less(0.0)
	follower.position = guard.global_position + Vector2(-40, 0)
	await _world.frames_until(func() -> bool: return guard.get_alert() != A.UNAWARE, 20)
	assert_int(guard.get_alert_rules().get_cause()).override_failure_message("saw the follower").is_equal(C.SIGHTING)


func test_a_calm_guard_never_glances() -> void:
	var guard := _guard(POST, Vector2.RIGHT, {"watchful_glance_every": 0.2,
			"patrol_points": PackedVector2Array([POST, POST + Vector2(400, 0)])})
	await _world.frames(60)
	assert_bool(guard.is_glancing()).is_false()


# --- Witnessed violence ---------------------------------------------------------------------------------------

## A brawler at `at` seized for a feed by a player far off (not targetable: the guard can't see him): violence.
func _seized(at: Vector2) -> Enemy:
	var feeder := _world.add_player(Vector2(-900, -900))
	feeder.targetable = false
	var victim := _world.add_brawler(at)
	await _world.frames(1)
	victim.get_feedable().available = true
	assert_bool(victim.get_feedable().begin(feeder)).is_true()
	return victim


func test_a_comrade_fed_on_in_its_cone_sends_it_hurrying_there_without_an_alarm() -> void:
	GameState.set_night(2)
	var guard := _guard(POST, Vector2.RIGHT, {"district": W.LOWTOWN})
	var victim: Enemy = await _seized(POST + Vector2(50, 0))
	await _world.frames_until(func() -> bool: return guard.get_alert() == A.SUSPICIOUS, 10)
	assert_int(guard.get_alert_rules().get_cause()).is_equal(C.VIOLENCE)
	assert_object(guard.get_alert_rules().get_interest()).override_failure_message("it knows where the comrade is") \
			.is_equal(victim.global_position)
	await _world.frames_until(func() -> bool: return guard.get_alert() == A.INVESTIGATING, 30)
	assert_int(guard.get_alert()).is_equal(A.INVESTIGATING)
	await _world.frames(3)
	assert_float(guard.velocity.length()).override_failure_message("it hurries to violence") \
			.is_greater(guard.investigate_speed + 1.0)
	assert_int(guard.get_alert()).override_failure_message("violence alone alarmed it").is_not_equal(A.ALARMED)
	assert_int(GameState.get_counter(StringName(W.NIGHT_COUNTER % [W.LOWTOWN, 0]))).is_equal(2)
	assert_int(GameState.get_counter(StringName(W.KINDS_COUNTER % [W.LOWTOWN, 0])) & W.Kind.VIOLENCE) \
			.override_failure_message("the disturbance was recorded").is_equal(W.Kind.VIOLENCE)


func test_violence_behind_a_wall_or_outside_the_cone_is_not_seen() -> void:
	var walled := _guard(POST, Vector2.RIGHT)
	_world.add_wall(Rect2(POST + Vector2(20, -20), Vector2(8, 40)))
	var turned := _guard(POST + Vector2(0, 200), Vector2.LEFT)
	await _seized(POST + Vector2(50, 0))
	await _seized(POST + Vector2(50, 200))
	await _world.frames(20)
	assert_int(walled.get_alert()).override_failure_message("saw through a wall").is_equal(A.UNAWARE)
	assert_int(turned.get_alert()).override_failure_message("saw behind it").is_equal(A.UNAWARE)


func test_a_quiet_comrade_is_no_violence() -> void:
	var idle := _world.add_brawler(POST + Vector2(50, 0))
	await _world.frames(2)
	assert_bool(GuardAwareness.in_violence(idle)).is_false()
	idle.engage()
	assert_bool(GuardAwareness.in_violence(idle)).is_true()


## QA (M14 §4G): two guards closing on Adrian side by side keep apart, so they never stack into one figure (their
## bodies alone would let them close to a body's width, about 6 px) nor fall on one spot.
func test_comrades_in_a_fight_keep_apart() -> void:
	_world.add_player(POST + Vector2(100, 0))
	var a := _guard(POST + Vector2(0, -4), Vector2.RIGHT)
	var b := _guard(POST + Vector2(0, 4), Vector2.RIGHT)
	await _world.frames(2)
	a.engage()
	b.engage()
	await _world.frames(90)
	assert_float(a.global_position.distance_to(b.global_position)).override_failure_message("stacked in the fight")\
			.is_greater_equal(12.0)
