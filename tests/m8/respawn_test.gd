extends GdUnitTestSuite
## Death and respawn (M8 plan D9, D10): Respawn, Main's helper (core/main/respawn.gd), with a stand-in
## player and router (tests/m8/fixtures/respawn_fake_*). After `EventBus.player_died` it waits its delay
## (not while paused), travels to SaveManager's last checkpoint or else the start, revives Adrian while the
## screen is black, and sends `EventBus.player_respawned` after the trip; it is never left dead (busy router:
## wait; refused: fall back; abandoned: retry; nothing works: revive in place). A save point and a finished
## load restore his Health; a load that finishes while he is dead revives him and drops the trip. Plus one
## trip through the real SceneRouter (M4 router harness) and Main making its Respawn.

const FakePlayer := preload("res://tests/m8/fixtures/respawn_fake_player.gd")
const FakeRouter := preload("res://tests/m8/fixtures/respawn_fake_router.gd")
const RouterHarness := preload("res://tests/m4/fixtures/router_harness.gd")
const DELAY := 0.2
## Every wait gives up after this many frames instead of hanging.
const MAX_FRAMES := 600

var _player: FakePlayer
var _router: FakeRouter
var _respawn: Respawn
## What a checkpoint_source returns.
var _checkpoint: Dictionary = {}
## Every player_respawned, as [time ms, router transitioning].
var _respawned: Array[Array] = []
## Every revive, as [time ms, router transitioning].
var _revived: Array[Array] = []
var _died_at: int = 0


func before_test() -> void:
	_checkpoint = {}
	_respawned.clear()
	_revived.clear()
	_player = auto_free(FakePlayer.new()) as FakePlayer
	add_child(_player)
	_router = auto_free(FakeRouter.new()) as FakeRouter
	add_child(_router)
	_player.on_revive = func() -> void: _revived.append([Time.get_ticks_msec(), _router.is_transitioning()])
	_respawn = _make_respawn(_router)
	EventBus.player_respawned.connect(_on_respawned)


func after_test() -> void:
	EventBus.player_respawned.disconnect(_on_respawned)
	get_tree().paused = false


func _make_respawn(router: Node) -> Respawn:
	var respawn := Respawn.new()
	respawn.delay_seconds = DELAY
	respawn.player = _player
	respawn.router = router
	respawn.start_location = &"loc_test_start"
	respawn.start_spawn = &"start"
	respawn.checkpoint_source = func() -> Dictionary: return _checkpoint
	add_child(auto_free(respawn) as Respawn)
	return respawn


func _on_respawned() -> void:
	_respawned.append([Time.get_ticks_msec(), _router.is_transitioning()])


func _until(done: Callable) -> bool:
	for frame: int in MAX_FRAMES:
		if done.call():
			return true
		await get_tree().process_frame
	return bool(done.call())


func _die() -> void:
	_died_at = Time.get_ticks_msec()
	_player.die()
	assert_bool(_player.is_dead()).is_true()


func _respawned_once() -> bool:
	return await _until(func() -> bool: return _respawned.size() > 0) and _respawned.size() == 1


func test_after_the_delay_he_returns_to_the_last_checkpoint_and_stands_up_while_the_screen_is_black() -> void:
	_checkpoint = {"location_id": &"loc_test_rest", "spawn_id": &"rest"}
	# Die at the start of a fresh frame: as the suite's first test, the current frame also loaded the suite,
	# and a tree timer counts that frame's whole delta (it failed 114 < 120 ms in the full M11 run).
	await get_tree().process_frame
	_die()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_array(_router.trips).is_empty()
	assert_bool(_respawn.is_pending()).is_true()

	assert_bool(await _respawned_once()).is_true()

	assert_array(_router.trips).is_equal([[&"loc_test_rest", &"rest"]])
	# A tree timer can fire up to a frame early (its first frame's delta began before it was made).
	assert_int(_router.trip_times[0] - _died_at).is_greater_equal(roundi(DELAY * 1000.0 * 0.6))
	assert_bool(_player.is_dead()).is_false()
	assert_int(_player.health.current).is_equal(100)
	assert_int(_player.revives).is_equal(1)
	# Revived during the trip (the screen black), respawned once it was over.
	assert_bool(_revived[0][1]).is_true()
	assert_bool(_respawned[0][1]).is_false()
	assert_bool(_respawn.is_pending()).is_false()


