extends GdUnitTestSuite
## The AudioDirector (M12 plan G1, G4) with a recording Audio and stand-ins for the router, the night cycle,
## GameState, Headquarters and Adrian (tests/m12/fixtures/director_fake_*): locations, the music states,
## ducking, footsteps and the dash, the night cues and the world cues. Time is driven through update() and
## physics_update(); the director's own processing is off. EventBus signals are real and every hold they set
## in NightCycle is released again.

const FakeAudio := preload("res://tests/m12/fixtures/director_fake_audio.gd")
const FakeWorld := preload("res://tests/m12/fixtures/director_fake_world.gd")
const FakePlayer := preload("res://tests/m12/fixtures/director_fake_player.gd")
const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
const STREET := &"loc_test_street"
const STUDY := &"loc_test_study"
const BARE := &"loc_test_bare"
const HQ := NightCycleScript.HQ_LOCATION
const FRAME := 1.0 / 60.0

var _audio: FakeAudio
var _router: FakeWorld
var _night: FakeWorld
var _state: FakeWorld
var _hq: FakeWorld
var _player: FakePlayer
var _director: AudioDirector
var _loading: bool = false
var _engaged: Node = null


func before_test() -> void:
	_loading = false
	_audio = auto_free(FakeAudio.new()) as FakeAudio
	_audio.content = _content()
	_router = auto_free(FakeWorld.new()) as FakeWorld
	_night = auto_free(FakeWorld.new()) as FakeWorld
	_state = auto_free(FakeWorld.new()) as FakeWorld
	_hq = auto_free(FakeWorld.new()) as FakeWorld
	_player = auto_free(FakePlayer.new()) as FakePlayer
	add_child(_player)
	_director = AudioDirector.new()
	_director.audio = _audio
	_director.router = _router
	_director.night_cycle = _night
	_director.game_state = _state
	_director.headquarters = _hq
	_director.loading_check = func() -> bool: return _loading
	_director.player = _player
	add_child(auto_free(_director) as AudioDirector)
	_director.set_process(false)
	_director.set_physics_process(false)


func after_test() -> void:
	if is_instance_valid(_engaged):
		_engaged.free()


static func _content() -> AudioContent:
	var content := AudioContent.new()
	content.locations.append(_profile(STREET, AudioIds.MUS_TOWN, [AudioIds.AMB_RAIN, AudioIds.AMB_GASLAMP],
			AudioIds.SURFACE_STONE))
	content.locations.append(_profile(STUDY, AudioIds.MUS_INTERIOR, [AudioIds.AMB_ROOM], AudioIds.SURFACE_WOOD))
	content.locations.append(_profile(HQ, AudioIds.MUS_HQ, [AudioIds.AMB_FIRE, AudioIds.AMB_ROOM],
			AudioIds.SURFACE_WOOD))
	return content


static func _profile(id: StringName, music: StringName, ambience: Array[StringName], surface: StringName) \
		-> LocationAudioData:
	var data := LocationAudioData.new()
	data.location_id = id
	data.music = music
	data.ambience = ambience
	data.surface = surface
	return data


func _engage(on: bool) -> void:
	if on and _engaged == null:
		_engaged = Node.new()
		add_child(_engaged)
		_engaged.add_to_group(Enemy.ENGAGED_GROUP)
	elif not on and _engaged != null:
		_engaged.free()
		_engaged = null


# --- Locations and music -----------------------------------------------------------------------------------

func test_a_location_sets_its_music_and_ambience() -> void:
	_router.location_changed.emit(STREET)
	assert_array(_audio.calls).is_equal([["music", AudioIds.MUS_TOWN, false],
			["ambience", [AudioIds.AMB_RAIN, AudioIds.AMB_GASLAMP]]])
	_audio.clear()
	_router.location_changed.emit(STREET)  # the same place again (a respawn): nothing new is asked
	assert_array(_audio.calls).is_empty()
	_router.location_changed.emit(STUDY)
	assert_array(_audio.calls).is_equal([["music", AudioIds.MUS_INTERIOR, false], ["ambience", [AudioIds.AMB_ROOM]]])
	assert_str(String(_director.surface())).is_equal(String(AudioIds.SURFACE_WOOD))


func test_a_location_without_a_profile_is_silent() -> void:
	_router.location_changed.emit(STREET)
	_audio.clear()
	_router.location_changed.emit(BARE)
	assert_array(_audio.calls).is_equal([["stop", false], ["ambience", []]])
	assert_str(String(_director.surface())).is_equal(String(AudioIds.SURFACE_STONE))


