extends GdUnitTestSuite
## QA M14, scenarios 3 and 5 (owner criteria 3 and 5), in the real game from the title.
## 3, the warehouse entrance: on the quay the canal hatch is drawn before Adrian knows of it, and the prompt to look
## at it sits on the hatch itself; looking finds it (no Hanne needed); then the open hatch is drawn and "Climb down"
## is offered on the hatch, which leads into the hold; the front (cargo) door leads in too, by the stealth crossing;
## both lead back out.
## 5, freeing the captives: both keepers down; the grate offers "Open" with the grate hint once; Bram's conversation;
## the captives are gone from the hold afterwards; the tracker moves on to the ledger.
## Saves: user://test_saves/m14_qa/warehouse; settings: user://test_settings/m14_qa/warehouse.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/warehouse"
const SETTINGS := "user://test_settings/m14_qa/warehouse.cfg"
const CAPTIVES: Array[String] = ["CaptiveOlderMan", "CaptiveSeamstress", "CaptiveDockhandA", "CaptiveDockhandB",
		"CaptiveSailor", "Bram"]

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_d.watch_cards()


func after_test() -> void:
	await _s.stop()


func test_the_hatch_is_drawn_and_used_on_the_hatch_itself_and_leads_in_and_out() -> void:
	var closed := _d.node("CanalHatch") as Node2D
	assert_bool(_d.present("CanalHatch")).override_failure_message("the closed hatch is not drawn").is_true()
	assert_bool(_d.present("DoorToHatch")).override_failure_message("the hatch is usable before it is found").is_false()
	assert_bool(_d.present("InspectHatch")).is_true()
	_ok(await _d.approach("InspectHatch"))
	var look := _d.interactor().target
	var look_gap: float = look.global_position.distance_to(closed.global_position)
	print("QA_M14 hatch (closed) at %s; prompt '%s' on %s at %s, %.0f px from the hatch art; prompt shown %s"
			% [closed.global_position, look.verb, look.name, look.global_position, look_gap, _d.prompt().visible])
	assert_float(look_gap).is_less_equal(12.0)
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.notice().is_open, "the hatch's notice", 2000))
	var lines := await _d.read_notice()
	print("QA_M14 hatch looked at: %s" % [lines])
	assert_bool(GameState.has_flag(&"flag_slice_found_hatch")).is_true()
	await _d.physics_frames(4)
	assert_bool(_d.present("CanalHatchOpen")).override_failure_message("the open hatch is not drawn").is_true()
	assert_bool(_d.present("CanalHatch")).override_failure_message("the closed hatch still drawn").is_false()
	_ok(await _d.approach("DoorToHatch"))
	var door := _d.interactor().target
	var door_gap: float = door.global_position.distance_to((_d.node("CanalHatchOpen") as Node2D).global_position)
	print("QA_M14 hatch (open): prompt '%s' %.0f px from the hatch art" % [door.verb, door_gap])
	assert_str(door.verb).is_equal("Climb down")
	assert_float(door_gap).is_less_equal(12.0)
	await _d.press(KEY_E)
	_ok(await _d.wait_until(func() -> bool: return _d.here() == Driver.WAREHOUSE and not SceneRouter.is_transitioning(),
			"the hold by the hatch"))
	print("QA_M14 down the hatch: %s at %s" % [_d.here(), _d.player().global_position])
	_ok(await _d.warehouse_to_hatch())
	assert_str(String(_d.here())).is_equal(String(Driver.DOCKS))
	print("QA_M14 hatch hints shown: %s" % [_d.hints_shown])


func test_the_front_door_leads_in_by_the_crossing_and_back_out() -> void:
	_ok(await _d.sneak_across())
	assert_str(String(_d.here())).is_equal(String(Driver.WAREHOUSE))
	print("QA_M14 front door: in at %s, guards %s" % [_d.player().global_position, _d.guard_alerts])
	_ok(await _d.warehouse_to_front())
	assert_str(String(_d.here())).is_equal(String(Driver.DOCKS))


