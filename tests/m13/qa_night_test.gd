extends GdUnitTestSuite
## QA M13, scenario 5 (the night and failure), in the real game from the title:
## - the 960 s clock: stopped at dusk in the HQ; running once Adrian leaves; held while a conversation (Hanne), the
##   pause menu or an inspect notice is open (the seconds don't move while held, with time sped up 4x); what it does
##   at night back in the HQ is recorded (M9's rule: only pause, dialogue, menus, notices, transitions and death
##   hold it); first light at 120 s left (the debug Night page's "125 s left", then real time) with the HUD's notice;
## - the forced retreat (the debug page's "5 s left"): with the captives free, a partial result and the next dusk's
##   fail-forward assignments; with the captives still held, a failure, the operation offered again and no
##   assignments; both show "The sun forced you back to the HQ." and the end card;
## - death: before any checkpoint Adrian returns to the HQ's rest spawn; after resting at the quay bench he
##   returns there (the keepers kill him while he stands still; nothing else is changed);
## - the bed: absent at dusk and at night until the captives are out (walking up to its place never offers
##   "Sleep", and NightCycle refuses nothing because nothing can be used); present after.
## Saves: user://test_saves/m13_qa/night; settings: user://test_settings/m13_qa/night.cfg.

const Session := preload("res://tests/m13/qa_session_m13.gd")
const Driver := preload("res://tests/m13/qa_driver_m13.gd")
const SAVE_DIR := "user://test_saves/m13_qa/night"
const SETTINGS := "user://test_settings/m13_qa/night.cfg"
const SPEED := 4.0
## Game seconds a hold is watched for (at SPEED, about 0.6 s of real time).
const HELD_FRAMES := 150

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_title(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))


func after_test() -> void:
	Engine.time_scale = 1.0
	await _s.stop()


func test_the_clock_starts_on_leaving_holds_in_talk_menus_and_notices_and_first_light_is_at_120() -> void:
	Engine.time_scale = SPEED
	await _d.physics_frames(HELD_FRAMES)
	assert_int(NightCycle.get_seconds_left()).override_failure_message("the clock ran at dusk").is_equal(960)
	_ok(await _d.read_packet())
	_ok(await _d.plan_warehouse())
	_ok(await _d.hq_to_docks())
	assert_bool(NightCycle.is_clock_running()).is_true()
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	var start: int = NightCycle.get_seconds_left()
	_ok(await _d.wait_until(func() -> bool: return NightCycle.get_seconds_left() <= start - 2, "the clock to run", 3000))
	var holds: Array[String] = []
	# A conversation: Hanne, the box open on her first line.
	_ok(await _d.approach_npc(_d.node("Hanne") as Npc))
	await _d.press(KEY_E)
	_ok(_d.box().is_open())
	holds.append(await _held("Hanne's conversation"))
	_ok(await _d.converse(["Keep your lamp lit tonight."]))
	# The pause menu.
	_ok(await _d.open_pause())
	holds.append(await _held("the pause menu"))
	await _d.menu_back()
	_ok(await _d.wait_until(func() -> bool: return not _d.pause_menu().is_open(), "the pause menu to close"))
	# An inspect notice (the tavern's).
	_ok(await _d.use("InspectTavern"))
	_ok(_d.notice().is_open())
	holds.append(await _held("an inspect notice"))
	await _d.read_notice()
	# Running again after each.
	var after: int = NightCycle.get_seconds_left()
	_ok(await _d.wait_until(func() -> bool: return NightCycle.get_seconds_left() < after, "the clock to run again", 3000))
	# Back in the HQ at night: recorded, not judged (M9's rule has no HQ hold).
	_ok(await _d.docks_to_hq())
	var in_hq: int = NightCycle.get_seconds_left()
	await _d.physics_frames(HELD_FRAMES)
	var hq_note := "at night in the HQ the clock went %d -> %d (running %s)" % [in_hq, NightCycle.get_seconds_left(),
			NightCycle.is_clock_running()]
	# First light: the debug page's 125 s left, then the clock's own run.
	_ok(await _d.hq_to_docks())
	Engine.time_scale = 1.0
	_ok(await _d.debug_night(&"seconds_before_first_light"))
	Engine.time_scale = SPEED
	var lights: int = _d.first_lights
	var cue_mark: int = _d.sfx.size()
	_ok(await _d.wait_until(func() -> bool: return _d.first_lights > lights, "first light", 6000))
	_ok(await _d.wait_sfx(AudioIds.FIRST_LIGHT, cue_mark, "the first light cue", 1000))
	print("QA_M13 clock: holds %s; %s; first light at %s (seconds left, first light, HUD notice), HUD word '%s'"
			% [holds, hq_note, _d.first_light_at, _d.hud().get_night_word()])
	for line: String in holds:
		assert_str(line).override_failure_message(line).ends_with("held")
	assert_int(int(_d.first_light_at[0])).is_equal(120)
	assert_bool(bool(_d.first_light_at[1])).is_true()
	_ok(await _d.wait_until(func() -> bool: return _d.hud().is_notice_shown(), "the first light notice", 1000))
	assert_str(_d.hud().get_night_word()).is_equal("First light")


func test_the_forced_retreat_with_the_captives_free_is_partial_and_offers_the_assignments() -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	await _forced_dawn()
	var lines := Array(_d.dawn_lines())
	print("QA_M13 forced retreat (captives free): %s" % [lines])
	assert_bool("The sun forced you back to the HQ." in lines).is_true()
	assert_bool("The Sable warehouse: Partial success" in lines).is_true()
	await _card_then_board([Driver.OP_WAREHOUSE, Driver.OP_SQUEEZE, Driver.OP_REMOVAL])


