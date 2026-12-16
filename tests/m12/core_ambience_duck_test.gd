extends GdUnitTestSuite
## The Audio autoload's ambience layers and ducking (M12 plan G1, G4): set_ambience fades unwanted layers out
## and new ones in, leaving unchanged layers untouched; set_ducked lowers Music and Ambience by DUCK_DB,
## smoothly, and never effects; the Audio node runs while the tree is paused. Time is stepped.

const Fx := preload("res://tests/m12/core_fixtures.gd")

var _audio: Fx.AudioManagerScript
var _buses: Array[Vector2] = []


func before_test() -> void:
	_buses = Fx.snapshot_buses()
	_audio = Fx.manager(self, Fx.content())


func after_test() -> void:
	_audio.free()
	Fx.restore_buses(_buses)


func test_layers_fade_in_and_out_and_unchanged_ones_continue() -> void:
	var sent: Array = []
	_audio.ambience_changed.connect(func(ids: Array[StringName]) -> void: sent.append(ids))
	_audio.set_ambience([AudioIds.AMB_RAIN, AudioIds.AMB_HARBOUR])
	assert_float(_audio.ambience_level(AudioIds.AMB_RAIN)).is_equal(0.0)
	Fx.run(_audio, _audio.AMBIENCE_FADE / 2.0)
	assert_float(_audio.ambience_level(AudioIds.AMB_RAIN)).is_between(0.4, 0.6)
	Fx.run(_audio, _audio.AMBIENCE_FADE / 2.0 + Fx.STEP)
	assert_float(_audio.ambience_level(AudioIds.AMB_RAIN)).is_equal(1.0)
	assert_float(_audio.ambience_level(AudioIds.AMB_HARBOUR)).is_equal(1.0)
	var rain := _audio.ambience_player(AudioIds.AMB_RAIN)
	assert_bool(rain.playing).is_true()
	assert_str(String(rain.bus)).is_equal(String(AudioIds.AMBIENCE))
	assert_float(rain.volume_db).is_equal_approx(-6.0, 0.01)

	_audio.set_ambience([AudioIds.AMB_RAIN, AudioIds.AMB_FIRE])
	assert_array(_audio.current_ambience()).contains_exactly([AudioIds.AMB_RAIN, AudioIds.AMB_FIRE])
	Fx.run(_audio, _audio.AMBIENCE_FADE / 2.0)
	assert_float(_audio.ambience_level(AudioIds.AMB_HARBOUR)).is_between(0.4, 0.6)
	assert_float(_audio.ambience_level(AudioIds.AMB_FIRE)).is_between(0.4, 0.6)
	# Rain is wanted both times: the same player, never faded.
	assert_object(_audio.ambience_player(AudioIds.AMB_RAIN)).is_same(rain)
	assert_float(_audio.ambience_level(AudioIds.AMB_RAIN)).is_equal(1.0)
	Fx.run(_audio, _audio.AMBIENCE_FADE / 2.0 + Fx.STEP)
	assert_object(_audio.ambience_player(AudioIds.AMB_HARBOUR)).is_null()
	assert_float(_audio.ambience_level(AudioIds.AMB_FIRE)).is_equal(1.0)
	assert_object(_audio.ambience_player(AudioIds.AMB_RAIN)).is_same(rain)
	assert_int(sent.size()).is_equal(2)

	# The same set again (duplicates ignored) is not a change.
	_audio.set_ambience([AudioIds.AMB_RAIN, AudioIds.AMB_FIRE, AudioIds.AMB_RAIN])
	assert_int(sent.size()).is_equal(2)
	_audio.set_ambience([] as Array[StringName])
	Fx.run(_audio, _audio.AMBIENCE_FADE + Fx.STEP)
	assert_object(_audio.ambience_player(AudioIds.AMB_RAIN)).is_null()
	assert_array(_audio.current_ambience()).is_empty()


func test_a_leaving_layer_asked_back_turns_up_again() -> void:
	_audio.set_ambience([AudioIds.AMB_RAIN])
	Fx.run(_audio, _audio.AMBIENCE_FADE + Fx.STEP)
	var rain := _audio.ambience_player(AudioIds.AMB_RAIN)
	_audio.set_ambience([AudioIds.AMB_FIRE])
	Fx.run(_audio, _audio.AMBIENCE_FADE / 2.0)
	_audio.set_ambience([AudioIds.AMB_RAIN])
	Fx.run(_audio, _audio.AMBIENCE_FADE)
	assert_object(_audio.ambience_player(AudioIds.AMB_RAIN)).is_same(rain)
	assert_float(_audio.ambience_level(AudioIds.AMB_RAIN)).is_equal(1.0)


