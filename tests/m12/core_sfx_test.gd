extends GdUnitTestSuite
## The Audio autoload's sound effects (M12 plan G1, G2): round robin over streams and pitch steps (no
## randomness), max_voices, min_interval_ms on the Audio node's own clock, unknown ids reported once and
## silent, positional players only for positional sounds given a position. `sfx_played` only for sounds that
## started. Time is stepped.

const Fx := preload("res://tests/m12/core_fixtures.gd")

var _audio: Fx.AudioManagerScript
var _content: AudioContent
var _buses: Array[Vector2] = []
var _played: Array[StringName] = []


func before_test() -> void:
	_buses = Fx.snapshot_buses()
	_content = Fx.content()
	_audio = Fx.manager(self, _content)
	_played.clear()
	_audio.sfx_played.connect(func(id: StringName) -> void: _played.append(id))


func after_test() -> void:
	get_tree().paused = false
	_audio.free()
	Fx.restore_buses(_buses)


func test_round_robin_over_streams_and_pitch_steps() -> void:
	var data := _content.find_sound(AudioIds.STEP_STONE)
	var streams: Array[AudioStream] = []
	var pitches: Array[float] = []
	for index: int in 6:
		_audio.play_sfx(AudioIds.STEP_STONE, Vector2(index, 0))
		var players := _audio.sfx_voice_players(AudioIds.STEP_STONE)
		var newest := players[players.size() - 1] as AudioStreamPlayer2D
		streams.append(newest.stream)
		pitches.append(newest.pitch_scale)
		Fx.run(_audio, Fx.LONG + 0.1)  # the voice ends: the limit never interferes
	assert_array(streams).contains_exactly([data.streams[0], data.streams[1], data.streams[2], data.streams[0],
			data.streams[1], data.streams[2]])
	for index: int in 6:
		assert_float(pitches[index]).is_equal_approx(1.0 if index % 2 == 0 else 0.9, 0.0001)
	assert_int(_played.size()).is_equal(6)


func test_max_voices_skips_past_the_limit_until_one_ends() -> void:
	for index: int in 4:
		_audio.play_sfx(AudioIds.HIT, Vector2.ZERO)
	assert_int(_audio.active_voices(AudioIds.HIT)).is_equal(2)
	assert_array(_played).contains_exactly([AudioIds.HIT, AudioIds.HIT])
	Fx.run(_audio, Fx.LONG + 0.1)
	assert_int(_audio.active_voices(AudioIds.HIT)).is_equal(0)
	_audio.play_sfx(AudioIds.HIT, Vector2.ZERO)
	assert_int(_audio.active_voices(AudioIds.HIT)).is_equal(1)
	assert_int(_played.size()).is_equal(3)


## A voice lasts its stream's length divided by its pitch.
func test_a_voice_ends_after_its_length() -> void:
	_audio.play_sfx(AudioIds.INSPECT)
	Fx.run(_audio, 0.9)
	assert_int(_audio.active_voices(AudioIds.INSPECT)).is_equal(1)
	Fx.run(_audio, 0.15)
	assert_int(_audio.active_voices(AudioIds.INSPECT)).is_equal(0)


func test_min_interval_skips_repeats_on_the_audio_clock() -> void:
	_audio.play_sfx(AudioIds.DOOR, Vector2.ZERO)
	_audio.play_sfx(AudioIds.DOOR, Vector2.ZERO)
	assert_int(_played.size()).is_equal(1)
	Fx.run(_audio, 0.2)
	_audio.play_sfx(AudioIds.DOOR, Vector2.ZERO)
	assert_int(_played.size()).is_equal(1)
	Fx.run(_audio, 0.05)
	_audio.play_sfx(AudioIds.DOOR, Vector2.ZERO)
	assert_int(_played.size()).is_equal(2)
	assert_int(_audio.active_voices(AudioIds.DOOR)).is_equal(2)


func test_an_unknown_id_plays_nothing_and_is_reported_once() -> void:
	_audio.play_sfx(AudioIds.FEED)
	_audio.play_sfx(AudioIds.FEED, Vector2.ZERO)
	_audio.play_sfx(&"sfx_not_an_id")
	assert_array(_played).is_empty()
	assert_int(_audio.active_voices(AudioIds.FEED)).is_equal(0)
	var naming_feed := 0
	for problem: String in _audio.problems():
		if problem.contains(String(AudioIds.FEED)):
			naming_feed += 1
	assert_int(naming_feed).is_equal(1)
	assert_int(_audio.problems().size()).is_equal(2)


## Without content (before content/audio exists) nothing plays and nothing is reported.
func test_no_content_is_quiet() -> void:
	_audio.content = null
	_audio.play_sfx(AudioIds.HIT, Vector2.ZERO)
	_audio.play_music(AudioIds.MUS_TOWN)
	_audio.set_ambience([AudioIds.AMB_RAIN])
	assert_array(_played).is_empty()
	assert_array(Array(_audio.problems())).is_empty()


func test_positional_only_with_a_position_and_a_positional_sound() -> void:
	_audio.play_sfx(AudioIds.HIT, Vector2(120, -40))
	_audio.play_sfx(AudioIds.STEP_STONE)  # positional sound, no position: plays flat
	_audio.play_sfx(AudioIds.UI_CONFIRM, Vector2(5, 5))  # never positional
	var hit := _audio.sfx_voice_players(AudioIds.HIT)[0]
	assert_object(hit).is_instanceof(AudioStreamPlayer2D)
	assert_vector((hit as AudioStreamPlayer2D).global_position).is_equal(Vector2(120, -40))
	assert_str(String((hit as AudioStreamPlayer2D).bus)).is_equal(String(AudioIds.SFX))
	assert_bool((hit as AudioStreamPlayer2D).playing).is_true()
	assert_object(_audio.sfx_voice_players(AudioIds.STEP_STONE)[0]).is_instanceof(AudioStreamPlayer)
	assert_object(_audio.sfx_voice_players(AudioIds.UI_CONFIRM)[0]).is_instanceof(AudioStreamPlayer)
	assert_str(String((_audio.sfx_voice_players(AudioIds.UI_CONFIRM)[0] as AudioStreamPlayer).bus)) \
			.is_equal(String(AudioIds.SFX))


## World sounds keep their time while the world is paused; UI sounds don't wait.
func test_positional_voices_hold_their_time_while_paused() -> void:
	_audio.play_sfx(AudioIds.HIT, Vector2.ZERO)
	_audio.play_sfx(AudioIds.UI_CONFIRM)
	get_tree().paused = true
	Fx.run(_audio, Fx.LONG + 0.1)
	assert_int(_audio.active_voices(AudioIds.HIT)).is_equal(1)
	assert_int(_audio.active_voices(AudioIds.UI_CONFIRM)).is_equal(0)
	get_tree().paused = false
	Fx.run(_audio, Fx.LONG + 0.1)
	assert_int(_audio.active_voices(AudioIds.HIT)).is_equal(0)


## Past the pool's size, a new sound takes over the oldest voice of its kind.
func test_a_full_pool_takes_over_the_oldest_voice() -> void:
	var many := Fx.sound(&"sfx_test_many", 1, [], false, 100, 0)
	_content.sounds.append(many)
	for index: int in SfxPool.NON_POSITIONAL_VOICES + 2:
		_audio.play_sfx(&"sfx_test_many")
		_audio.advance(0.01)
	assert_int(_audio.active_voices(&"sfx_test_many")).is_equal(SfxPool.NON_POSITIONAL_VOICES)
	assert_int(_played.size()).is_equal(SfxPool.NON_POSITIONAL_VOICES + 2)
