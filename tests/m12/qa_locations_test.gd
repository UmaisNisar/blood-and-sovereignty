extends GdUnitTestSuite
## QA M12: location audio in the real game (core/main/main.tscn with the real SceneRouter, player, AudioDirector
## and `Audio` autoload), played with injected keys (tests/m12/qa_driver_m12.gd). Headless the dummy audio driver
## makes no sound: these check what the game asked Audio to play and Audio's own fade state, never what was heard.
## - Scenario 1: each of the six demo locations, reached through real doors and edge exits, asks for its
##   profiled music and ambience, and its music settles at full gain.
## - Scenario 2 (location changes): every process frame of the tour keeps one track at a time, changed only at
##   silence, with no cut and no jump (QaDriverM12.music_violations), and no ambience layer cuts.
## - Scenario 3: walking on the street (stone), in the study and in the HQ (wood) makes footsteps of the surface at
##   the walk cadence; standing makes none.
## - Scenario 7: a conversation, the pause menu and the journal duck Music and Ambience; closing them restores.
##   With the audio settings open over the pause menu, closing the audio settings keeps the duck (nested menus).
## Saves: user://test_saves/qa_m12_locations; settings: user://test_settings/qa_m12_locations.cfg (never the
## player's own files).

const Session := preload("res://tests/m12/qa_session_m12.gd")
const Driver := preload("res://tests/m12/qa_driver_m12.gd")
const SAVE_DIR := "user://test_saves/qa_m12_locations"
const SETTINGS := "user://test_settings/qa_m12_locations.cfg"
## The profiles the brief and audio_content.tres name: [music, ambience, surface].
const EXPECTED: Dictionary[StringName, Array] = {
	&"loc_demo_street": [&"mus_town", [&"amb_rain", &"amb_gaslamp"], &"stone"],
	&"loc_demo_study": [&"mus_interior", [&"amb_room"], &"wood"],  # M14 E9: no fire where none is visible
	&"loc_demo_yard": [&"mus_town", [&"amb_harbour", &"amb_gaslamp"], &"stone"],
	# M14 E9: amb_fire needs the HQ's visible fireplace (a node in AudioIds.FIRE_SOURCE_GROUP).
	&"loc_demo_hq": [&"mus_hq", [&"amb_fire", &"amb_room"], &"wood"],
	&"loc_demo_arena": [&"mus_town", [&"amb_rain", &"amb_gaslamp"], &"stone"],
	&"loc_demo_corridor": [&"mus_town", [&"amb_harbour"], &"stone"],
}
## A walking footfall every 0.3 s = 18 physics frames at 60 Hz; allow a frame or so either way plus jitter.
const CADENCE_MIN := 15
const CADENCE_MAX := 22

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = (await _s.start_m12(self, SAVE_DIR, SETTINGS)) as Driver
	_ok(_d.error.is_empty())


func after_test() -> void:
	await _s.stop()


func test_each_location_asks_for_its_music_and_ambience_and_changes_never_overlap_or_cut() -> void:
	var visited: Array[StringName] = []
	_ok(await _arrive_and_check(visited))  # the street, at the start
	_ok(await _d.street_to_study())
	_ok(await _arrive_and_check(visited))
	_ok(await _d.study_to_street())
	_ok(await _arrive_and_check(visited))
	_ok(await _d.street_to_yard())
	_ok(await _arrive_and_check(visited))
	_ok(await _d.yard_to_hq())
	_ok(await _arrive_and_check(visited))
	_ok(await _d.hq_to_yard())
	_ok(await _arrive_and_check(visited))
	_ok(await _d.yard_to_arena())
	_ok(await _arrive_and_check(visited))
	_ok(await _d.arena_to_yard())
	_ok(await _d.yard_to_corridor())
	_ok(await _arrive_and_check(visited))
	var unique: Array[StringName] = []
	for id: StringName in visited:
		if not unique.has(id):
			unique.append(id)
	assert_int(unique.size()).override_failure_message("visited %s" % [unique]).is_equal(6)
	print("QA_M12 locations visited %s; music requests %s" % [visited, _d.music_requests.map(
			func(r: Array) -> String: return String(r[0]))])
	print("QA_M12 audible tracks in order: %s over %d sampled frames" % [_d.audible_tracks(), _d.samples.size()])
	assert_array(Array(_d.music_violations())).is_empty()
	assert_array(Array(_d.ambience_violations())).is_empty()
	assert_array(Array(Audio.problems())).is_empty()


