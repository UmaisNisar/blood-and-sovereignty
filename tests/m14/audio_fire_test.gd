extends GdUnitTestSuite
## M14 E9 (R6, R7), agent U: no ticking clock anywhere, and the fireplace crackle only where a fire is visible.
## - The real content: no ambience layer or sound plays a ticking-clock file, the file and its ledger row are gone
##   (the tower-clock bell at dusk is a different recording and stays); room tone is no longer a clock; only a
##   location whose scene has a visible fire lists `amb_fire`.
## - The AudioDirector (with the M12 stand-ins): `amb_fire` from the HQ's profile plays only while a visible node
##   in AudioIds.FIRE_SOURCE_GROUP is in the current location; it starts when one appears, fades when it is hidden
##   or freed, and a fire in the location being left (queued for deletion) does not count.

const FakeAudio := preload("res://tests/m12/fixtures/director_fake_audio.gd")
const FakeWorld := preload("res://tests/m12/fixtures/director_fake_world.gd")
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const CLOCK_FILE := "res://assets/audio/ambience/bart_ticking_clock.wav"
const HQ := &"loc_test_hq"
const STUDY := &"loc_test_study"

var _audio: FakeAudio
var _router: FakeWorld
var _director: AudioDirector


func before_test() -> void:
	_audio = auto_free(FakeAudio.new()) as FakeAudio
	_audio.content = AudioContent.new()
	_audio.content.locations.append(_profile(HQ, [AudioIds.AMB_FIRE, AudioIds.AMB_ROOM]))
	_audio.content.locations.append(_profile(STUDY, [AudioIds.AMB_ROOM]))
	_router = auto_free(FakeWorld.new()) as FakeWorld
	_director = AudioDirector.new()
	_director.audio = _audio
	_director.router = _router
	for source: String in ["night_cycle", "game_state", "headquarters"]:
		_director.set(source, auto_free(FakeWorld.new()))
	_director.loading_check = func() -> bool: return false
	add_child(auto_free(_director) as AudioDirector)
	_director.set_process(false)
	_director.set_physics_process(false)


static func _profile(id: StringName, ambience: Array[StringName]) -> LocationAudioData:
	var data := LocationAudioData.new()
	data.location_id = id
	data.music = AudioIds.MUS_HQ
	data.ambience = ambience
	return data


## A stand-in location holding a fireplace in the fire group, as a location scene would.
func _location_with_fire() -> Node2D:
	var location := auto_free(Node2D.new()) as Node2D
	var fireplace := Node2D.new()
	fireplace.name = "Fireplace"
	fireplace.add_to_group(AudioIds.FIRE_SOURCE_GROUP, true)
	location.add_child(fireplace)
	add_child(location)
	return location


func _ambience_calls() -> Array:
	var calls: Array = []
	for call: Array in _audio.calls:
		if call[0] == "ambience":
			calls.append(call[1])
	return calls


# --- The real content ------------------------------------------------------------------------------------

func test_no_ambience_or_sound_plays_a_ticking_clock() -> void:
	var content := load(AudioContent.PATH) as AudioContent
	var paths: PackedStringArray = []
	for layer: AmbienceData in content.ambience:
		paths.append(layer.stream.resource_path)
	for sound: SoundData in content.sounds:
		for stream: AudioStream in sound.streams:
			paths.append(stream.resource_path)
	for path: String in paths:
		assert_bool(path.containsn("ticking")).override_failure_message("a ticking clock plays: " + path).is_false()
	assert_str(content.find_ambience(AudioIds.AMB_ROOM).stream.resource_path).not_contains("clock")
	assert_bool(FileAccess.file_exists(CLOCK_FILE)).is_false()
	assert_str(FileAccess.get_file_as_string("res://assets/ASSET_LICENSES.md")).not_contains("ticking_clock")
	assert_str(FileAccess.get_file_as_string("res://assets/CREDITS.md")).not_contains("ticking")
	# The dusk bell is a tower clock striking, not ticking: it stays (owner asked only for the ticking).
	assert_str(content.find_sound(AudioIds.NIGHT_BEGIN).streams[0].resource_path).contains("tower_clock")