func test_the_forced_retreat_before_the_captives_is_a_failure_and_the_operation_comes_back() -> void:
	_ok(await _d.read_packet())
	_ok(await _d.plan_warehouse())
	_ok(await _d.hq_to_docks())
	await _forced_dawn()
	var lines := Array(_d.dawn_lines())
	print("QA_M13 forced retreat (captives held): %s" % [lines])
	assert_bool("The sun forced you back to the HQ." in lines).is_true()
	assert_bool("The Sable warehouse: Failure" in lines).is_true()
	assert_bool("The Sable warehouse still holds its people." in lines).is_true()
	await _card_then_board([Driver.OP_WAREHOUSE])
	assert_str(String(Quests.status(&"quest_slice_factors_books"))).is_equal("active")


func test_death_returns_to_the_hq_before_any_checkpoint_and_to_the_quay_bench_after_resting_there() -> void:
	_ok(await _d.night_to_warehouse(false))
	await _die_in_the_hold()
	var first := "%s %s" % [_d.here(), _d.player().global_position]
	assert_str(String(_d.here())).is_equal(String(Driver.HQ))
	assert_object(_d.player().global_position).is_equal(Driver.HQ_REST_FEET)
	_ok(await _d.hq_to_docks())
	_ok(await _d.reach(Driver.DOCKS_BENCH, &"SavePoint"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.save_menu().is_open, "the bench's save menu"))
	_ok(await _d.close_save_menu())
	assert_dict(SaveManager.get_last_checkpoint()).is_equal({"location_id": Driver.DOCKS, "spawn_id": &"rest"})
	_ok(await _d.docks_to_hatch())
	await _die_in_the_hold()
	print("QA_M13 death: before a checkpoint back at %s; after the bench back at %s %s; deaths %d respawns %d"
			% [first, _d.here(), _d.player().global_position, _d.deaths, _d.respawns])
	assert_str(String(_d.here())).is_equal(String(Driver.DOCKS))
	assert_object(_d.player().global_position).is_equal(Driver.DOCKS_BENCH)
	assert_int(_d.respawns).is_equal(2)


func test_the_bed_is_absent_until_the_captives_are_out() -> void:
	assert_bool(_d.present("Sleep")).is_false()
	_ok(await _d.read_packet())
	_ok(await _d.plan_warehouse())
	_ok(await _d.hq_to_docks())
	_ok(await _d.docks_to_hq())
	assert_str(String(NightCycle.get_phase())).is_equal(String(NightPhase.NIGHT))
	assert_bool(_d.present("Sleep")).override_failure_message("the bed at night before the captives").is_false()
	_d.player().place_at(Driver.BED_FEET, Vector2i.UP)
	await _d.hold(KEY_W, 30)
	assert_str(_d.target_name()).is_not_equal("Sleep")
	await _d.press(KEY_E)
	await _d.physics_frames(4)
	assert_int(_d.dawns.size()).is_equal(0)
	_ok(await _d.hq_to_docks())
	_ok(await _d.hanne_tip())
	_ok(await _d.docks_to_hatch())
	_ok(await _d.free_and_find())
	_ok(await _d.warehouse_to_hatch())
	_ok(await _d.docks_to_hq())
	assert_bool(_d.present("Sleep")).override_failure_message("no bed after the captives").is_true()
	_ok(await _d.reach(Driver.BED_FEET, &"Sleep"))


# --- Helpers --------------------------------------------------------------------------------------------

## Watches the clock for HELD_FRAMES physics frames while something is open: "<what> held" or "<what> ran".
func _held(what: String) -> String:
	var before: int = NightCycle.get_seconds_left()
	await _d.physics_frames(HELD_FRAMES)
	var now: int = NightCycle.get_seconds_left()
	return "%s %d -> %d %s" % [what, before, now, "held" if now == before else "ran"]


## The debug page's "5 s left", then the clock's own run to dawn and the forced retreat; waits for the report.
func _forced_dawn() -> void:
	var before: int = _d.dawns.size()
	var mark: int = _d.sfx.size()
	_ok(await _d.debug_night(&"seconds_nearly_dawn"))
	_ok(await _d.await_dawn(before, 12000))
	# The cue and its visual counterpart (the report's line, checked by the callers).
	assert_int(_d.count(AudioIds.FORCED_RETREAT, mark)).is_equal(1)
	assert_bool(_d.dawn_screen().get_report().forced_retreat).is_true()
	assert_str(String(_d.here())).is_equal(String(Driver.HQ))


func _card_then_board(expected: Array[StringName]) -> void:
	_ok(await _d.close_report())
	_ok(await _d.wait_until(func() -> bool: return _d.end_card().is_open(), "the end card", 2000))
	_ok(await _d.card_choose(false))
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "control after the card"))
	_ok(await _d.open_board())
	var notes: Array[StringName] = _d.board().get_note_ids()
	print("QA_M13 next dusk's board: %s" % [notes])
	assert_array(notes).is_equal(expected)
	_ok(await _d.close_screen(_d.board()))


## Stands still between the two keepers until they kill him, then waits for the respawn to finish.
func _die_in_the_hold() -> void:
	var deaths: int = _d.deaths
	var respawns: int = _d.respawns
	var keepers := _d.keepers()
	_d.player().place_at((keepers[0].global_position + keepers[1].global_position) / 2.0, Vector2i.DOWN)
	_ok(await _d.wait_until(func() -> bool: return _d.deaths > deaths, "the keepers to kill him", 30000))
	_ok(await _d.wait_until(func() -> bool: return _d.respawns > respawns and not SceneRouter.is_transitioning(),
			"the respawn", 8000))
	await _d.physics_frames(2)


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
