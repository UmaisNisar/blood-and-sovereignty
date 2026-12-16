extends GdUnitTestSuite
## QA M14, scenario 10 (owner criterion 11: the HQ's sound and the fire), in the real game from the title, with the
## suite's own settings file. Audio requests are what the Audio autoload records and signals (the run has no audio
## device: headless, or the Dummy driver). Checks: the HQ's fireplace is shown, its frames change and its light moves
## with them; the fire ambience is requested at the HQ (which has the fire) and not on the quay or in the warehouse;
## no ambience layer anywhere in the slice is a ticking clock (the stream files are named; the dusk tower bell is a
## sound effect, recorded separately); the text tick plays while a line types, far fewer than its letters, never two
## within the minimum gap; turned off on the real audio settings screen ("Text sounds"), no tick plays, and the
## setting lands in the suite's own settings file.
## Saves: user://test_saves/m14_qa/hq_audio; settings: user://test_settings/m14_qa/hq_audio.cfg.

const Session := preload("res://tests/m14/qa_session_m14.gd")
const Driver := preload("res://tests/m14/qa_driver_m14.gd")
const SAVE_DIR := "user://test_saves/m14_qa/hq_audio"
const SETTINGS := "user://test_settings/m14_qa/hq_audio.cfg"

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_m14(self, SAVE_DIR, SETTINGS)
	_ok(await _d.new_game(_s.title))


func after_test() -> void:
	await _s.stop()


func test_the_fire_is_shown_animated_and_heard_only_at_the_hq_and_no_clock_ticks() -> void:
	var fire := _d.node("FireplaceFire") as FireplaceFire
	assert_object(fire).is_not_null()
	assert_bool(fire.is_visible_in_tree()).is_true()
	var frames: Dictionary[int, bool] = {}
	var energies: Dictionary[float, bool] = {}
	var light := fire.get_node(^"FireLight") as PointLight2D
	for i: int in 90:
		await get_tree().process_frame
		frames[fire.get_frame()] = true
		energies[snappedf(light.energy, 0.001)] = true
	print("QA_M14 fireplace: %d distinct frames, light energies %s, light on %s" % [frames.size(), energies.keys(),
			light.enabled])
	assert_int(frames.size()).is_greater(2)
	assert_int(energies.size()).is_greater(1)
	var per_place: Dictionary[StringName, Array] = {}
	per_place[_d.here()] = Audio.current_ambience()
	_ok(await _d.read_packet() and await _d.plan_warehouse() and await _d.hq_to_docks())
	await _d.physics_frames(10)
	per_place[_d.here()] = Audio.current_ambience()
	_ok(await _d.hanne_tip() and await _d.docks_to_hatch())
	await _d.physics_frames(10)
	per_place[_d.here()] = Audio.current_ambience()
	_ok(await _d.warehouse_to_hatch() and await _d.docks_to_hq())
	await _d.physics_frames(10)
	var back: Array[StringName] = Audio.current_ambience()
	for place: StringName in per_place:
		var files := PackedStringArray()
		for id: StringName in per_place[place]:
			var data := Audio.content.find_ambience(id)
			files.append("%s=%s" % [id, data.stream.resource_path.get_file() if data and data.stream else "?"])
		print("QA_M14 ambience at %s: %s" % [place, files])
		for file: String in files:
			assert_str(file.to_lower()).override_failure_message("a clock in %s: %s" % [place, file]) \
					.not_contains("tick")
			assert_str(file.to_lower()).override_failure_message("a clock in %s: %s" % [place, file]) \
					.not_contains("clock")
	assert_array(per_place[Driver.HQ]).contains([AudioIds.AMB_FIRE])
	assert_array(back).contains([AudioIds.AMB_FIRE])
	assert_array(per_place[Driver.DOCKS]).not_contains([AudioIds.AMB_FIRE])
	assert_array(per_place[Driver.WAREHOUSE]).not_contains([AudioIds.AMB_FIRE])
	print("QA_M14 sound effects heard this run: %s" % [_unique(_d.sfx_ids())])
	for id: StringName in _d.sfx_ids():
		assert_str(String(id)).not_contains("tick_clock")


func test_the_text_tick_is_rate_limited_and_obeys_the_setting() -> void:
	var from: int = _d.sfx.size()
	_ok(await _d.use("ContactPacket"))
	_ok(await _d.wait_until(_d.box().is_open, "the letter", 2000))
	_ok(await _d.wait_until(_d.box().is_line_complete, "the first line to type", 6000))
	var line := _d.box().get_text()
	var ticks := _d.entries(AudioIds.TEXT_TICK, from)
	var letters: int = 0
	for i: int in line.length():
		if TypingTicks.is_voiced(line[i]):
			letters += 1
	var gaps := PackedInt32Array()
	for i: int in range(1, ticks.size()):
		gaps.append(int(ticks[i][3]) - int(ticks[i - 1][3]))
	print("QA_M14 text tick on '%s…': %d letters, %d ticks, gaps (ms) %s" % [line.left(40), letters, ticks.size(), gaps])
	assert_int(ticks.size()).is_greater(0)
	assert_int(ticks.size()).is_less_equal(ceili(letters / float(TypingTicks.CHARACTERS_PER_TICK)) + 1)
	for gap: int in gaps:
		assert_int(gap).is_greater_equal(int(TypingTicks.MIN_GAP_MS) - 1)
	_ok(await _d.converse(["A man with two sets of books"]))
	# Off on the real settings screen.
	_ok(await _d.open_pause())
	_ok(await _d.open_audio_from_pause())
	_ok(await _d.audio_to_row(AudioSettingsScreen.ROWS.find(AudioSettingsScreen.TEXT_SOUNDS)))
	await _d.menu_accept()
	assert_bool(Audio.text_sounds_enabled()).override_failure_message("interact did not turn Text sounds off") \
			.is_false()
	await _d.menu_back()
	await _d.physics_frames(4)
	await _d.menu_back()
	_ok(await _d.wait_until(func() -> bool: return _d.player().is_input_enabled(), "back to play", 3000))
	var config := ConfigFile.new()
	var read := config.load(SETTINGS)
	print("QA_M14 settings file %s: load %s, sections %s, text sounds %s" % [ProjectSettings.globalize_path(SETTINGS),
			error_string(read), config.get_sections(), config.get_value("audio", "text_sounds", "?")])
	assert_int(read).is_equal(OK)
	from = _d.sfx.size()
	_ok(await _d.use("ContactPacket"))
	_ok(await _d.wait_until(_d.box().is_open, "the letter again", 2000))
	_ok(await _d.wait_until(_d.box().is_line_complete, "the line to type", 6000))
	print("QA_M14 text ticks with Text sounds off: %d" % _d.count(AudioIds.TEXT_TICK, from))
	assert_int(_d.count(AudioIds.TEXT_TICK, from)).is_equal(0)
	for i: int in 40:
		if not _d.box().is_open():
			break
		if _d.box().is_line_complete() and not _d.box().get_response_texts().is_empty():
			_ok(await _d.choose(0))
		else:
			await _d.press_and_settle(KEY_E)


func _unique(ids: Array[StringName]) -> Array[StringName]:
	var seen: Array[StringName] = []
	for id: StringName in ids:
		if not seen.has(id):
			seen.append(id)
	return seen


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
