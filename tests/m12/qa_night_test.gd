extends GdUnitTestSuite
## QA M12: night and dawn audio in the real game (core/main/main.tscn, the real NightCycle, HUD, dawn report and
## debug menu), played with injected keys (tests/m12/qa_driver_m12.gd). What is checked is what the game asked the
## `Audio` autoload to play and Audio's fade state (headless: no sound).
## - Scenario 8: the dawn report → `mus_dawn` (not ducked: the music is its point); the sting doesn't loop and
##   fades out to its end (no drop from audible to silent), and when it ends with the report still open the HQ's
##   music comes back (lead, M12); after closing it the
##   HQ's music plays. Leaving the HQ at dusk → `sfx_night_begin`; first light → `sfx_first_light`; the forced
##   retreat → `sfx_forced_retreat`, once.
## - Scenario 11: each of those cues has its visual counterpart in the real game at that moment: the HUD's
##   "Night" word and night bar; the "First light" word and the first-light notice; the dawn report's line "The sun
##   forced you back to the HQ.".
## - Scenario 2 (the dawn report): every frame keeps one track, changed only at silence, no cut.
## The clock is set low on the debug menu's Night page (as QA M9 did). Saves: user://test_saves/qa_m12_night;
## settings: user://test_settings/qa_m12_night.cfg.

const Session := preload("res://tests/m12/qa_session_m12.gd")
const Driver := preload("res://tests/m12/qa_driver_m12.gd")
const SAVE_DIR := "user://test_saves/qa_m12_night"
const SETTINGS := "user://test_settings/qa_m12_night.cfg"
const FORCED_LINE := "The sun forced you back to the HQ."
const NOTICE: Array = [GuidanceDirector.FIRST_LIGHT_TITLE, GuidanceDirector.FIRST_LIGHT_TEXT]

var _s: Session = null
var _d: Driver = null
## [id, HUD night word, HUD notice shown, dawn report open, process frame] at the moment each night cue played.
var _seen: Array[Array] = []
## The same, read at the end of that same process frame (call_deferred): what the player saw with the cue.
var _seen_in_frame: Array[Array] = []


func before_test() -> void:
	_s = Session.new()
	_d = (await _s.start_m12(self, SAVE_DIR, SETTINGS)) as Driver
	_ok(_d.error.is_empty())
	_seen.clear()
	_seen_in_frame.clear()
	Audio.sfx_played.connect(_on_sfx_played)


func after_test() -> void:
	if Audio.sfx_played.is_connected(_on_sfx_played):
		Audio.sfx_played.disconnect(_on_sfx_played)
	await _s.stop()


func test_the_dawn_report_plays_the_dawn_sting_then_the_hq_music_and_never_overlaps() -> void:
	_ok(await _d.street_to_hq())
	_ok(await _d.wait_music(AudioIds.MUS_HQ))
	var mark: int = _d.samples.size()
	_ok(await _d.sleep())
	assert_str(String(Audio.current_music())).is_equal(String(AudioIds.MUS_DAWN))
	assert_bool(Audio.is_ducked()).override_failure_message("the dawn report ducked its own music").is_false()
	var audible := func() -> bool: return Audio.music_track_now() == AudioIds.MUS_DAWN and Audio.music_volume_now() > 0.5
	_ok(await _d.wait_until(audible, "the dawn sting audible", 4000))
	var sting: float = Audio.content.find_music(AudioIds.MUS_DAWN).stream.get_length()
	print("QA_M12 dawn sting: %.1f s long, loop %s" % [sting, Audio.content.find_music(AudioIds.MUS_DAWN).loop])
	# The sting ends with the report open: the HQ's music comes back (the report stays open).
	var back := func() -> bool: return Audio.music_track_now() == AudioIds.MUS_HQ
	_ok(await _d.wait_until(back, "the HQ music after the sting", int((sting + 6.0) * 1000.0)))
	assert_bool(_d.dawn_screen().is_open()).is_true()
	_ok(await _d.close_dawn())
	_ok(await _d.wait_music(AudioIds.MUS_HQ))
	print("QA_M12 audible tracks over the dawn report: %s; requests %s" % [_d.audible_tracks(mark),
			_d.music_requests.map(func(r: Array) -> String: return String(r[0]))])
	assert_array(_d.audible_tracks(mark)).is_equal([AudioIds.MUS_HQ, AudioIds.MUS_DAWN, AudioIds.MUS_HQ])
	assert_array(Array(_d.music_violations())).is_empty()
	print("QA_M12 natural ends at gain above silence (should be none: the sting fades out to its end): %s"
			% [_d.natural_ends])
	assert_array(_d.natural_ends).override_failure_message("the dawn sting ended at gain above silence: %s"
			% [_d.natural_ends]).is_empty()
	assert_int(_d.music_finished.filter(func(e: Array) -> bool: return e[0] == AudioIds.MUS_DAWN).size()).is_equal(1)


