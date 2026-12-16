extends GdUnitTestSuite
## QA M14 Addendum 2 (plan §4B F2, F4, F5, F9): the owner's ability and feeding checks in the real game from the
## title, on the quay, through the real keys (L Veil, Q Senses, F feed tapped once, K attack).
## - The bar holds exactly the three free abilities (§4C G2, G3) and shows no cost; the Veil refuses a press on its
##   2.5 s cooldown and the bar shows it; Senses stays on through 120 s of play (walking, veiling).
## - Feeding: one tap of F gives control back in about 1.0-1.2 s (§4C G4), restores Health and pulses the Health
##   bar; a fed guard offers no second feed; no townsperson is ever a feed target (a Talk prompt, F refused).
## - QA B2 in a fight: the feed hints never show once nobody is open to feeding, nor fight hints once the fight is over.
## - The claw combo in a real fight: each swing's hit lands on the guard (10, 10, 20) and the guard flinches.
## - A fed guard stays down after a bench save, a restart and Continue.
## Saves: user://test_saves/m14_qa/qa2_feed; settings: user://test_settings/m14_qa/qa2_feed.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/qa2_feed"
const SETTINGS := "user://test_settings/m14_qa/qa2_feed.cfg"
const OPEN_QUAY := Vector2(300, 200)
const TOWNSFOLK: Array[String] = ["Lamplighter", "Fishwife", "DockhandA", "DockhandB"]

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_d.watch_refusals()


func after_test() -> void:
	print("QA2 refusals this test: %s" % [_d.refusals])
	await _s.stop()


func test_free_abilities_spend_nothing_veil_refuses_on_cooldown_senses_stay_on_120_s() -> void:
	_d.player().place_at(OPEN_QUAY, Vector2i.RIGHT)
	await _d.physics_frames(4)
	var shown: Array = _d.ability_bar().get_slots().map(func(s: AbilityBarSlot) -> String:
		return "%s %s" % [s.get_status().id, _slot_texts(s)])
	print("QA2 bar slots: %s" % [shown])
	# M14 §4C (G2, G3): exactly Veil, Senses and Feed, and no ability costs anything, so no slot shows a number.
	assert_array(_d.ability_bar().get_slots().map(func(s: AbilityBarSlot) -> StringName: return s.get_status().id)) \
			.contains_exactly_in_any_order([&"blood_veil", &"enhanced_senses", &"feed"])
	var digits := RegEx.create_from_string("[0-9]")
	for slot: AbilityBarSlot in _d.ability_bar().get_slots():
		for text: String in _slot_texts(slot):
			assert_object(digits.search(text)).override_failure_message("a cost shown: %s" % [shown]).is_null()
	# Veil: free, then refused on its cooldown with the bar's feedback.
	await _d.press(Driver.KEY_VEIL)
	_ok(await _d.wait_until(func() -> bool: return not _d.veil().is_travelling(), "the veil", 2000))
	await _d.press(Driver.KEY_VEIL)
	await _d.physics_frames(12)
	var slot := _slot(&"blood_veil")
	print("QA2 veil refused: %s; slot dimmed %s shaking %s cover %d, bar word '%s'" % [
			_d.refused(&"blood_veil", AbilityStatus.REASON_COOLDOWN), slot.is_dimmed(), slot.is_shaking(),
			slot.get_cover_height(), _d.ability_bar().get_word()])
	assert_bool(_d.refused(&"blood_veil", AbilityStatus.REASON_COOLDOWN)).is_true()
	assert_int(slot.get_cover_height()).is_greater(0)
	assert_bool(slot.is_shaking() or not _d.ability_bar().get_word().is_empty()) \
			.override_failure_message("no visible refusal feedback").is_true()
	# Senses on, then 120 s of play: walk back and forth, veil now and then.
	await _d.press(KEY_Q)
	_ok(await _d.wait_until(_d.senses().is_active, "Senses on", 1000))
	var start_ms: int = Time.get_ticks_msec()
	var start_frame: int = Engine.get_physics_frames()
	var off_at: float = -1.0
	var leg: int = 0
	while Engine.get_physics_frames() - start_frame < 120 * 60 + 30:
		if leg % 8 == 0:
			_d.player().place_at(OPEN_QUAY, Vector2i.RIGHT)
		var code: Key = KEY_D if leg % 2 == 0 else KEY_A
		_d.key(code, true)
		await _d.physics_frames(40)
		_d.key(code, false)
		if leg % 5 == 0:
			await _d.press(Driver.KEY_VEIL)
		await _d.physics_frames(20)
		leg += 1
		if not _d.senses().is_active() and off_at < 0.0:
			off_at = (Engine.get_physics_frames() - start_frame) / 60.0
	var played: float = (Engine.get_physics_frames() - start_frame) / 60.0
	print("QA2 senses: %.1f s of play (%.1f s wall), still on %s, went off at %.1f s, guards engaged %d"
			% [played, (Time.get_ticks_msec() - start_ms) / 1000.0, _d.senses().is_active(), off_at, _d.engaged().size()])
	assert_float(played).is_greater_equal(120.0)
	assert_bool(_d.senses().is_active()).override_failure_message("Senses went off at %.1f s" % off_at).is_true()