func test_ducking_lowers_music_and_ambience_smoothly_and_restores() -> void:
	_audio.play_music(AudioIds.MUS_COMBAT)
	_audio.set_ambience([AudioIds.AMB_RAIN])
	_audio.play_sfx(AudioIds.UI_CONFIRM)
	Fx.run(_audio, _audio.MUSIC_FADE_IN + Fx.STEP)
	var music := _audio.get_node("Music") as AudioStreamPlayer
	var rain := _audio.ambience_player(AudioIds.AMB_RAIN)
	var effect := _audio.sfx_voice_players(AudioIds.UI_CONFIRM)[0] as AudioStreamPlayer
	assert_float(music.volume_db).is_equal_approx(0.0, 0.01)
	_audio.set_ducked(true)
	assert_bool(_audio.is_ducked()).is_true()
	_audio.advance(_audio.DUCK_FADE / 2.0)
	assert_float(_audio.duck_db_now()).is_equal_approx(_audio.DUCK_DB / 2.0, 0.01)
	assert_float(music.volume_db).is_equal_approx(_audio.DUCK_DB / 2.0, 0.01)
	Fx.run(_audio, _audio.DUCK_FADE)
	assert_float(music.volume_db).is_equal_approx(_audio.DUCK_DB, 0.01)
	assert_float(rain.volume_db).is_equal_approx(-6.0 + _audio.DUCK_DB, 0.01)
	assert_float(effect.volume_db).is_equal_approx(-2.0, 0.01)  # effects are never ducked
	_audio.set_ducked(false)
	Fx.run(_audio, _audio.DUCK_FADE + Fx.STEP)
	assert_float(_audio.duck_db_now()).is_equal(0.0)
	assert_float(music.volume_db).is_equal_approx(0.0, 0.01)
	assert_float(rain.volume_db).is_equal_approx(-6.0, 0.01)


## Music and ambience go on in menus (the tree paused); world effects pause with the world, UI ones don't.
func test_process_modes_keep_music_running_while_paused() -> void:
	assert_int(_audio.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	var world_holder := _audio.get_node("Sfx/World")
	assert_int(world_holder.process_mode).is_equal(Node.PROCESS_MODE_PAUSABLE)
	_audio.play_sfx(AudioIds.HIT, Vector2(10, 10))
	_audio.play_sfx(AudioIds.UI_CONFIRM)
	var spatial := _audio.sfx_voice_players(AudioIds.HIT)[0]
	var flat := _audio.sfx_voice_players(AudioIds.UI_CONFIRM)[0]
	get_tree().paused = true
	assert_bool(spatial.can_process()).is_false()
	assert_bool(flat.can_process()).is_true()
	assert_bool((_audio.get_node("Music") as Node).can_process()).is_true()
	get_tree().paused = false


## Quitting with sounds playing leaked their playbacks at exit (M12 exit-leak check): on leaving the tree the
## Audio node stops every player and drops its stream, so the AudioServer can retire them before shutdown.
## The leak itself only shows at engine exit (the restart tests, e.g. tests/m6/qa_restart); this checks the
## release that prevents it.
func test_leaving_the_tree_stops_every_player_and_drops_its_stream() -> void:
	_audio.play_music(AudioIds.MUS_TOWN)
	_audio.set_ambience([AudioIds.AMB_RAIN])
	_audio.play_sfx(AudioIds.HIT, Vector2.ZERO)
	_audio.play_sfx(AudioIds.UI_CONFIRM)
	var players: Array[Node] = _audio.find_children("*", "", true, false).filter(
			func(node: Node) -> bool: return node is AudioStreamPlayer or node is AudioStreamPlayer2D)
	assert_int(players.filter(func(node: Node) -> bool: return bool(node.get(&"playing"))).size()).is_equal(4)
	remove_child(_audio)
	for player: Node in players:
		assert_bool(bool(player.get(&"playing"))).override_failure_message(player.name).is_false()
		assert_object(player.get(&"stream")).override_failure_message(player.name).is_null()
	add_child(_audio)
