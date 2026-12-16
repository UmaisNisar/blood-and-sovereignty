extends GdUnitTestSuite
## The Audio autoload's music (M12 plan G1; owner: no abrupt changes, never two tracks audible): a change
## fades the playing track fully out, then the new one in; asking again for the playing or waiting track does
## nothing; fast fades for combat; stop; a track that does not loop ends in silence. Time is stepped, never
## waited for (the dummy driver makes no sound, so the Audio node's own state is what is checked).

const Fx := preload("res://tests/m12/core_fixtures.gd")

var _audio: Fx.AudioManagerScript
var _buses: Array[Vector2] = []
var _changes: Array[StringName] = []


func before_test() -> void:
	_buses = Fx.snapshot_buses()
	_audio = Fx.manager(self, Fx.content())
	_changes.clear()
	_audio.music_changed.connect(func(id: StringName) -> void: _changes.append(id))


func after_test() -> void:
	_audio.free()
	Fx.restore_buses(_buses)


func test_first_track_fades_in_from_silence() -> void:
	_audio.play_music(AudioIds.MUS_TOWN)
	assert_str(String(_audio.current_music())).is_equal(String(AudioIds.MUS_TOWN))
	assert_str(String(_audio.music_track_now())).is_equal(String(AudioIds.MUS_TOWN))
	assert_float(_audio.music_volume_now()).is_equal(0.0)
	assert_bool(_audio.is_music_fading()).is_true()
	Fx.run(_audio, _audio.MUSIC_FADE_IN / 2.0)
	assert_float(_audio.music_volume_now()).is_between(0.4, 0.6)
	Fx.run(_audio, _audio.MUSIC_FADE_IN / 2.0 + Fx.STEP)
	assert_float(_audio.music_volume_now()).is_equal(1.0)
	assert_bool(_audio.is_music_fading()).is_false()
	var player := _music_player()
	assert_bool(player.playing).is_true()
	assert_str(String(player.bus)).is_equal(String(AudioIds.MUSIC))
	# The track's own volume_db (-3) is the player's volume at full gain, before any ducking.
	assert_float(player.volume_db).is_equal_approx(-3.0, 0.01)
	assert_array(_changes).contains_exactly([AudioIds.MUS_TOWN])


func test_a_change_fades_out_completely_then_in() -> void:
	_play_settled(AudioIds.MUS_TOWN)
	_audio.play_music(AudioIds.MUS_COMBAT)
	assert_str(String(_audio.current_music())).is_equal(String(AudioIds.MUS_COMBAT))
	# The old track is still on the player, fading out.
	assert_str(String(_audio.music_track_now())).is_equal(String(AudioIds.MUS_TOWN))
	var switched_at := _switch_time(AudioIds.MUS_COMBAT, _audio.MUSIC_FADE_OUT)
	assert_float(switched_at).is_equal_approx(_audio.MUSIC_FADE_OUT, Fx.STEP + 0.001)
	Fx.run(_audio, _audio.MUSIC_FADE_IN + Fx.STEP)
	assert_float(_audio.music_volume_now()).is_equal(1.0)
	assert_array(_changes).contains_exactly([AudioIds.MUS_TOWN, AudioIds.MUS_COMBAT])


func test_fast_change_uses_the_fast_fades() -> void:
	_play_settled(AudioIds.MUS_TOWN)
	_audio.play_music(AudioIds.MUS_COMBAT, true)
	var switched_at := _switch_time(AudioIds.MUS_COMBAT, _audio.MUSIC_FADE_OUT_FAST)
	assert_float(switched_at).is_equal_approx(_audio.MUSIC_FADE_OUT_FAST, Fx.STEP + 0.001)
	Fx.run(_audio, _audio.MUSIC_FADE_IN_FAST + Fx.STEP)
	assert_float(_audio.music_volume_now()).is_equal(1.0)
	assert_bool(_audio.is_music_fading()).is_false()


## At every step of a change (and of a change of mind halfway), at most one music player is audible, and the
## player only takes a new track once the old one has faded all the way: it is never cut.
func test_two_tracks_are_never_audible_together() -> void:
	_play_settled(AudioIds.MUS_TOWN)
	_audio.play_music(AudioIds.MUS_COMBAT)
	var steps := 0
	var previous_level := _audio.music_volume_now()
	var previous_stream := _music_player().stream
	var largest_step := Fx.STEP / _audio.MUSIC_FADE_OUT + 0.0001
	var switches := 0
	while steps < 100:  # 5 s: the change completes, and the sting (5 s from the switch) has not ended
		if steps == 10:
			_audio.play_music(AudioIds.MUS_DAWN)  # A change of mind mid-fade: still one track at a time.
		_audio.advance(Fx.STEP)
		steps += 1
		assert_int(_audible_music_players()).is_less_equal(1)
		var stream := _music_player().stream
		if stream != previous_stream:
			switches += 1
			assert_float(previous_level).override_failure_message("cut at %.2f" % previous_level) \
					.is_less_equal(largest_step)
			assert_float(_audio.music_volume_now()).is_equal(0.0)
		previous_level = _audio.music_volume_now()
		previous_stream = stream
	assert_int(switches).is_equal(1)
	assert_str(String(_audio.music_track_now())).is_equal(String(AudioIds.MUS_DAWN))