func test_one_tap_feeds_restores_and_gives_control_back_and_never_twice_never_townsfolk() -> void:
	# Townsfolk first: a Talk prompt, never a feed.
	for who: String in TOWNSFOLK:
		var npc := _d.node(who) as Npc
		assert_object(npc).override_failure_message("no %s on the quay" % who).is_not_null()
		if npc == null:
			continue
		_ok(await _d.approach_npc(npc))
		var feed_status := _d.status_of(&"feed")
		var cue: Variant = _d.takedown_cue().call(&"get_target")
		_d.refusals.clear()
		await _d.press(KEY_F)
		await _d.physics_frames(6)
		print("QA2 %s: prompt '%s', feed reason '%s', cue %s, F refused %s, state %s" % [who, _d.prompt().get_text(),
				feed_status.unavailable_reason, cue, _d.refused(&"feed", AbilityStatus.REASON_NO_TARGET),
				_d.player().get_state()])
		assert_str(_d.prompt().get_text()).contains("Talk")
		assert_str(String(feed_status.unavailable_reason)).is_equal(String(AbilityStatus.REASON_NO_TARGET))
		assert_object(cue).is_null()
		assert_bool(_d.refused(&"feed", AbilityStatus.REASON_NO_TARGET)).is_true()
		assert_int(_d.player().get_state()).is_not_equal(Player.State.FEED)
	# A takedown on a walking guard from behind, with one tap of F.
	var health := _d.player().get_health()
	health.take_damage(DamageInfo.make(40, Vector2.LEFT, 0.0, DamageInfo.ENEMY_MELEE, false, null))
	await _d.physics_frames(30)
	var hp_before: int = health.current
	_ok(await _d.wait_until(func() -> bool:
		return _d.guards().any(func(g: Guard) -> bool: return g.velocity.length() > 1.0), "a walking guard", 6000))
	var walker: Guard = _d.guards().filter(func(g: Guard) -> bool: return g.velocity.length() > 1.0)[0]
	var going: Vector2 = walker.velocity.normalized()
	_d.player().place_at(walker.global_position - going * 12.0, Vector2i(roundi(going.x), roundi(going.y)))
	await _d.physics_frames(1)
	var pulses: Array[bool] = []  # M14 G3: only the Health bar is left to pulse
	var sample := func() -> void: pulses.append(_d.hud().is_pulsing())
	get_tree().physics_frame.connect(sample)
	var pressed_frame: int = Engine.get_physics_frames()
	var pressed_ms: int = Time.get_ticks_msec()
	await _d.press(KEY_F)  # down 2 frames, up: a tap
	var fed_state_seen: bool = _d.player().get_state() == Player.State.FEED
	_ok(await _d.wait_until(func() -> bool:
		fed_state_seen = fed_state_seen or _d.player().get_state() == Player.State.FEED
		return fed_state_seen and _d.player().get_state() != Player.State.FEED and _d.player().is_input_enabled(),
		"control back after the feed", 3000))
	var control_s: float = (Engine.get_physics_frames() - pressed_frame) / 60.0
	var wall_s: float = (Time.get_ticks_msec() - pressed_ms) / 1000.0
	var from := _d.player().global_position
	_d.key(KEY_S, true)
	await _d.physics_frames(8)
	_d.key(KEY_S, false)
	var moved: float = _d.player().global_position.distance_to(from)
	await _d.physics_frames(4)
	get_tree().physics_frame.disconnect(sample)
	var pulsed: bool = pulses.has(true)
	print("QA2 tap feed on %s: press-to-control %.2f s game (%.2f s wall), moved %.1f px after; Health %d -> %d, fed %s, pulses %s"
			% [walker.name, control_s, wall_s, moved, hp_before, health.current,
			walker.get_feedable().was_fed(), pulsed])
	assert_bool(walker.get_feedable().was_fed()).is_true()
	assert_float(control_s).is_between(1.0, 1.2)  # §4C G4: about 1.0-1.2 s, longer than F4's 0.6 s, never tedious
	assert_float(moved).is_greater(2.0)
	assert_int(health.current).is_greater(hp_before)
	assert_bool(pulsed).is_true()
	# No second feed on the same enemy.
	_d.player().place_at(walker.global_position + Vector2(-10, 0), Vector2i.RIGHT)
	await _d.physics_frames(8)
	_d.refusals.clear()
	await _d.press(KEY_F)
	await _d.physics_frames(30)
	print("QA2 second feed on %s: can feed %s, refused %s, state %s" % [walker.name,
			walker.get_feedable().can_feed(), _d.refusals, _d.player().get_state()])
	assert_bool(walker.get_feedable().can_feed()).is_false()
	assert_bool(_d.refused(&"feed", AbilityStatus.REASON_NO_TARGET)).is_true()