func test_with_no_checkpoint_he_returns_to_the_start() -> void:
	_die()

	assert_bool(await _respawned_once()).is_true()

	assert_array(_router.trips).is_equal([[&"loc_test_start", &"start"]])
	assert_bool(_player.is_dead()).is_false()


func test_a_refused_checkpoint_falls_back_to_the_start() -> void:
	_checkpoint = {"location_id": &"loc_test_gone", "spawn_id": &"rest"}
	_router.refused = [&"loc_test_gone"]
	_die()

	assert_bool(await _respawned_once()).is_true()

	assert_array(_router.refusals).is_equal([[&"loc_test_gone", &"rest"]])
	assert_array(_router.trips).is_equal([[&"loc_test_start", &"start"]])
	assert_bool(_player.is_dead()).is_false()


func test_when_every_trip_is_refused_he_is_revived_where_he_is() -> void:
	_checkpoint = {"location_id": &"loc_test_gone", "spawn_id": &"rest"}
	_router.refused = [&"loc_test_gone", &"loc_test_start"]
	_die()

	assert_bool(await _respawned_once()).is_true()

	assert_array(_router.trips).is_empty()
	assert_int(_router.refusals.size()).is_equal(2)
	assert_bool(_player.is_dead()).is_false()
	assert_int(_player.revives).is_equal(1)
	assert_bool(_respawn.is_pending()).is_false()


func test_a_busy_router_is_waited_for() -> void:
	_router.busy = true
	_die()
	assert_bool(await _until(func() -> bool: return Time.get_ticks_msec() - _died_at > roundi(DELAY * 1000.0) + 100)) \
			.is_true()
	assert_array(_router.trips).is_empty()
	assert_bool(_player.is_dead()).is_true()

	_router.busy = false

	assert_bool(await _respawned_once()).is_true()
	assert_array(_router.trips).is_equal([[&"loc_test_start", &"start"]])
	assert_array(_router.refusals).is_empty()


func test_a_trip_abandoned_before_the_fade_is_tried_again() -> void:
	_router.abandon = 1
	_die()

	assert_bool(await _respawned_once()).is_true()

	assert_array(_router.trips).is_equal([[&"loc_test_start", &"start"], [&"loc_test_start", &"start"]])
	assert_int(_player.revives).is_equal(1)


func test_trips_abandoned_every_time_end_with_a_revive_in_place() -> void:
	_router.abandon = 100
	_die()

	assert_bool(await _respawned_once()).is_true()

	assert_int(_router.trips.size()).is_equal(Respawn.MAX_ATTEMPTS)
	assert_bool(_player.is_dead()).is_false()
	assert_int(_player.revives).is_equal(1)


func test_the_delay_does_not_run_while_the_game_is_paused() -> void:
	_die()
	get_tree().paused = true
	assert_bool(await _until(func() -> bool: return Time.get_ticks_msec() - _died_at > roundi(DELAY * 1000.0) * 3)) \
			.is_true()
	assert_array(_router.trips).is_empty()

	get_tree().paused = false

	assert_bool(await _respawned_once()).is_true()
	assert_array(_router.trips).is_equal([[&"loc_test_start", &"start"]])


## Nor does it postpone the first: the trip still leaves one delay after the first report.
func test_a_second_death_report_while_pending_makes_no_second_trip() -> void:
	_die()
	var half := roundi(DELAY * 500.0)
	assert_bool(await _until(func() -> bool: return Time.get_ticks_msec() - _died_at >= half)).is_true()
	EventBus.player_died.emit()

	assert_bool(await _respawned_once()).is_true()
	assert_int(_router.trip_times[0] - _died_at).is_less(roundi(DELAY * 1000.0) + half - 20)
	EventBus.player_died.emit()  # Alive again: ignored.
	await get_tree().process_frame

	assert_int(_router.trips.size()).is_equal(1)
	assert_bool(_respawn.is_pending()).is_false()