func test_combat_fades_in_fast_holds_after_the_last_enemy_then_returns_gently() -> void:
	_router.location_changed.emit(STREET)
	_audio.clear()
	_director.update(FRAME)
	assert_array(_audio.calls).is_empty()
	_engage(true)
	_director.update(FRAME)
	assert_array(_audio.calls).is_equal([["music", AudioIds.MUS_COMBAT, true]])
	for _i: int in 30:
		_director.update(FRAME)
	assert_int(_audio.calls.size()).is_equal(1)  # held, not asked again
	_engage(false)
	_director.update(1.0)
	_director.update(1.9)
	assert_int(_audio.calls.size()).is_equal(1)  # 2.9 s after the last one left: still combat
	_director.update(0.2)
	assert_array(_audio.calls).is_equal([["music", AudioIds.MUS_COMBAT, true], ["music", AudioIds.MUS_TOWN, false]])


func test_an_enemy_engaging_again_during_the_hold_keeps_combat_music() -> void:
	_router.location_changed.emit(STREET)
	_engage(true)
	_director.update(FRAME)
	_engage(false)
	_director.update(2.0)
	_engage(true)
	_director.update(FRAME)
	_engage(false)
	_director.update(2.5)
	assert_array(_audio.of_kind("music")).is_equal([["music", AudioIds.MUS_TOWN, false],
			["music", AudioIds.MUS_COMBAT, true]])


func test_a_location_change_ends_the_combat_hold() -> void:
	_router.location_changed.emit(STREET)
	_engage(true)
	_director.update(FRAME)
	_engage(false)
	_director.update(FRAME)
	_audio.clear()
	_router.location_changed.emit(STUDY)
	assert_array(_audio.of_kind("music")).is_equal([["music", AudioIds.MUS_INTERIOR, false]])


func test_the_dawn_report_plays_dawn_music_until_it_closes_and_wins_over_combat() -> void:
	_router.location_changed.emit(HQ)
	_audio.clear()
	_night.dawn_reported.emit(DawnReport.new())
	EventBus.menu_opened.emit(DawnReportScreen.MENU_ID)
	assert_array(_audio.calls).is_equal([["music", AudioIds.MUS_DAWN, false]])  # and not ducked
	_engage(true)
	_director.update(FRAME)
	assert_int(_audio.calls.size()).is_equal(1)
	_engage(false)
	_director.update(5.0)
	EventBus.menu_closed.emit(DawnReportScreen.MENU_ID)
	assert_array(_audio.calls).is_equal([["music", AudioIds.MUS_DAWN, false], ["music", AudioIds.MUS_HQ, false]])


func test_a_dawn_report_left_open_after_its_sting_returns_to_the_location_music() -> void:
	_router.location_changed.emit(HQ)
	_audio.clear()
	_audio.music_finished.emit(AudioIds.MUS_HQ)  # not the sting, no report: nothing
	_night.dawn_reported.emit(DawnReport.new())
	EventBus.menu_opened.emit(DawnReportScreen.MENU_ID)
	_audio.music_finished.emit(AudioIds.MUS_DAWN)  # the sting ended, the report is still open
	assert_array(_audio.calls).is_equal([["music", AudioIds.MUS_DAWN, false], ["music", AudioIds.MUS_HQ, false]])
	EventBus.menu_closed.emit(DawnReportScreen.MENU_ID)
	assert_int(_audio.calls.size()).is_equal(2)  # already the HQ's music
	# The next dawn plays its sting again.
	_night.dawn_reported.emit(DawnReport.new())
	EventBus.menu_opened.emit(DawnReportScreen.MENU_ID)
	assert_array(_audio.of_kind("music").back()).is_equal(["music", AudioIds.MUS_DAWN, false])
	EventBus.menu_closed.emit(DawnReportScreen.MENU_ID)
	_audio.clear()
	_audio.music_finished.emit(AudioIds.MUS_DAWN)  # a stray end after the report closed changes nothing
	assert_array(_audio.calls).is_empty()


# --- Ducking -----------------------------------------------------------------------------------------------