func test_footsteps_follow_the_surface_at_a_walking_cadence_and_never_while_standing() -> void:
	# The street: stone. Standing first: nothing.
	var mark: int = _d.sfx.size()
	await _d.physics_frames(60)
	assert_int(_d.count(AudioIds.STEP_STONE, mark) + _d.count(AudioIds.STEP_WOOD, mark)).is_equal(0)
	await _walk_and_check(AudioIds.STEP_STONE, KEY_D, Vector2(360, 156), "street")
	# The study: wood.
	_ok(await _d.street_to_study())
	await _walk_and_check(AudioIds.STEP_WOOD, KEY_D, Vector2(200, 120), "study")
	# The HQ: wood.
	_ok(await _d.study_to_street())
	_ok(await _d.street_to_hq())
	await _walk_and_check(AudioIds.STEP_WOOD, KEY_D, Vector2(200, 116), "hq")
	# Standing in the HQ again: nothing.
	mark = _d.sfx.size()
	await _d.physics_frames(60)
	assert_int(_d.count(AudioIds.STEP_STONE, mark) + _d.count(AudioIds.STEP_WOOD, mark)).is_equal(0)


func test_a_conversation_the_pause_menu_and_the_journal_duck_music_and_ambience_and_restore() -> void:
	_ok(await _d.street_to_yard())
	_ok(await _d.wait_music(&"mus_town"))
	assert_bool(Audio.is_ducked()).is_false()
	assert_float(Audio.duck_db_now()).is_equal(0.0)
	# A conversation.
	_ok(await _d.talk_to(&"Lamplighter"))
	_ok(await _d.wait_until(func() -> bool: return Audio.duck_db_now() <= Audio.DUCK_DB + 0.001,
			"the duck to reach %.1f dB" % Audio.DUCK_DB, 2000))
	assert_bool(Audio.is_ducked()).is_true()
	_assert_players_ducked()
	_ok(await _d.choose_text(Driver.EMPATHETIC) and await _d.finish_conversation())
	_ok(await _d.wait_until(func() -> bool: return Audio.duck_db_now() >= -0.001, "the duck to lift", 2000))
	assert_bool(Audio.is_ducked()).is_false()
	# The pause menu (the tree is paused, the duck still slides: Audio runs while paused).
	_ok(await _d.open_pause())
	_ok(await _d.wait_until(func() -> bool: return Audio.duck_db_now() <= Audio.DUCK_DB + 0.001, "the pause duck", 2000))
	_assert_players_ducked()
	# Nested menus: the audio settings over the pause menu, then Back to the pause menu: still ducked, since the
	# pause menu is still open (mutation D1: closing one menu must not lift the duck for the others).
	_ok(await _d.open_audio_from_pause())
	await _d.menu_back()
	assert_bool(_d.audio_screen().is_open()).is_false()
	assert_bool(_d.pause_menu().is_open()).is_true()
	await _d.physics_frames(30)  # longer than DUCK_FADE: a lifted duck would have slid back up by now
	assert_bool(Audio.is_ducked()).override_failure_message("closing the audio screen lifted the duck over the open pause menu") 			.is_true()
	assert_float(Audio.duck_db_now()).is_less_equal(Audio.DUCK_DB + 0.001)
	await _d.menu_back()
	assert_bool(_d.pause_menu().is_open()).is_false()
	_ok(await _d.wait_until(func() -> bool: return Audio.duck_db_now() >= -0.001, "the pause duck to lift", 2000))
	# The journal.
	_ok(await _d.open_journal())
	_ok(await _d.wait_until(func() -> bool: return Audio.duck_db_now() <= Audio.DUCK_DB + 0.001, "the journal duck", 2000))
	_ok(await _d.close_journal())
	_ok(await _d.wait_until(func() -> bool: return Audio.duck_db_now() >= -0.001, "the journal duck to lift", 2000))
	assert_bool(Audio.is_ducked()).is_false()
	assert_array(Array(_d.music_violations())).is_empty()


