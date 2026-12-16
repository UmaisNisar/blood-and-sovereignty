extends GdUnitTestSuite
## The M14 balance pass (plan §4A, §5; the owner: "review against actual combat encounters and adjust"): the slice's
## real encounters in the real main scene, fought by the greedy bot (tests/m14/fixtures/ability_bot.gd) with and
## without the abilities, Adrian **not** invulnerable. Each run prints one `BALANCE` line (won or died, seconds, his
## lowest Health, feeds); the numbers behind the [PROPOSED] values are recorded in the M14 plan §5. It asserts only
## what must always hold: each enemy is fed on at most once, and the fight ends within the cap. (M14 §4C, G2 and G3:
## Grasp, Frenzy and Adrian's Blood are gone, and with them the "+ frenzy" runs and the Blood ledger.)
## M14 F5 (agent W): each scenario names its encounter (the bot's `only_named`): the hold is the two keepers (`Keeper…`),
## the gate the two yard guards (`QuayGuard…`); Sable's warehouse crew (`Tallyman`, `Loader`) are separate fights out of
## the keepers' reach (tests/m14/world2_population_test.gd), fought here one at a time from where Adrian would meet them.
## Saves: user://test_saves/m14_balance (never user://saves); Main is instanced under the suite.

const Session := preload("res://tests/m8/qa_session_m8.gd")
const Driver := preload("res://tests/m8/qa_driver_m8.gd")
const Bot := preload("res://tests/m14/fixtures/ability_bot.gd")
const SAVE_DIR := "user://test_saves/m14_balance"
const WAREHOUSE := &"loc_slice_warehouse"
const DOCKS := &"loc_slice_docks"
## Between the two hold keepers, inside both their aggro ranges.
const HOLD_FEET := Vector2(446, 214)
const CAP_SECONDS := 60

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(_d.error.is_empty())
	GameState.set_flag(&"flag_slice_active")


func after_test() -> void:
	await _s.stop()


func test_hold_keepers_melee_only() -> void:
	await _hold("hold, melee only", false)


func test_hold_keepers_every_ability() -> void:
	await _hold("hold, melee + feed", true)


func test_hold_keepers_slow_reactions_melee_only() -> void:
	await _hold("hold, 0.2 s reactions, melee only", false, 12)


func test_hold_keepers_slow_reactions_every_ability() -> void:
	await _hold("hold, 0.2 s reactions, melee + feed", true, 12)


func test_warehouse_crew_one_at_a_time_melee_only() -> void:
	for name: String in ["Tallyman", "Loader"]:
		await _crew(name, "crew %s, melee only" % name, false)


func test_warehouse_crew_one_at_a_time_slow_reactions_every_ability() -> void:
	for name: String in ["Tallyman", "Loader"]:
		await _crew(name, "crew %s, 0.2 s reactions, melee + feed" % name, true, 12)


func test_quay_guards_every_ability() -> void:
	_ok(await _go(DOCKS, &"from_hq"))
	var guards: Array[Guard] = []
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		if node is Guard and String(node.name).begins_with("QuayGuard"):
			guards.append(node as Guard)
	_ok(guards.size() == 2)
	var g: Guard = guards[0]
	var looking := Vector2.from_angle(g.get_sight_cone().global_rotation)
	_d.player().place_at(g.global_position + looking * 40.0, Vector2i(roundi(-looking.x), roundi(-looking.y)))
	_ok(await _d.wait_until(func() -> bool: return not _d.engaged().is_empty(), "the guards to engage", 4000))
	await _fight("quay, melee + feed", true, 1, "QuayGuard")


func _hold(label: String, feed: bool, reaction_frames: int = 1) -> void:
	_ok(await _go(WAREHOUSE, &"hatch"))
	_d.player().place_at(HOLD_FEET, Vector2i.UP)
	await _fight(label, feed, reaction_frames, "Keeper")


## One crewman in a fight (not a takedown): Adrian 32 px east of him, and the crewman engaged as if he had seen him (the
## tallyman faces the wall: nothing stands in his cone).
func _crew(name: String, label: String, feed: bool, reaction_frames: int = 1) -> void:
	_ok(await _go(WAREHOUSE, &"front"))
	var g := get_tree().root.find_child(name, true, false) as Guard
	_ok(g != null)
	_d.player().place_at(g.global_position + Vector2(32, 0), Vector2i.LEFT)
	await _d.physics_frames(2)
	g.engage()
	_ok(await _d.wait_until(func() -> bool: return g.is_engaged(), "%s to engage" % name, 4000))
	await _fight(label, feed, reaction_frames, name)
	var others: Array = _d.engaged().filter(func(e: Node) -> bool: return e != g and is_instance_valid(e))
	assert_array(others).override_failure_message("%s's fight drew in %s" % [name, others]).is_empty()


func _fight(label: String, feed: bool, reaction_frames: int = 1, encounter: String = "") -> void:
	var adrian := _d.player()
	var bot := Bot.new(adrian)
	bot.only_named = encounter
	bot.reaction_frames = reaction_frames
	bot.use_feed = feed
	var frames: int = 0
	while frames < CAP_SECONDS * 60 and not adrian.is_dead() and not bot.standing().is_empty():
		await bot.step()
		frames += 1
	var won: bool = bot.standing().is_empty()
	bot.dispose()
	var line: String = "%s: %s after %.1f s, lowest health %d, feeds %d" \
			% [label, "won" if won else ("DIED" if adrian.is_dead() else "unfinished"), frames / 60.0,
			bot.lowest_health, bot.fed.size()]
	print("BALANCE ", line)
	assert_bool(won or adrian.is_dead()).override_failure_message("no result: " + line).is_true()
	for target: Feedable in bot.fed:
		assert_int(bot.fed.count(target)).override_failure_message("fed twice: " + line).is_equal(1)


func _go(location: StringName, spawn: StringName) -> bool:
	SceneRouter.go_to(location, spawn)
	return await _d.wait_until(func() -> bool: return _d.here() == location and not SceneRouter.is_transitioning(),
			"the trip to %s" % location, 6000)


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message("a step failed: %s" % (_d.error if _d != null else "")).is_true()
