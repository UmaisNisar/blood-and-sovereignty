extends GdUnitTestSuite
## QA M14 pass 3 (the owner's acceptance points 8, 10, 11 and 12 of plan §4C), in the real game from the title:
## - 8 (G8): a quay guard taken down from behind leaves a body; his partner, on his own beat, finds it and
##   investigates, without a fight starting (Adrian is out of sight by the HQ door).
## - 10 (G10): a notice pushed on the real notice card while the gate fight is on waits off screen until the fight
##   is over, then stays up at least its reading time (the card's formula); another is put away by the dismiss key.
## - 11 (G11): in the real conversations, stepping back at a clarification beat records nothing: Ida's dismissal,
##   the Factor's three prices and the watch box (with the promise made) leave every saved section unchanged; taking
##   back Bram's threat leaves no threat tag.
## - 12 (G12): the dawn after that night opens the report on its sections, in the report's order.
## Saves: user://test_saves/m14_qa/qa3_world; settings: user://test_settings/m14_qa/qa3_world.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/qa3_world"
const SETTINGS := "user://test_settings/m14_qa/qa3_world.cfg"
const A := GuardAlert.Alert
## M14 §4G (F5): "The town" and "Your informants" join the order (a slice dawn now changes Lowtown).
const HEADING_ORDER: Array[String] = ["Important", "Tonight's operations", "Blame and consequences", "The families",
		"The town", "Rumours", "Your informants", "Your people", "The HQ", "Next"]
const PROBE_TITLE := "QA probe"
const PROBE_BODY := "A notice pushed during the fight, to see it wait until the fight is over."

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))


func after_test() -> void:
	await _s.stop()


func test_a_partner_finds_the_downed_guard_and_investigates() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_ok(await _d.wait_until(func() -> bool:
		return _d.guards().any(func(g: Guard) -> bool: return g.velocity.length() > 1.0), "a walking guard", 8000))
	var walker: Guard = _d.guards().filter(func(g: Guard) -> bool: return g.velocity.length() > 1.0)[0]
	var partner: Guard = _d.guards().filter(func(g: Guard) -> bool: return g != walker)[0]
	_ok(await _d.feed_from_behind(walker))
	assert_bool(walker.is_in_group(Enemy.BODY_GROUP)).is_true()
	assert_int(partner.get_alert()).is_equal(A.UNAWARE)
	_d.set_invulnerable(true)
	_d.player().place_at(Driver.DOCKS_FROM_HQ, Vector2i.DOWN)  # by the HQ door, out of the yard
	var start_ms: int = Time.get_ticks_msec()
	var alerts: Array[String] = []
	var watch := func() -> void:
		var word: String = A.keys()[partner.get_alert()]
		if alerts.is_empty() or alerts[alerts.size() - 1] != word:
			alerts.append(word)
	get_tree().physics_frame.connect(watch)
	var found := await _d.wait_until(func() -> bool: return partner.get_senses().knows(walker), "the partner to find the body",
			90000)
	var seconds: float = (Time.get_ticks_msec() - start_ms) / 1000.0
	await _d.wait_until(func() -> bool: return partner.get_alert() == A.INVESTIGATING, "the partner to investigate", 5000)
	_d.error = ""
	await _d.physics_frames(30)
	get_tree().physics_frame.disconnect(watch)
	print("QA3 partner %s found %s after %.1f s: %s; alerts %s, cause %s, engaged %s, sees Adrian %s" % [partner.name,
			walker.name, seconds, found, alerts, GuardAlert.Cause.keys()[partner.get_alert_rules().get_cause()],
			partner.is_engaged(), partner.sees(_d.player())])
	assert_bool(found).override_failure_message("the partner never found the body").is_true()
	assert_bool(A.keys()[A.INVESTIGATING] in alerts).override_failure_message("never investigated: %s" % [alerts]) \
			.is_true()
	assert_bool(partner.is_engaged()).override_failure_message("a body alone started a fight").is_false()