func test_closing_the_report_before_the_sting_ends_brings_the_hq_music_back_gently() -> void:
	_ok(await _d.street_to_hq())
	_ok(await _d.wait_music(AudioIds.MUS_HQ))
	var mark: int = _d.samples.size()
	_ok(await _d.sleep())
	var full := func() -> bool: return Audio.music_track_now() == AudioIds.MUS_DAWN and Audio.music_volume_now() >= 1.0
	_ok(await _d.wait_until(full, "the dawn sting at full", 5000))
	_ok(await _d.close_dawn())
	assert_str(String(Audio.current_music())).is_equal(String(AudioIds.MUS_HQ))
	_ok(await _d.wait_music(AudioIds.MUS_HQ))
	assert_array(_d.audible_tracks(mark)).is_equal([AudioIds.MUS_HQ, AudioIds.MUS_DAWN, AudioIds.MUS_HQ])
	assert_array(Array(_d.music_violations())).is_empty()


func test_night_begins_first_light_and_the_forced_retreat_each_cue_with_its_visual_counterpart() -> void:
	_ok(await _d.opening_night_to_dusk())
	_seen.clear()
	_seen_in_frame.clear()
	var mark: int = _d.sfx.size()
	# Leaving the HQ at dusk.
	_ok(await _d.hq_to_yard())
	_ok(await _d.wait_sfx(AudioIds.NIGHT_BEGIN, mark, "the night-begin cue", 1000))
	assert_int(_d.count(AudioIds.NIGHT_BEGIN, mark)).is_equal(1)
	assert_str(_d.hud().get_night_word()).is_equal("Night")
	assert_bool(_d.hud().is_night_bar_shown()).is_true()
	# First light, in the street.
	_ok(await _d.yard_to_street())
	_ok(await _d.debug_night(&"seconds_before_first_light"))
	_ok(await _d.wait_sfx(AudioIds.FIRST_LIGHT, mark, "the first-light cue", 8000))
	await _d.frames(1)
	assert_int(_d.count(AudioIds.FIRST_LIGHT, mark)).is_equal(1)
	assert_str(_d.hud().get_night_word()).is_equal("First light")
	# M14 G10: the first-light notice is a critical entry on the notice card (shown on the card's next frame).
	assert_array(Array(await _d.first_light_notice())).is_equal(NOTICE)
	# The forced retreat.
	_ok(await _d.debug_night(&"seconds_nearly_dawn"))
	_ok(await _d.await_dawn(0, 10000))
	assert_int(_d.count(AudioIds.FORCED_RETREAT, mark)).is_equal(1)
	assert_bool(Array(_d.dawn_screen().get_lines()).has(FORCED_LINE)).override_failure_message(
			"the report: %s" % [_d.dawn_screen().get_lines()]).is_true()
	assert_str(String(Audio.current_music())).is_equal(String(AudioIds.MUS_DAWN))
	print("QA_M12 night cues with [word, notice, report open, frame] at the call: %s" % [_seen])
	print("QA_M12 the same at the end of that frame: %s" % [_seen_in_frame])
	# Scenario 11: by the end of the frame each cue played in, the HUD showed its counterpart (the night word, and
	# for first light the word and the notice). The retreat's counterpart is the report line (checked above).
	assert_int(_seen_in_frame.size()).is_equal(3)
	for i: int in _seen_in_frame.size():
		var entry: Array = _seen_in_frame[i]
		assert_int(int(entry[4])).override_failure_message("%s read in another frame" % entry[0]).is_equal(int(_seen[i][4]))
		match entry[0]:
			AudioIds.NIGHT_BEGIN:
				assert_str(String(entry[1])).is_equal("Night")
			AudioIds.FIRST_LIGHT:
				assert_str(String(entry[1])).is_equal("First light")
				assert_bool(bool(entry[2])).override_failure_message("no first-light notice in the cue's frame").is_true()
			AudioIds.FORCED_RETREAT:
				assert_str(String(entry[1])).is_equal("First light")
	_ok(await _d.close_dawn())
	_ok(await _d.wait_music(AudioIds.MUS_HQ, 8000))
	assert_int(_d.count(AudioIds.NIGHT_BEGIN, mark)).is_equal(1)
	assert_int(_d.count(AudioIds.FORCED_RETREAT, mark)).is_equal(1)
	assert_array(Array(_d.music_violations())).is_empty()


func _on_sfx_played(id: StringName) -> void:
	if id in [AudioIds.NIGHT_BEGIN, AudioIds.FIRST_LIGHT, AudioIds.FORCED_RETREAT]:
		_seen.append([id, _d.hud().get_night_word(), _d.hud().is_notice_shown(), _d.dawn_screen().is_open(),
				Engine.get_process_frames()])
		_read_at_frame_end.call_deferred(id)


func _read_at_frame_end(id: StringName) -> void:
	_seen_in_frame.append([id, _d.hud().get_night_word(), _d.hud().is_notice_shown(), _d.dawn_screen().is_open(),
			Engine.get_process_frames()])


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()