func test_no_location_profile_has_a_clock_and_fire_is_listed_only_with_a_visible_fire() -> void:
	var content := load(AudioContent.PATH) as AudioContent
	var registry := load(REGISTRY_PATH) as LocationRegistry
	for profile: LocationAudioData in content.locations:
		var scene := load(registry.scenes.get(profile.location_id, "")) as PackedScene
		assert_object(scene).override_failure_message("no scene for %s" % profile.location_id).is_not_null()
		var has_fire := _has_fire_source(scene)
		assert_bool(AudioIds.AMB_FIRE in profile.ambience).override_failure_message(
				"%s: amb_fire listed %s, a fire source in its scene %s" % [profile.location_id,
				AudioIds.AMB_FIRE in profile.ambience, has_fire]).is_equal(has_fire)
	# The HQ keeps its fire (from its fireplace) and its room tone (the rain through the walls).
	var hq := content.find_location(&"loc_demo_hq")
	assert_array(hq.ambience).contains_exactly([AudioIds.AMB_FIRE, AudioIds.AMB_ROOM])
	assert_array(content.find_location(&"loc_demo_study").ambience).contains_exactly([AudioIds.AMB_ROOM])


## Whether the location scene holds a fire the director counts (instanced, never added to the tree).
func _has_fire_source(scene: PackedScene) -> bool:
	var root := scene.instantiate()
	var found := AudioDirector.is_fire_source(root)
	for node: Node in root.find_children("*", "", true, false):
		found = found or AudioDirector.is_fire_source(node)
	root.free()
	return found


# --- The director's gate -----------------------------------------------------------------------------------

func test_without_a_visible_fire_the_hq_plays_no_fire() -> void:
	_router.location_changed.emit(HQ)
	assert_array(_ambience_calls()).is_equal([[AudioIds.AMB_ROOM]])
	_director.update(0.016)
	assert_array(_ambience_calls()).is_equal([[AudioIds.AMB_ROOM]])
	assert_bool(_director.fire_visible()).is_false()


func test_a_visible_fireplace_plays_the_fire_and_hiding_or_freeing_it_stops_it() -> void:
	var location := _location_with_fire()
	_router.location_changed.emit(HQ)
	assert_array(_ambience_calls()).is_equal([[AudioIds.AMB_FIRE, AudioIds.AMB_ROOM]])
	var fireplace := location.get_node("Fireplace") as Node2D
	fireplace.visible = false  # PresenceCondition hides an absent one
	_director.update(0.016)
	assert_array(_ambience_calls()).is_equal([[AudioIds.AMB_FIRE, AudioIds.AMB_ROOM], [AudioIds.AMB_ROOM]])
	fireplace.visible = true
	_director.update(0.016)
	_director.update(0.016)  # no change: nothing more asked
	assert_array(_ambience_calls()).is_equal([[AudioIds.AMB_FIRE, AudioIds.AMB_ROOM], [AudioIds.AMB_ROOM],
			[AudioIds.AMB_FIRE, AudioIds.AMB_ROOM]])
	location.free()
	_director.update(0.016)
	assert_array(_ambience_calls().back()).is_equal([AudioIds.AMB_ROOM])


func test_a_fireplace_fire_entering_the_tree_joins_the_fire_group_and_plays_the_fire() -> void:
	_router.location_changed.emit(HQ)
	var location := auto_free(Node2D.new()) as Node2D
	var fire := FireplaceFire.new()
	location.add_child(fire)
	add_child(location)  # node_added reaches the director, as when the router adds the HQ
	assert_bool(fire.is_in_group(AudioIds.FIRE_SOURCE_GROUP)).is_true()
	_director.update(0.016)
	assert_array(_ambience_calls()).is_equal([[AudioIds.AMB_ROOM], [AudioIds.AMB_FIRE, AudioIds.AMB_ROOM]])


func test_a_fire_in_the_location_being_left_does_not_count_and_a_fireless_profile_ignores_fires() -> void:
	var location := _location_with_fire()
	_router.location_changed.emit(STUDY)  # a fire in the tree, but the study's profile has no fire
	_director.update(0.016)
	assert_array(_ambience_calls()).is_equal([[AudioIds.AMB_ROOM]])
	location.queue_free()  # the router frees the old location this way when the new one arrives
	_router.location_changed.emit(HQ)
	assert_bool(_director.fire_visible()).is_false()
	assert_array(_ambience_calls()).is_equal([[AudioIds.AMB_ROOM]])  # the HQ without a fire: same layers
	await get_tree().process_frame
	_director.update(0.016)
	assert_array(_ambience_calls()).is_equal([[AudioIds.AMB_ROOM]])