func test_freeing_the_captives_drops_the_stale_grate_hint_bram_and_the_captives_leave() -> void:
	_ok(await _d.hanne_tip() and await _d.docks_to_hatch())
	for name: String in CAPTIVES:
		assert_bool(_d.present(name)).override_failure_message("%s is not in the hold" % name).is_true()
	assert_bool(_d.present("Grate")).override_failure_message("the grate opens with the keepers up").is_false()
	var tracker_before := await _d.tracker_now()
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	_ok(await _d.wait_until(func() -> bool: return _d.present("Grate"), "the grate", 2000))
	_ok(await _d.approach("Grate"))
	print("QA_M14 grate prompt '%s' (prompt visible %s, text '%s')" % [_d.interactor().target.verb,
			_d.prompt().visible, _d.prompt().get_text()])
	assert_str(_d.interactor().target.verb).is_equal("Open")
	# Offered when Adrian reaches the grate (queued on the card or showing); the card shows hints one at a time,
	# oldest first, so how long it waits depends on what queued before it (recorded, judged in the report).
	await _d.physics_frames(4)
	var asked: int = Time.get_ticks_msec()
	var queue := _d.queued_hints()
	print("QA_M14 at the grate: hint card on '%s', queued %s; shown so far %s" % [_d.hint_card().get_current_key(),
			queue, _d.hints_shown])
	assert_bool(queue.has(&"hint_grate") or _d.hint_card().get_current_key() == &"hint_grate") \
			.override_failure_message("the grate hint was not offered at the grate").is_true()
	var said := PackedStringArray()
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.box().is_open, "Bram's conversation", 2000))
	_ok(await _d.converse(["Go out by the canal hatch"], said))
	print("QA_M14 Bram: %s" % [said])
	assert_bool(GameState.has_flag(&"flag_slice_captives_freed")).is_true()
	# M14 F8 / QA B3: they walk out through the pen door to the hatch one at a time (StoryExit), then are gone.
	await _d.physics_frames(6)
	assert_bool(_d.present("Bram")).override_failure_message("Bram vanished as the box closed").is_true()
	var all_gone := func() -> bool: return CAPTIVES.all(func(n: String) -> bool: return not _d.present(n))
	await _d.wait_until(all_gone, "the captives to walk out", 15000)
	_d.error = ""
	var left := PackedStringArray()
	for name: String in CAPTIVES:
		if _d.present(name):
			left.append(name)
	print("QA_M14 captives still in the hold after walking out: %s" % [left])
	assert_array(Array(left)).is_empty()
	var tracker_after := await _d.tracker_now()
	print("QA_M14 tracker before the keepers '%s', after the grate '%s'" % [tracker_before, tracker_after])
	assert_str(tracker_after).contains("ledger")
	# M14 §4B (QA B2 fix): the grate was opened at once, so the hint's own condition (captives not yet freed) no
	# longer holds and the queue drops it instead of showing it late. A stale hint is never shown nor marked seen.
	# M14 §4C G10: an entry may now wait behind a notice held for the fight's end or the conversation; the card's
	# gate drops it when its turn comes. So let the cards run through what they hold, then check.
	await _d.physics_frames(30)
	print("QA_M14 cards right after the grate: hint card '%s' waiting %s; toast '%s' waiting %s" % [
			_d.hint_card().get_current_key(), _d.queued_hints(), _d.toast().get_current_key(),
			_d.toast().get_queued_keys()])
	_ok(await _d.drain_cards(40000))
	print("QA_M14 grate hint after the grate opened: shown %d time(s), %d ms after it was offered" % [
			_d.hint_count(&"hint_grate"), Time.get_ticks_msec() - asked])
	print("QA_M14 hints shown [key, where]: %s" % [_d.hints_shown.map(func(e: Array) -> Array: return [e[0], e[1]])])
	assert_int(_d.hint_count(&"hint_grate")).override_failure_message("a stale grate hint was shown").is_equal(0)
	assert_bool(_d.queued_hints().has(&"hint_grate")).override_failure_message("a stale grate hint still waits") \
			.is_false()
	assert_bool(GameState.has_flag(&"flag_hint_grate")).is_false()
	# Back to the quay and into the hold again: with the captives freed, the grate hint never comes back.
	_ok(await _d.warehouse_to_hatch() and await _d.docks_to_hatch())
	await _d.physics_frames(30)
	assert_int(_d.hint_count(&"hint_grate")).is_equal(0)
	print("QA_M14 hints in this run: %s" % [_d.hint_keys()])


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