func test_asking_for_the_playing_or_waiting_track_does_nothing() -> void:
	_play_settled(AudioIds.MUS_TOWN)
	var player := _music_player()
	var stream := player.stream
	_audio.play_music(AudioIds.MUS_TOWN)
	_audio.play_music(AudioIds.MUS_TOWN, true)
	assert_bool(_audio.is_music_fading()).is_false()
	assert_float(_audio.music_volume_now()).is_equal(1.0)
	assert_object(player.stream).is_same(stream)
	_audio.play_music(AudioIds.MUS_COMBAT)
	Fx.run(_audio, 0.5)
	var level := _audio.music_volume_now()
	_audio.play_music(AudioIds.MUS_COMBAT)
	_audio.advance(Fx.STEP)
	assert_float(_audio.music_volume_now()).is_less(level)  # still fading out, undisturbed
	assert_array(_changes).contains_exactly([AudioIds.MUS_TOWN, AudioIds.MUS_COMBAT])


## Changing back to the track that is fading out turns it up again from where it is (it never went silent).
func test_asking_back_for_the_fading_track_turns_it_up() -> void:
	_play_settled(AudioIds.MUS_TOWN)
	_audio.play_music(AudioIds.MUS_COMBAT)
	Fx.run(_audio, 0.6)
	var level := _audio.music_volume_now()
	_audio.play_music(AudioIds.MUS_TOWN)
	_audio.advance(Fx.STEP)
	assert_float(_audio.music_volume_now()).is_greater(level)
	assert_str(String(_audio.music_track_now())).is_equal(String(AudioIds.MUS_TOWN))
	assert_str(String(_audio.current_music())).is_equal(String(AudioIds.MUS_TOWN))


func test_stop_fades_out_to_silence() -> void:
	_play_settled(AudioIds.MUS_TOWN)
	_audio.stop_music()
	assert_str(String(_audio.current_music())).is_equal("")
	Fx.run(_audio, _audio.MUSIC_FADE_OUT / 2.0)
	assert_float(_audio.music_volume_now()).is_between(0.4, 0.6)
	Fx.run(_audio, _audio.MUSIC_FADE_OUT / 2.0 + Fx.STEP)
	assert_str(String(_audio.music_track_now())).is_equal("")
	assert_bool(_music_player().playing).is_false()
	assert_array(_changes).contains_exactly([AudioIds.MUS_TOWN, &""])
	_audio.stop_music()
	assert_array(_changes).has_size(2)


func test_a_track_that_does_not_loop_ends_in_silence() -> void:
	var finished: Array[StringName] = []
	_audio.music_finished.connect(func(id: StringName) -> void: finished.append(id))
	_audio.play_music(AudioIds.MUS_DAWN)
	Fx.run(_audio, Fx.STING - 0.5)
	assert_str(String(_audio.music_track_now())).is_equal(String(AudioIds.MUS_DAWN))
	assert_array(finished).is_empty()
	Fx.run(_audio, 0.6)
	assert_str(String(_audio.music_track_now())).is_equal("")
	assert_str(String(_audio.current_music())).is_equal("")
	assert_bool(_music_player().playing).is_false()
	assert_array(finished).contains_exactly([AudioIds.MUS_DAWN])
	# Silence stays until something asks; asking again for the sting plays it again.
	Fx.run(_audio, 1.0)
	assert_str(String(_audio.music_track_now())).is_equal("")
	_audio.play_music(AudioIds.MUS_DAWN)
	assert_str(String(_audio.music_track_now())).is_equal(String(AudioIds.MUS_DAWN))


