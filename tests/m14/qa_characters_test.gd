extends GdUnitTestSuite
## QA M14, scenario 8 (owner criterion 9: characters consistent; R10, the Factor never vanishes), in the real game
## from the title. For each of the Factor's endings it records him before, during and after the conversation and
## after leaving and coming back: blackmail and walking away, he stays at his desk; the frame's lie, he walks out up
## the back stair on screen (sampled while he walks); eliminate, a fade with the aftermath behind it and Adrian's
## lines, then he is gone and the aftermath stays. Ida, Hanne and Bram: where each is at each step of a night (never
## in two places, never gone without the story moving them).
## Saves: user://test_saves/m14_qa/characters; settings: user://test_settings/m14_qa/characters.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/characters"
const SETTINGS := "user://test_settings/m14_qa/characters.cfg"

var _s: Session = null
var _d: Driver = null
## Factor samples while the conversation and what follows run: [present, position, screen fade alpha].
var _samples: Array[Array] = []
var _sampling: bool = false


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))
	_samples.clear()
	get_tree().process_frame.connect(_sample)


func after_test() -> void:
	if get_tree().process_frame.is_connected(_sample):
		get_tree().process_frame.disconnect(_sample)
	await _s.stop()


func test_blackmail_he_stays() -> void:
	await _ending("blackmail", true)


func test_walking_away_he_stays() -> void:
	await _ending("leave", true)


func test_the_frame_lie_he_walks_out_on_screen() -> void:
	await _ending("deceive", false)
	var moving: int = 0
	var last := Vector2.INF
	for sample: Array in _samples:
		if sample[0] and last != Vector2.INF and (sample[1] as Vector2).distance_to(last) > 0.1:
			moving += 1
		if sample[0]:
			last = sample[1]
	print("QA_M14 Factor deceived: %d frames shown walking before he left" % moving)
	assert_int(moving).override_failure_message("he vanished without walking").is_greater(10)


func test_eliminate_fades_to_the_aftermath() -> void:
	await _ending("eliminate", false)
	var fade_peak: float = 0.0
	for sample: Array in _samples:
		fade_peak = maxf(fade_peak, sample[2])
	print("QA_M14 Factor eliminated: screen fade peak alpha %.2f; aftermath present %s; chair concealed %s" % [
			fade_peak, _d.present("Aftermath"), not _d.present("DeskChair")])
	assert_float(fade_peak).override_failure_message("no fade").is_greater(0.5)
	assert_bool(_d.present("Aftermath")).is_true()


func test_ida_hanne_and_bram_through_a_night() -> void:
	var rows: Array[String] = []
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	rows.append(_where("quay, before"))
	assert_bool(_d.present("Hanne")).is_true()
	assert_bool(_d.present("Bram")).override_failure_message("Bram on the quay before he is freed").is_false()
	_ok(await _d.hanne_tip() and await _d.docks_to_hatch())
	rows.append(_where("hold, keepers up"))
	assert_bool(_d.present("Bram") and _d.present("Ida")).is_true()
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	_ok(await _d.wait_until(func() -> bool: return _d.present("Grate"), "the grate", 2000))
	_ok(await _d.open_grate())
	await _d.physics_frames(4)
	rows.append(_where("hold, captives freed"))
	# M14 F8 / QA B3: they walk out to the hatch (Bram last), then are gone.
	_ok(await _d.wait_until(func() -> bool: return not _d.present("Bram"), "Bram to walk out of the hold", 15000))
	assert_bool(_d.present("Ida")).override_failure_message("Ida left with the others").is_true()
	_ok(await _d.talk_ida(["I keep a room where the lock", "You have my word."]))
	rows.append(_where("hold, Ida heard"))
	_ok(await _d.search_pay_desk(true) and await _d.meet_factor("blackmail"))
	_ok(await _d.warehouse_to_hatch())
	rows.append(_where("quay, after"))
	assert_bool(_d.present("Bram")).override_failure_message("Bram not home on the quay").is_true()
	assert_bool(_d.present("Hanne")).is_true()
	var said := PackedStringArray()
	_ok(await _d.talk("Bram", [], said))
	print("QA_M14 Bram on the quay: %s" % [said])
	_ok(await _d.docks_to_hq())
	rows.append(_where("HQ, night"))
	_ok(await _d.sleep() and await _d.close_report())
	_ok(await _d.wait_until(func() -> bool: return _d.end_card().is_open(), "the end card", 4000))
	_ok(await _d.card_choose(false))
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "control after the card"))
	rows.append(_where("HQ, dusk 2"))
	assert_bool(_d.present("Ida")).override_failure_message("Ida joined but is not at the HQ").is_true()
	for row: String in rows:
		print("QA_M14 people %s" % row)