func test_a_load_that_finishes_while_he_is_dead_revives_him_and_drops_the_trip() -> void:
	_die()

	SaveManager.load_finished.emit(1, OK)

	assert_bool(_player.is_dead()).is_false()
	assert_int(_respawned.size()).is_equal(1)
	assert_bool(_respawn.is_pending()).is_false()
	# The delay passes; no trip follows.
	assert_bool(await _until(func() -> bool: return Time.get_ticks_msec() - _died_at > roundi(DELAY * 1000.0) * 2)) \
			.is_true()
	assert_array(_router.trips).is_empty()
	assert_int(_respawned.size()).is_equal(1)


func test_a_finished_load_and_a_used_save_point_restore_health() -> void:
	_player.hurt(60)
	SaveManager.load_finished.emit(2, ERR_FILE_CORRUPT)
	assert_int(_player.health.current).is_equal(40)

	SaveManager.load_finished.emit(2, OK)
	assert_int(_player.health.current).is_equal(100)

	_player.hurt(70)
	EventBus.save_point_used.emit(&"loc_test_rest", &"rest", OK)
	assert_int(_player.health.current).is_equal(100)
	# Resting restores Health even when the autosave failed.
	_player.hurt(70)
	EventBus.save_point_used.emit(&"loc_test_rest", &"rest", ERR_FILE_CANT_WRITE)
	assert_int(_player.health.current).is_equal(100)
	assert_int(_player.revives).is_equal(0)
	assert_array(_respawned).is_empty()


## A living player's death report (a stale or stray signal) is ignored.
func test_a_death_report_while_alive_is_ignored() -> void:
	EventBus.player_died.emit()

	assert_bool(_respawn.is_pending()).is_false()


## The real SceneRouter (M4 router harness, fixture rooms, instant fades): the trip arrives at the
## checkpoint, the revive runs while the screen is opaque, and player_respawned comes after the fade-in.
func test_a_trip_through_the_real_scene_router() -> void:
	var harness := auto_free(RouterHarness.new()) as RouterHarness
	add_child(harness)
	var saved_registry := SceneRouter.registry
	var saved_fades: Array[float] = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds,
			SceneRouter.first_fade_in_seconds]
	harness.attach(SceneRouter)
	SceneRouter.go_to(&"loc_router_a", &"start")
	assert_bool(await _until(func() -> bool: return not SceneRouter.is_transitioning())).is_true()
	_respawn.router = SceneRouter
	_checkpoint = {"location_id": &"loc_router_b", "spawn_id": &"from_a_door"}
	var opaque_at_revive: Array[bool] = []
	_player.on_revive = func() -> void: opaque_at_revive.append(harness.fade.is_opaque())
	var finished: Array[bool] = []
	var record_finished := func() -> void: finished.append(_respawned.is_empty())
	SceneRouter.transition_finished.connect(record_finished)

	_die()
	assert_bool(await _respawned_once()).is_true()
	SceneRouter.transition_finished.disconnect(record_finished)

	assert_str(String(SceneRouter.current_location().location_id)).is_equal("loc_router_b")
	assert_array(opaque_at_revive).is_equal([true])
	assert_array(finished).is_equal([true])  # The transition ended before player_respawned.
	assert_bool(_player.is_dead()).is_false()
	assert_bool(_respawn.is_pending()).is_false()
	SceneRouter.registry = saved_registry
	SceneRouter.fade_out_seconds = saved_fades[0]
	SceneRouter.fade_in_seconds = saved_fades[1]
	SceneRouter.first_fade_in_seconds = saved_fades[2]


## Main makes its Respawn with its player and its start.
func test_main_makes_its_respawn() -> void:
	var saved_registry := SceneRouter.registry
	SceneRouter.registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	var main := (load("res://core/main/main.tscn") as PackedScene).instantiate()
	add_child(auto_free(main) as Node)
	assert_bool(await _until(func() -> bool: return not SceneRouter.is_transitioning())).is_true()
	SceneRouter.registry = saved_registry

	var respawn := main.get_node_or_null(^"Respawn") as Respawn
	assert_object(respawn).is_not_null()
	assert_object(respawn.player).is_same(main.get(&"_player"))
	assert_str(String(respawn.start_location)).is_equal("loc_demo_street")
	assert_str(String(respawn.start_spawn)).is_equal("start")
	assert_object(respawn.router).is_same(SceneRouter)