## QA found the sting dropping from full to silence in one frame at its end: a track that does not loop
## fades out over its last MUSIC_FADE_OUT seconds, so no frame drops more than one fade step, and it is
## silent before it ends.
func test_a_track_that_does_not_loop_fades_out_before_its_end() -> void:
	var samples := _sample_until_finished(AudioIds.MUS_DAWN, Fx.STING + 1.0)
	assert_float(_largest_drop(samples)).is_less_equal(Fx.STEP / _audio.MUSIC_FADE_OUT + 0.0001)
	assert_float(samples.max()).is_equal(1.0)  # the sting reaches full gain between its fades
	assert_float(samples[samples.size() - 1]).is_equal(0.0)
	# Halfway through the end fade, half the gain.
	_audio.play_music(AudioIds.MUS_DAWN)
	Fx.run(_audio, Fx.STING - _audio.MUSIC_FADE_OUT / 2.0)
	assert_float(_audio.music_volume_now()).is_equal_approx(0.5, 0.05)
	assert_bool(_audio.is_music_fading()).is_true()


## A track shorter than the end fade starts its fade at once (below full) and still never drops a step.
func test_a_track_shorter_than_the_fade_ends_gently() -> void:
	_audio.content.music.append(Fx.track(AudioIds.MUS_UNCANNY, 0.8, false))
	var samples := _sample_until_finished(AudioIds.MUS_UNCANNY, 2.0)
	assert_float(_largest_drop(samples)).is_less_equal(Fx.STEP / _audio.MUSIC_FADE_OUT + 0.0001)
	assert_float(samples.max()).is_less(0.8 / _audio.MUSIC_FADE_OUT)
	assert_float(samples[samples.size() - 1]).is_equal(0.0)


func test_a_looping_track_keeps_playing_past_its_length() -> void:
	_play_settled(AudioIds.MUS_TOWN)
	Fx.run(_audio, Fx.LONG + 1.0)
	assert_str(String(_audio.music_track_now())).is_equal(String(AudioIds.MUS_TOWN))
	assert_float(_audio.music_volume_now()).is_equal(1.0)


func test_an_unknown_track_is_requested_silence_reported_once() -> void:
	_play_settled(AudioIds.MUS_TOWN)
	_audio.play_music(AudioIds.MUS_UNCANNY)
	_audio.stop_music()
	_audio.play_music(AudioIds.MUS_UNCANNY)
	assert_str(String(_audio.current_music())).is_equal(String(AudioIds.MUS_UNCANNY))
	Fx.run(_audio, _audio.MUSIC_FADE_OUT + Fx.STEP)
	assert_object(_music_player().stream).is_null()
	assert_int(_problems_naming(AudioIds.MUS_UNCANNY)).is_equal(1)


func _play_settled(id: StringName) -> void:
	_audio.play_music(id)
	Fx.run(_audio, _audio.MUSIC_FADE_IN + Fx.STEP)


## Plays `id` from silence and records the gain after every step, up to and including the step that ends it
## (`music_finished`); fails if it has not ended within `limit` seconds.
func _sample_until_finished(id: StringName, limit: float) -> Array[float]:
	var finished: Array[StringName] = []
	_audio.music_finished.connect(func(ended: StringName) -> void: finished.append(ended))
	_audio.play_music(id)
	var samples: Array[float] = [_audio.music_volume_now()]
	var elapsed := 0.0
	while finished.is_empty() and elapsed < limit:
		_audio.advance(Fx.STEP)
		elapsed += Fx.STEP
		samples.append(_audio.music_volume_now())
		# What the player is really set to follows the gain: silent at gain 0.
		if samples[samples.size() - 1] <= 0.0:
			assert_float(_music_player().volume_db).is_less_equal(_audio.SILENT_DB)
	assert_array(finished).contains_exactly([id])
	return samples


func _largest_drop(samples: Array[float]) -> float:
	var largest := 0.0
	for index: int in range(1, samples.size()):
		largest = maxf(largest, samples[index - 1] - samples[index])
	return largest


## Steps until `id` is on the player; returns the seconds it took.
func _switch_time(id: StringName, limit: float) -> float:
	var elapsed := 0.0
	while _audio.music_track_now() != id and elapsed < limit * 3.0:
		_audio.advance(Fx.STEP)
		elapsed += Fx.STEP
	return elapsed


func _music_player() -> AudioStreamPlayer:
	return _audio.get_node("Music") as AudioStreamPlayer


## Players on the Music bus that are playing a stream above silence.
func _audible_music_players() -> int:
	var count := 0
	for child: Node in _audio.find_children("*", "AudioStreamPlayer", true, false):
		var player := child as AudioStreamPlayer
		if player.bus == AudioIds.MUSIC and player.playing and player.stream != null \
				and player.volume_db > _audio.SILENT_DB:
			count += 1
	return count


func _problems_naming(id: StringName) -> int:
	var count := 0
	for problem: String in _audio.problems():
		if problem.contains(String(id)):
			count += 1
	return count