func test_a_notice_waits_out_the_fight_stays_its_reading_time_and_can_be_dismissed() -> void:
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	_ok(await _d.drain_cards(40000))
	_d.set_invulnerable(true)
	_ok(await _d.get_seen())
	var toast := _d.toast()
	toast.push(&"qa3_probe", PROBE_TITLE, PROBE_BODY)
	var shown_in_fight: Array[int] = []
	for i: int in 120:  # two seconds of the fight
		await _d.physics_frames(1)
		if toast.is_showing() and toast.get_current_key() == &"qa3_probe":
			shown_in_fight.append(i)
	assert_bool(_d.engaged().is_empty()).override_failure_message("the fight ended too soon to tell").is_false()
	assert_array(shown_in_fight).override_failure_message("shown during the fight").is_empty()
	_ok(await _d.defeat_all())
	_ok(await _d.wait_until(func() -> bool: return toast.is_showing() and toast.get_current_key() == &"qa3_probe",
			"the probe after the fight", 20000))
	var shown_ms: int = Time.get_ticks_msec()
	_ok(await _d.wait_until(func() -> bool: return toast.get_current_key() != &"qa3_probe", "the probe to end", 20000))
	var seconds: float = (Time.get_ticks_msec() - shown_ms) / 1000.0
	var formula: float = toast.reading_seconds((PROBE_TITLE + PROBE_BODY).length())
	print("QA3 probe notice: up %.2f s after the fight, formula %.2f s (min %.1f, max %.1f)" % [seconds, formula,
			toast.min_seconds, toast.max_seconds])
	assert_float(seconds).is_greater_equal(formula - 0.1)
	assert_float(formula).is_greater_equal(toast.min_seconds)
	# Dismissed with its key: gone within its fade.
	var dismissed: Array[StringName] = []
	var on_dismissed := func(key: StringName) -> void: dismissed.append(key)
	toast.dismissed.connect(on_dismissed)
	toast.push(&"qa3_probe_2", PROBE_TITLE, PROBE_BODY)
	_ok(await _d.wait_until(func() -> bool: return toast.is_showing() and toast.get_current_key() == &"qa3_probe_2",
			"the second probe", 20000))
	var key_shown := toast.get_dismiss_key()
	var pressed_ms: int = Time.get_ticks_msec()
	await _d.press(KEY_X)
	_ok(await _d.wait_until(func() -> bool: return toast.get_current_key() != &"qa3_probe_2", "the dismissed probe to go",
			2000))
	var gone_in: float = (Time.get_ticks_msec() - pressed_ms) / 1000.0
	toast.dismissed.disconnect(on_dismissed)
	print("QA3 dismiss: key shown '%s', gone %.2f s after X, dismissed %s" % [key_shown, gone_in, dismissed])
	assert_str(key_shown).is_equal("X")
	assert_array(dismissed).is_equal([&"qa3_probe_2"])
	assert_float(gone_in).is_less(toast.fade_seconds + 0.5)