func test_dialogue_and_menus_duck_until_the_last_one_closes() -> void:
	EventBus.dialogue_started.emit(&"chr_test")
	assert_array(_audio.calls).is_equal([["duck", true]])
	EventBus.menu_opened.emit(&"pause")
	EventBus.dialogue_ended.emit(&"chr_test")
	assert_array(_audio.calls).is_equal([["duck", true]])  # the pause menu is still open
	EventBus.menu_closed.emit(&"pause")
	assert_array(_audio.calls).is_equal([["duck", true], ["duck", false]])
	EventBus.menu_closed.emit(&"pause")  # a stray close changes nothing
	assert_int(_audio.calls.size()).is_equal(2)
	EventBus.menu_opened.emit(&"audio")  # the audio settings screen (agent S) ducks like any menu
	EventBus.menu_closed.emit(&"audio")
	assert_array(_audio.calls).is_equal([["duck", true], ["duck", false], ["duck", true], ["duck", false]])


# --- Footsteps and the dash --------------------------------------------------------------------------------

func _walk(px: int, state: Player.State = Player.State.MOVE) -> void:
	_player.state = state
	for _i: int in px:
		_player.position += Vector2(1, 0)
		_director.physics_update()


func test_walking_steps_on_the_locations_surface_at_the_feet() -> void:
	_router.location_changed.emit(STREET)
	_audio.clear()
	_player.position = Vector2(100, 50)
	_player.state = Player.State.MOVE
	_director.physics_update()  # starts from here
	_walk(60)  # stride 16.8, the first after half: steps at +9, +26, +43, +59 px
	var steps := _audio.of_kind("sfx")
	assert_int(steps.size()).is_equal(4)
	for step: Array in steps:
		assert_str(String(step[1])).is_equal(String(AudioIds.STEP_STONE))
	assert_vector(steps[0][2] as Vector2).is_equal(Vector2(109, 50))
	_router.location_changed.emit(STUDY)
	_audio.clear()
	_walk(20)
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.STEP_WOOD])


func test_no_footsteps_standing_still_dead_interacting_attacking_or_veiled() -> void:
	_router.location_changed.emit(STREET)
	_audio.clear()
	_player.state = Player.State.MOVE
	for _i: int in 120:
		_director.physics_update()  # in MOVE against a wall: no distance
	for state: Player.State in [Player.State.IDLE, Player.State.DEAD, Player.State.INTERACTING,
			Player.State.ATTACK, Player.State.ABILITY, Player.State.FEED, Player.State.HURT]:
		_walk(60, state)
	assert_array(_audio.calls).is_empty()
	# M14 E1: DASH is Blood Veil's travel. No footsteps, and no state cue: the veil's one cue comes from
	# BloodVeil.veiled (tests/m12/director_actor_cues_test.gd).
	_walk(60, Player.State.DASH)
	assert_array(_audio.calls).is_empty()


func test_no_player_no_sound() -> void:
	_player.state = Player.State.DASH
	remove_child(_player)
	_director.physics_update()
	_walk(60)
	assert_array(_audio.calls).is_empty()
	add_child(_player)


# --- Night and dawn ----------------------------------------------------------------------------------------

func test_leaving_the_hq_at_dusk_begins_the_night_but_a_load_does_not() -> void:
	_night.phase_changed.emit(NightPhase.DAWN)
	_night.phase_changed.emit(NightPhase.DUSK)
	assert_array(_audio.calls).is_empty()
	_night.phase_changed.emit(NightPhase.NIGHT)
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.NIGHT_BEGIN])
	_night.phase_changed.emit(NightPhase.DUSK)
	_loading = true
	_night.phase_changed.emit(NightPhase.NIGHT)
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.NIGHT_BEGIN])


func test_first_light_and_the_forced_retreat_once_a_night_away_from_the_hq() -> void:
	_night.phase_changed.emit(NightPhase.DUSK)
	_night.phase_changed.emit(NightPhase.NIGHT)
	_audio.clear()
	_night.first_light.emit()
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.FIRST_LIGHT, null]])
	_audio.clear()
	_night.location = STREET
	_night.clock_changed.emit(1, NightCycle.NIGHT_SECONDS, true)
	assert_array(_audio.calls).is_empty()
	_night.clock_changed.emit(0, NightCycle.NIGHT_SECONDS, true)
	_night.clock_changed.emit(0, NightCycle.NIGHT_SECONDS, false)
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.FORCED_RETREAT, null]])
	# The next night, at the HQ: dawn simply arrives.
	_night.phase_changed.emit(NightPhase.DAWN)
	_night.phase_changed.emit(NightPhase.DUSK)
	_night.phase_changed.emit(NightPhase.NIGHT)
	_audio.clear()
	_night.location = HQ
	_night.clock_changed.emit(0, NightCycle.NIGHT_SECONDS, true)
	assert_array(_audio.calls).is_empty()