func test_the_claw_combo_lands_each_swing_and_the_guard_flinches() -> void:
	_d.set_invulnerable(true)
	_ok(await _d.get_seen())
	var target: Guard = _d.guards()[0]
	var flinches: Array[int] = []
	var was: bool = false
	var watch := func() -> void:
		var now: bool = is_instance_valid(target) and target.get_visuals().is_flinching()
		if now and not was:
			flinches.append(Engine.get_physics_frames())
		was = now
	get_tree().physics_frame.connect(watch)
	_ok(await _d.wait_until(func() -> bool:
		return target.get_state() in [Driver.S.RECOVER, Driver.S.IDLE, Driver.S.CHASE], "an opening", 6000))
	var side: Vector2i = Vector2i.RIGHT if _d.player().global_position.x <= target.global_position.x else Vector2i.LEFT
	_d.player().place_at(target.global_position - Vector2(side) * 14.0, side)
	await _d.physics_frames(1)
	_d.hits.clear()
	var hp_start: int = target.get_health().current
	for swing: int in 3:  # K tapped three times, 0.2 s apart (each press during a swing is buffered)
		await _d.tap(Driver.KEY_ATTACK)
		await _d.physics_frames(12)
	await _d.wait_until(func() -> bool: return not _d.melee().combo.is_swinging(), "the combo to end", 2000)
	await _d.physics_frames(10)
	get_tree().physics_frame.disconnect(watch)
	var on_target: Array = _d.hits.filter(func(h: Array) -> bool: return h[3] == String(target.name))
	print("QA2 claw combo on %s: Health %d -> %d, hits %s, flinches %d, state %s, defeated %s" % [target.name, hp_start,
			target.get_health().current, on_target, flinches.size(), target.get_state(), target.is_defeated()])
	assert_array(on_target.map(func(h: Array) -> int: return int(h[0]))).is_equal([10, 10, 20])
	assert_int(flinches.size()).is_greater_equal(2)