func test_when_bram_the_captives_and_ida_leave_the_hold() -> void:
	_ok(await _d.night_to_warehouse(false))
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	_ok(await _d.wait_until(func() -> bool: return _d.present("Grate"), "the grate", 2000))
	var watch := {"name": "CaptiveSailor", "log": []}
	var probe := func() -> void:
		(watch["log"] as Array).append([_d.box().is_open(), _d.present(String(watch["name"])), _d.box().get_text().left(40)])
	get_tree().process_frame.connect(probe)
	_ok(await _d.open_grate())
	var grate_log: Array = (watch["log"] as Array).duplicate()
	watch["name"] = "Ida"
	watch["log"] = []
	_ok(await _d.talk_ida(["I keep a room where the lock", "You have my word."]))
	await _d.physics_frames(30)
	get_tree().process_frame.disconnect(probe)
	for pair: Array in [["captives (grate)", grate_log], ["Ida", watch["log"]]]:
		var gone_mid_talk: Array = (pair[1] as Array).filter(func(e: Array) -> bool: return e[0] and not e[1])
		var first_gone: Array = []
		for e: Array in pair[1]:
			if not e[1]:
				first_gone = e
				break
		print("QA_M14 %s: %d frames sampled; first frame gone %s; frames gone while the box was still open: %d"
				% [pair[0], (pair[1] as Array).size(), first_gone, gone_mid_talk.size()])


## Plays to the Factor and takes `decision`; checks him before, during, after and after coming back.
func _ending(decision: String, stays: bool) -> void:
	_ok(await _d.night_to_warehouse(false))
	_ok(await _d.free_and_find())
	var factor := _d.node("Factor") as Node2D
	var at := factor.global_position
	assert_bool(_d.present("Factor")).override_failure_message("the Factor is not at his desk").is_true()
	_sampling = true
	if decision == "leave":
		_ok(await _d.talk("Factor", ["Count your losses"]))
	else:
		_ok(await _d.meet_factor(decision))
	# Whatever the story stages (a walk, a fade and lines) plays out first.
	_ok(await _d.wait_until(func() -> bool:
		for exit: Node in factor.get_children():
			if exit is StoryExit and (exit as StoryExit).is_playing():
				return false
		return not _d.box().is_open(), "the Factor's exit to finish", 8000))
	await _d.physics_frames(10)
	_sampling = false
	var after_present: bool = _d.present("Factor")
	var after_at: Vector2 = factor.global_position if is_instance_valid(factor) else Vector2.INF
	_ok(await _d.warehouse_to_hatch() and await _d.docks_to_hatch())
	var back_present: bool = _d.present("Factor")
	print("QA_M14 Factor %s: before at %s; %d samples (first %s, last %s); after %s at %s; after leaving and returning %s"
			% [decision, at, _samples.size(), _samples.front() if not _samples.is_empty() else [],
			_samples.back() if not _samples.is_empty() else [], after_present, after_at, back_present])
	var during: Array = _samples.slice(0, 5)
	for sample: Array in during:
		assert_bool(sample[0]).override_failure_message("he vanished as the talk began").is_true()
	assert_bool(after_present).is_equal(stays)
	assert_bool(back_present).is_equal(stays)
	if stays:
		assert_vector(after_at).is_equal(at)


func _where(step: String) -> String:
	return "%s @ %s: Ida %s, Hanne %s, Bram %s" % [step, _d.here(), _d.present("Ida"), _d.present("Hanne"),
			_d.present("Bram")]


func _sample() -> void:
	if not _sampling or _d == null or _d.main == null:
		return
	var factor := _d.node("Factor") as Node2D
	var alpha: float = 0.0
	if factor != null:  # StoryExit's own fade layer (Night 1 over everything), while it plays
		for rect: Node in factor.find_children("*", "ColorRect", true, false):
			alpha = maxf(alpha, (rect as ColorRect).color.a)
	_samples.append([_d.present("Factor"), factor.global_position if factor != null else Vector2.INF, alpha])


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