# --- Helpers --------------------------------------------------------------------------------------------

func _arrive_and_check(visited: Array[StringName]) -> bool:
	var here: StringName = _d.here()
	visited.append(here)
	if not EXPECTED.has(here):
		return _d.fail("unexpected location %s" % here)
	var want: Array = EXPECTED[here]
	var ambience: Array[StringName] = []
	ambience.assign(want[1])
	var ok: bool = (Audio.current_music() == want[0]) \
			or _d.fail("%s: music %s, not %s" % [here, Audio.current_music(), want[0]])
	ok = ok and (Audio.current_ambience() == ambience) \
			or _d.fail("%s: ambience %s, not %s" % [here, Audio.current_ambience(), ambience])
	ok = ok and (_d.director().surface() == want[2]) \
			or _d.fail("%s: surface %s, not %s" % [here, _d.director().surface(), want[2]])
	ok = ok and await _d.wait_music(want[0])
	ok = ok and await _d.wait_until(func() -> bool:
		for id: StringName in ambience:
			if Audio.ambience_level(id) < 1.0:
				return false
		for id: StringName in AudioIds.AMBIENCE_IDS:
			if not ambience.has(id) and Audio.ambience_level(id) > 0.0:
				return false
		return true, "%s's ambience layers at full and the others silent" % here, 6000)
	print("QA_M12 arrived %s: music %s at %.2f, ambience %s, surface %s" % [here, Audio.music_track_now(),
			Audio.music_volume_now(), Audio.current_ambience(), _d.director().surface()])
	return ok


## Places Adrian at `feet`, holds `code` for 90 physics frames, and checks the steps: only `step`, about one
## per stride walked, at the walk cadence.
func _walk_and_check(step: StringName, code: Key, feet: Vector2, where: String) -> void:
	_d.player().place_at(feet, Vector2i.RIGHT)
	await _d.physics_frames(4)
	var mark: int = _d.sfx.size()
	var start: Vector2 = _d.player().global_position
	await _d.hold(code, 90)
	var walked: float = start.distance_to(_d.player().global_position)
	var steps: Array[Array] = _d.entries(step, mark)
	var other: StringName = AudioIds.STEP_WOOD if step == AudioIds.STEP_STONE else AudioIds.STEP_STONE
	var gaps: Array[int] = []
	for i: int in range(1, steps.size()):
		gaps.append(int(steps[i][2]) - int(steps[i - 1][2]))
	print("QA_M12 footsteps %s: walked %.1f px, %d x %s, gaps (physics frames) %s" % [where, walked, steps.size(),
			step, gaps])
	assert_float(walked).override_failure_message("%s: walked only %.1f px" % [where, walked]).is_greater(60.0)
	assert_int(_d.count(other, mark)).override_failure_message("%s: steps of the wrong surface" % where).is_equal(0)
	# First footfall after half a stride, then one each stride (FootstepCadence, stride 16.8 px).
	var expected: int = floori((walked - 8.4) / 16.8) + 1
	assert_int(steps.size()).override_failure_message("%s: %d steps for %.1f px (expected about %d)"
			% [where, steps.size(), walked, expected]).is_between(expected - 1, expected + 1)
	for gap: int in gaps:
		assert_int(gap).override_failure_message("%s: step gaps %s" % [where, gaps]).is_between(CADENCE_MIN, CADENCE_MAX)


func _assert_players_ducked() -> void:
	var music: AudioStreamPlayer = Audio.get_node(^"Music") as AudioStreamPlayer
	var at_full: float = AmbienceMixer.player_db(Audio.content.find_music(Audio.music_track_now()).volume_db,
			Audio.music_volume_now(), 0.0)
	assert_float(music.volume_db).override_failure_message("the music player is not ducked: %.2f vs %.2f"
			% [music.volume_db, at_full]).is_less_equal(at_full + Audio.DUCK_DB + 0.01)


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()