# --- World -------------------------------------------------------------------------------------------------

func test_a_new_item_plays_the_pickup_but_a_load_or_a_loss_does_not() -> void:
	_state.items = ["item_a"] as Array[String]
	_state.changed.emit()
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.PICKUP])
	_state.changed.emit()  # another change, no new item
	_state.items = [] as Array[String]
	_state.changed.emit()
	assert_int(_audio.calls.size()).is_equal(1)
	_loading = true
	_state.items = ["item_a", "item_b"] as Array[String]
	_state.changed.emit()
	_loading = false
	_state.changed.emit()  # item_b arrived with the load: not new now
	assert_int(_audio.calls.size()).is_equal(1)


func test_a_new_facility_plays_the_build_cue() -> void:
	_hq.changed.emit()  # money changed, nothing built
	assert_array(_audio.calls).is_empty()
	_hq.facilities = [&"facility_test"] as Array[StringName]
	_hq.changed.emit()
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.BUILD])
	_loading = true
	_hq.facilities = [&"facility_test", &"facility_other"] as Array[StringName]
	_hq.changed.emit()
	assert_int(_audio.calls.size()).is_equal(1)


func test_a_failed_autosave_makes_no_save_cue() -> void:
	EventBus.save_point_used.emit(STREET, &"rest", ERR_FILE_CANT_WRITE)
	assert_array(_audio.calls).is_empty()
	EventBus.save_point_used.emit(STREET, &"rest", OK)
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.SAVE])


## (Until M14 §4C it also heard the off when Blood ran dry; Adrian's Blood is gone.)
func test_senses_off_sounds_for_the_players_toggle_not_for_automatic_turn_offs() -> void:
	var senses := EnhancedSenses.new()
	senses.fade_seconds = 0.0
	senses.transition_check = func() -> bool: return false
	add_child(auto_free(senses) as EnhancedSenses)
	assert_bool(senses.toggle()).is_true()
	assert_bool(senses.toggle()).is_true()  # his own toggle off
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.SENSES_ON, AudioIds.SENSES_OFF])
	_audio.clear()
	assert_bool(senses.toggle()).is_true()
	# M14 §4C G4 (lead's decision): a menu or a conversation only suspends the look, silently; Senses stays on.
	EventBus.menu_opened.emit(&"pause")
	assert_bool(senses.is_active()).is_true()
	EventBus.menu_closed.emit(&"pause")
	EventBus.dialogue_started.emit(&"chr_test")
	assert_bool(senses.is_active()).is_true()
	EventBus.dialogue_ended.emit(&"chr_test")
	EventBus.player_died.emit()  # Adrian dying turns it off, quietly
	assert_bool(senses.is_active()).is_false()
	EventBus.player_respawned.emit()
	await get_tree().process_frame  # a toggle in the frame a blocker closed is refused
	assert_bool(senses.toggle()).is_true()
	SaveManager.load_finished.emit(1, OK)  # ... and so does a load
	assert_bool(senses.is_active()).is_false()
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.SENSES_ON, AudioIds.PLAYER_DEATH, AudioIds.SENSES_ON])


func test_save_point_senses_and_inspect_cues() -> void:
	EventBus.save_point_used.emit(STREET, &"rest", OK)
	EventBus.senses_changed.emit(true)
	EventBus.senses_changed.emit(false)
	EventBus.inspect_requested.emit(PackedStringArray(["A page."]))
	EventBus.inspect_closed.emit()
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.SAVE, AudioIds.SENSES_ON, AudioIds.SENSES_OFF,
			AudioIds.INSPECT])


func test_leaving_the_tree_disconnects_everything() -> void:
	remove_child(_director)
	_router.location_changed.emit(STREET)
	EventBus.dialogue_started.emit(&"chr_test")
	EventBus.dialogue_ended.emit(&"chr_test")
	_night.first_light.emit()
	assert_array(_audio.calls).is_empty()
	add_child(_director)
	_director.set_process(false)
	_director.set_physics_process(false)
	_night.first_light.emit()
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.FIRST_LIGHT])