func test_stepping_back_at_each_beat_records_nothing_then_the_dawn_report_sections() -> void:
	_ok(await _d.night_to_warehouse(false))
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	_ok(await _d.wait_until(func() -> bool: return _d.present("Grate"), "the grate", 2000))
	# Bram: the threat named, then taken back; no threat tag, and the captives go free.
	_beat(await _d.talk("Grate", ["Nobody hears about tonight"]), "Bram's beat")
	_ok(await _d.converse(["No. Sable"]))
	assert_bool(GameState.has_choice(&"threatened_innocent")).is_false()
	assert_bool(GameState.has_flag(&"flag_slice_captives_freed")).is_true()
	# Ida: the dismissal's beat, then "Wait.": nothing recorded between the beat and the next choice.
	_beat(await _d.talk_ida(["You wrote them down as cargo"]), "Ida's beat")
	var at_beat := _state()
	_beat(await _d.converse(["Wait."]), "Ida's next choice")
	_same(at_beat, _state(), "Ida: Wait.")
	_ok(await _d.converse(["I keep a room where the lock", "You have my word."]))
	assert_bool(GameState.has_flag(&"flag_slice_ida_left")).is_false()
	_ok(await _d.search_pay_desk(true))
	# The Factor: each price named, then stepped back from.
	_beat(await _d.talk("Factor", ["You can't afford me", "Every buyer's name"]), "the blackmail beat")
	for step: Array in [["Not yet.", "Draven sent me"], ["Forget Draven.", "No figure, Factor"],
			["No. Not like this."]]:
		var before := _state()
		_beat(await _d.converse([step[0]]), "after '%s'" % step[0])
		_same(before, _state(), "Factor: %s" % step[0])
		if step.size() > 1:
			_beat(await _d.converse([step[1]]), "the beat of '%s'" % step[1])
	_ok(await _d.converse(["Not tonight."]))
	assert_str(String(Quests.outcome(Driver.QUEST_SLICE))).is_empty()
	assert_bool(GameState.has_flag(&"flag_slice_factor_dead")).is_false()
	assert_bool(GameState.has_flag(&"flag_slice_factor_deceived")).is_false()
	# The watch box, with the promise to Ida made: its beat, then "Not yet.": nothing recorded.
	_ok(await _d.warehouse_to_hatch())
	_beat(await _d.talk("WatchBoxHook", []), "the watch box's beat")
	var at_box := _state()
	_ok(await _d.converse(["Not yet."]))
	_same(at_box, _state(), "watch box: Not yet.")
	assert_bool(GameState.has_choice(&"broke_deal")).is_false()
	# Point 12: home, the bed, the report's sections.
	_ok(await _d.docks_to_hq())
	_ok(await _d.sleep())
	var headings := Array(_d.dawn_screen().get_headings())
	print("QA3 dawn headings %s; lines %s" % [headings, _d.dawn_lines()])
	assert_array(headings).contains(["Tonight's operations", "Next"])
	assert_int(headings.size()).is_greater_equal(3)
	var order: Array = HEADING_ORDER.filter(func(h: String) -> bool: return h in headings)
	assert_array(headings).override_failure_message("headings out of order: %s" % [headings]).is_equal(order)
	_ok(await _d.close_report())


## Every saved section now (what a save would write), less the night clock's own time: it is held while a
## conversation is up and runs again once one ends, which is nothing a choice recorded.
func _state() -> Dictionary:
	var found: Dictionary = {}
	for key: String in SaveManager.MANAGERS:
		var data: Dictionary = (get_tree().root.get_node(SaveManager.MANAGERS[key]).call(&"to_save_data") as Dictionary)
		data = data.duplicate(true)
		if key == SaveManager.SECTION_NIGHT_CYCLE:
			data.erase("clock")
		found[key] = data
	return found


func _same(before: Dictionary, after: Dictionary, what: String) -> void:
	var changed: Array[String] = []
	for key: String in before:
		if str(before[key]) != str(after.get(key)):
			changed.append(key)
	print("QA3 %s: sections changed %s" % [what, changed])
	assert_array(changed).override_failure_message("%s recorded something in %s" % [what, changed]).is_empty()


## A conversation stopped at a choice on purpose (the driver's "no pick left"): the beat is waiting.
func _beat(ended: bool, what: String) -> void:
	# (The driver keeps its first error, which may be an earlier, harmless one; so the box itself is what is checked.)
	assert_bool(not ended and _d.box().is_open() and not _d.box().get_response_texts().is_empty()) \
			.override_failure_message("%s: no choice waiting (%s)" % [what, _d.error]).is_true()
	print("QA3 %s: the beat offers %s" % [what, _d.box().get_response_texts()])
	_d.error = ""


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
