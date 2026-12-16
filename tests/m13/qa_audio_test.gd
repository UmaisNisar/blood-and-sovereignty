extends GdUnitTestSuite
## QA M13, scenario 7 (audio and readability), in the real game from the title. Headless the dummy driver makes no
## sound: this checks what the game asked `Audio` to play and Audio's fade state (QA M12's sampler, from the title's
## first frame).
## - The tour title → HQ → quay → warehouse (the hatch) → quay → HQ: each place asks for its profile (the brief
##   and audio_content.tres: the quay `mus_town` with harbour, rain and gas lamps on stone; the warehouse
##   `mus_interior` with room and harbour on wood; the HQ `mus_hq`); its music settles at full; every sampled frame
##   keeps one track, changed only at silence, no cut, no ambience jump.
## - Footsteps: stone on the quay, wood in the warehouse, about one per stride, none of the other surface.
## - The hold fight: combat music in and back to the warehouse's, with no overlap or cut.
## Every cue's visual counterpart is checked where its scenario plays it: wind-up and telegraph, feed and embrace
## (qa_quay_test.gd), guard cues and "?"/"!" (qa_quay_test.gd), first light and the HUD notice, the forced
## retreat and the report's line (qa_night_test.gd).
## Saves: user://test_saves/m13_qa/audio; settings: user://test_settings/m13_qa/audio.cfg.

const Session := preload("res://tests/m13/qa_session_m13.gd")
const Driver := preload("res://tests/m13/qa_driver_m13.gd")
const SAVE_DIR := "user://test_saves/m13_qa/audio"
const SETTINGS := "user://test_settings/m13_qa/audio.cfg"
## [music, ambience, surface] per place.
const EXPECTED: Dictionary[StringName, Array] = {
	# M14 E9: amb_fire needs the HQ's visible fireplace (a node in AudioIds.FIRE_SOURCE_GROUP).
	&"loc_demo_hq": [&"mus_hq", [&"amb_fire", &"amb_room"], &"wood"],
	&"loc_slice_docks": [&"mus_town", [&"amb_harbour", &"amb_rain", &"amb_gaslamp"], &"stone"],
	&"loc_slice_warehouse": [&"mus_interior", [&"amb_room", &"amb_harbour"], &"wood"],
}
const STRIDE := 16.8

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = await _s.start_title(self, SAVE_DIR, SETTINGS)


func after_test() -> void:
	await _s.stop()


func test_the_slice_places_ask_for_their_profiles_and_music_never_overlaps() -> void:
	# The title's quiet music (a suite before may have left another track fading out: that fade is checked too).
	_ok(await _d.wait_music(AudioIds.MUS_HQ))
	var title_track: StringName = Audio.music_track_now()
	var mark: int = _d.samples.size() - 1
	_ok(await _d.new_game(_s.title))
	var visited: Array[String] = []
	_ok(await _arrive(visited))
	_ok(await _d.read_packet())
	_ok(await _d.plan_warehouse())
	_ok(await _d.hq_to_docks())
	_ok(await _arrive(visited))
	_ok(await _d.hanne_tip())
	_ok(await _d.docks_to_hatch())
	_ok(await _arrive(visited))
	_ok(await _d.warehouse_to_hatch())
	_ok(await _arrive(visited))
	_ok(await _d.docks_to_hq())
	_ok(await _arrive(visited))
	print("QA_M13 audio tour: title %s; %s" % [title_track, visited])
	print("QA_M13 audible tracks from the title on: %s over %d frames; music requests %s" % [_d.audible_tracks(mark),
			_d.samples.size() - mark, _d.music_requests.map(func(r: Array) -> String: return String(r[0]))])
	assert_array(_d.audible_tracks(mark)).is_equal([AudioIds.MUS_HQ, AudioIds.MUS_TOWN, AudioIds.MUS_INTERIOR,
			AudioIds.MUS_TOWN, AudioIds.MUS_HQ])
	assert_array(Array(_d.music_violations())).is_empty()
	assert_array(Array(_d.ambience_violations())).is_empty()
	assert_array(Array(Audio.problems())).is_empty()


