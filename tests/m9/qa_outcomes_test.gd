extends GdUnitTestSuite
## QA M9: the playable operation's partial and failure results, and the three assignments without and with
## the Map room, played in the real game (plan D7, D15; Q-21: every result is said in words before the
## player commits, and nothing fails at random). Saves: user://test_saves/qa_m9_outcomes (never user://saves).

const Session := preload("res://tests/m9/qa_session_m9.gd")
const Driver := preload("res://tests/m9/qa_driver_m9.gd")
const SAVE_DIR := "user://test_saves/qa_m9_outcomes"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start(self, SAVE_DIR)
	_ok(_d.error.is_empty())
	_ok(await _d.opening_night_to_dusk())


func after_test() -> void:
	await _s.stop()


func test_a_clue_held_with_the_quest_unfinished_is_a_partial_success() -> void:
	_ok(await _plan([Driver.OP_SEAL]))
	_ok(await _d.hq_to_street() and await _d.find_notebook())
	assert_bool(GameState.has_item(Driver.NOTEBOOK)).is_true()
	_ok(await _d.street_to_hq() and await _d.sleep())
	assert_array(Array(_d.dawn_lines())).contains(["The broken seal: Partial success", "Money unchanged",
			"Your notoriety is unchanged."])
	assert_int(Headquarters.get_money()).is_equal(30)
	_ok(await _d.close_dawn())
	# Partial keeps it on the board for another night (lead's fix after the review).
	await _assert_seal_offered(true)


func test_with_nothing_done_the_operation_fails_and_notoriety_rises_in_words() -> void:
	_ok(await _plan([Driver.OP_SEAL]))
	_ok(await _d.hq_to_yard() and await _d.yard_to_hq() and await _d.sleep())
	assert_array(Array(_d.dawn_lines())).contains(["The broken seal: Failure", "Money unchanged",
			"Your notoriety has risen."])
	assert_int(Headquarters.get_notoriety()).is_equal(5)
	_ok(await _d.close_dawn())
	# A failure with no failure condition met keeps it on the board.
	await _assert_seal_offered(true)


func test_the_quest_failed_on_the_debug_page_is_a_failure_even_with_a_clue_held() -> void:
	_ok(await _plan([Driver.OP_SEAL]))
	_ok(await _d.hq_to_street() and await _d.find_notebook())
	_ok(await _d.open_debug_quests() and await _d.press_debug(Driver.QUEST, "Fail") and await _d.close_debug())
	assert_str(String(Quests.status(Driver.QUEST))).is_equal("failed")
	_ok(await _d.street_to_hq() and await _d.sleep())
	assert_array(Array(_d.dawn_lines())).contains(["The broken seal: Failure"])
	assert_int(Headquarters.get_notoriety()).is_equal(5)
	_ok(await _d.close_dawn())
	# Its failure condition holds (the quest failed): the board no longer offers it.
	await _assert_seal_offered(false)


func test_the_three_assignments_give_d15s_results_without_and_with_the_map_room() -> void:
	var results: Array = []
	var expected_words: Array = []
	for with_map_room: bool in [false, true]:
		if with_map_room:
			_ok(await _d.debug_night(&"map_room"))
			assert_bool(Headquarters.has_facility(Driver.MAP_ROOM)).is_true()
		for id: StringName in [Driver.AS_WATCH, Driver.AS_RESTOCK, Driver.AS_LEDGER]:
			_ok(await _d.open_board())
			expected_words.append(_d.note_line(id).trim_prefix("Expected: "))
			_ok(await _d.plan_note(id) and await _d.close_screen(_d.board()))
			_ok(await _d.hq_to_yard() and await _d.yard_to_hq() and await _d.sleep())
			var entry: Dictionary = _d.dawns.back().entries[0]
			results.append(String(entry["result"]))
			_ok(await _d.close_dawn())
	print("QA_M9 assignments (watch, restock, ledger) without then with the Map room: %s, the board said %s"
			% [results, expected_words])
	assert_array(results).is_equal(["success", "partial", "failure", "success", "success", "partial"])
	# The board's word matched every result before the player committed (Q-21).
	assert_array(expected_words).is_equal(["Favourable", "Uncertain", "Poor", "Favourable", "Favourable", "Uncertain"])
	assert_int(GameState.get_night()).is_equal(7)


func test_the_corridor_guard_defeated_in_combat_is_the_quiet_guards_success() -> void:
	_ok(await _plan([Driver.OP_GUARD]))
	_ok(await _d.hq_to_yard() and await _d.yard_to_corridor())
	# The debug menu's invulnerability (Health.set_invulnerable) keeps the run short; the guard dies to real swings.
	_d.health().set_invulnerable(&"qa", true)
	var guard: Guard = _d.guard()
	for i: int in 40:
		if guard.is_defeated():
			break
		_d.player().place_at(guard.global_position + Vector2(-14, 0), Vector2i.RIGHT)
		await _d.tap(Driver.KEY_ATTACK)
		await _d.wait_until(func() -> bool: return not _d.melee().combo.is_swinging(), "the swing", 2000)
	_d.health().set_invulnerable(&"qa", false)
	assert_bool(guard.is_defeated()).is_true()
	assert_bool(GameState.has_flag(&"flag_demo_guard_taken_down")).is_true()
	assert_bool(GameState.has_flag(Driver.FED_FLAG)).is_false()
	_ok(await _d.corridor_to_yard() and await _d.yard_to_hq() and await _d.sleep())
	print("QA_M9 the guard defeated in combat: %s" % " / ".join(_d.dawn_lines()))
	assert_array(Array(_d.dawn_lines())).contains(["A quiet guard: Success", "Money +30"])
	_ok(await _d.close_dawn())


func _assert_seal_offered(offered: bool) -> void:
	_ok(await _d.open_board())
	assert_bool(_d.board().get_note_ids().has(Driver.OP_SEAL)).override_failure_message(
			"the broken seal is %s on the board" % ("not" if offered else "still")).is_equal(offered)
	_ok(await _d.close_screen(_d.board()))


## At the board: plans each id, then closes it.
func _plan(ids: Array[StringName]) -> bool:
	if not await _d.open_board():
		return false
	for id: StringName in ids:
		if not await _d.plan_note(id):
			return false
	return await _d.close_screen(_d.board())


func _ok(passed: bool) -> void:
	assert_bool(passed).override_failure_message("QA step failed: %s" % _d.error).is_true()