func test_a_fed_guard_stays_down_after_a_bench_save_restart_and_continue() -> void:
	_ok(await _d.wait_until(func() -> bool:
		return _d.guards().any(func(g: Guard) -> bool: return g.velocity.length() > 1.0), "a walking guard", 6000))
	var walker: Guard = _d.guards().filter(func(g: Guard) -> bool: return g.velocity.length() > 1.0)[0]
	var fed_name := String(walker.name)
	var going: Vector2 = walker.velocity.normalized()
	_d.player().place_at(walker.global_position - going * 12.0, Vector2i(roundi(going.x), roundi(going.y)))
	await _d.physics_frames(1)
	await _d.press(KEY_F)
	_ok(await _d.wait_until(walker.get_feedable().was_fed, "the takedown", 3000))
	await _d.physics_frames(30)
	var down: Array[StringName] = []
	for flag: StringName in [&"flag_slice_quay_guard_a_down", &"flag_slice_quay_guard_b_down"]:
		if GameState.has_flag(flag):
			down.append(flag)
	_ok(await _d.reach(Driver.DOCKS_BENCH, &"SavePoint"))
	await _d.press(KEY_E)
	_ok(await _d.wait_until(_d.save_menu().is_open, "the bench's save menu"))
	_ok(await _d.save_to_slot(2))
	_ok(await _d.close_save_menu())
	var title: TitleScreen = await _s.restart_to_title()
	await _d.frames(2)
	_ok(await _d.continue_game(title))
	await _d.physics_frames(20)
	var standing: Array = _d.guards().map(func(g: Guard) -> String: return String(g.name))
	print("QA2 fed %s (flags %s); after Continue at %s: guards standing %s" % [fed_name, down, _d.here(), standing])
	assert_int(down.size()).is_equal(1)
	assert_str(String(_d.here())).is_equal(String(Driver.DOCKS))
	assert_int(standing.size()).is_equal(1)
	assert_bool(fed_name in standing).override_failure_message("the fed guard is back").is_false()


## QA B2 in a fight: the wind-up hint ("He is winding up to swing", event enemy_wind_up) is offered during the gate
## fight; once every guard is down it must not show (no one is winding up). Seen in the exported build (QA2 smoke).
func test_combat_hints_never_show_after_the_fight_is_over() -> void:
	_d.set_invulnerable(true)
	_ok(await _d.get_seen())
	var shown: Array[String] = []
	var on_shown := func(key: StringName) -> void:
		shown.append("%s (guards standing %d)" % [key, _d.guards().size()])
	_d.hint_card().displayed.connect(on_shown)
	_ok(await _d.wait_until(func() -> bool: return _d.queued_hints().size() > 0 or _d.hint_card().is_showing(),
			"a combat hint", 6000))
	_ok(await _d.defeat_all())
	var waiting_at_end := _d.queued_hints()
	await _d.drain_cards(40000)
	_d.hint_card().displayed.disconnect(on_shown)
	print("QA2 combat hints: waiting when the last guard fell %s; shown %s" % [waiting_at_end, shown])
	var late: Array = shown.filter(func(line: String) -> bool:
		# §4C: the Bolt and Grasp hints are gone; the fight-moment hints left are FIGHT_EVENTS' (engaged, staggered).
		return (line.begins_with("hint_combat") or line.begins_with("hint_staggered")) and line.ends_with("standing 0)"))
	assert_array(late).override_failure_message("a fight hint showed after the fight: %s" % [shown]).is_empty()


## Every visible label text inside `slot` (its key, any glyph or word).
func _slot_texts(slot: AbilityBarSlot) -> PackedStringArray:
	var found := PackedStringArray()
	for node: Node in slot.find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			found.append(label.text)
	return found


func _slot(id: StringName) -> AbilityBarSlot:
	for slot: AbilityBarSlot in _d.ability_bar().get_slots():
		if slot.get_status().id == id:
			return slot
	return null


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