func test_footsteps_are_stone_on_the_quay_and_wood_in_the_warehouse() -> void:
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet())
	_ok(await _d.plan_warehouse())
	_ok(await _d.hq_to_docks())
	await _walk(AudioIds.STEP_STONE, AudioIds.STEP_WOOD, Vector2(100, 184), KEY_D, "the quay")
	_ok(await _d.hanne_tip())
	_ok(await _d.docks_to_hatch())
	await _walk(AudioIds.STEP_WOOD, AudioIds.STEP_STONE, Driver.WAREHOUSE_HATCH, KEY_W, "the warehouse")


func test_the_hold_fight_brings_combat_music_and_calm_returns_without_overlap() -> void:
	_ok(await _d.new_game(_s.title))
	_ok(await _d.read_packet())
	_ok(await _d.plan_warehouse())
	_ok(await _d.hq_to_docks())
	_ok(await _d.hanne_tip())
	_ok(await _d.docks_to_hatch())
	_ok(await _d.wait_music(AudioIds.MUS_INTERIOR))
	var mark: int = _d.samples.size()
	_d.set_invulnerable(true)
	_ok(await _d.defeat_all())
	_ok(await _d.wait_until(func() -> bool: return _d.engaged().is_empty(), "nobody engaged", 2000))
	_ok(await _d.wait_until(func() -> bool: return Audio.current_music() == AudioIds.MUS_INTERIOR, "calm music", 8000))
	_ok(await _d.wait_music(AudioIds.MUS_INTERIOR, 6000))
	print("QA_M13 hold fight music: %s" % [_d.audible_tracks(mark)])
	assert_array(_d.audible_tracks(mark)).is_equal([AudioIds.MUS_INTERIOR, AudioIds.MUS_COMBAT, AudioIds.MUS_INTERIOR])
	assert_array(Array(_d.music_violations(mark))).is_empty()


func _arrive(visited: Array[String]) -> bool:
	var here: StringName = _d.here()
	var want: Array = EXPECTED.get(here, [])
	if want.is_empty():
		return _d.fail("unexpected place %s" % here)
	var ambience: Array[StringName] = []
	ambience.assign(want[1])
	var ok: bool = (Audio.current_music() == want[0]) or _d.fail("%s: music %s" % [here, Audio.current_music()])
	ok = ok and ((Audio.current_ambience() == ambience) or _d.fail("%s: ambience %s" % [here, Audio.current_ambience()]))
	ok = ok and ((_d.director().surface() == want[2]) or _d.fail("%s: surface %s" % [here, _d.director().surface()]))
	ok = ok and await _d.wait_music(want[0])
	visited.append("%s (%s, %s, %s)" % [here, Audio.current_music(), Audio.current_ambience(), _d.director().surface()])
	return ok


func _walk(step: StringName, other: StringName, feet: Vector2, code: Key, where: String) -> void:
	_d.player().place_at(feet, Vector2i.RIGHT)
	await _d.physics_frames(4)
	var mark: int = _d.sfx.size()
	var start: Vector2 = _d.player().global_position
	await _d.hold(code, 90)
	var walked: float = start.distance_to(_d.player().global_position)
	var steps: int = _d.count(step, mark)
	print("QA_M13 footsteps %s: walked %.1f px, %d x %s, %d of the other" % [where, walked, steps, step,
			_d.count(other, mark)])
	assert_float(walked).override_failure_message("%s: walked only %.1f px" % [where, walked]).is_greater(60.0)
	assert_int(_d.count(other, mark)).is_equal(0)
	var expected: int = floori((walked - STRIDE / 2.0) / STRIDE) + 1
	assert_int(steps).is_between(expected - 1, expected + 1)


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
