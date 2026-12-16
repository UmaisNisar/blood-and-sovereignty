extends GdUnitTestSuite
## The audio lint (tests/m12/content_audio_lint.gd) over the real audio content, location registry, ledgers
## and credits (M12 plan G2, G3, G6), plus the location profiles the owner's direction asks for. The lint's
## rules are shown to fail on planted problems in content_audio_lint_test.gd.

const Lint := preload("res://tests/m12/content_audio_lint.gd")
const REGISTRY_PATH := "res://content/locations/location_registry.tres"


func _lint() -> Lint:
	return Lint.new(load(AudioContent.PATH) as AudioContent, load(REGISTRY_PATH) as LocationRegistry)


func test_the_real_audio_content_passes_the_lint() -> void:
	var lint := _lint()
	assert_object(lint.content).is_not_null()
	var problems := lint.check_all()
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_every_id_and_every_location_has_content() -> void:
	var content := load(AudioContent.PATH) as AudioContent
	assert_int(content.music.size()).is_equal(AudioIds.MUSIC_IDS.size())
	assert_int(content.ambience.size()).is_equal(AudioIds.AMBIENCE_IDS.size())
	assert_int(content.sounds.size()).is_equal(AudioIds.SFX_IDS.size())
	var registry := load(REGISTRY_PATH) as LocationRegistry
	assert_int(content.locations.size()).is_equal(registry.scenes.size())
	for id: StringName in AudioIds.SFX_IDS:
		assert_object(content.find_sound(id)).override_failure_message("no sound %s" % id).is_not_null()


## G3: the HQ is home, the street and yard town, the study an interior; the arena and corridor are ordinary
## danger places (town), so nothing in the demo is uncanny or plays the uncanny drone.
func test_the_demo_locations_follow_the_direction() -> void:
	var content := load(AudioContent.PATH) as AudioContent
	var expected := {
		&"loc_demo_hq": [AudioIds.MOOD_HOME, AudioIds.MUS_HQ, AudioIds.SURFACE_WOOD],
		&"loc_demo_street": [AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN, AudioIds.SURFACE_STONE],
		&"loc_demo_yard": [AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN, AudioIds.SURFACE_STONE],
		&"loc_demo_study": [AudioIds.MOOD_INTERIOR, AudioIds.MUS_INTERIOR, AudioIds.SURFACE_WOOD],
		&"loc_demo_arena": [AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN, AudioIds.SURFACE_STONE],
		&"loc_demo_corridor": [AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN, AudioIds.SURFACE_STONE],
	}
	for location_id: StringName in expected:
		var profile := content.find_location(location_id)
		assert_object(profile).override_failure_message("no profile for %s" % location_id).is_not_null()
		var want: Array = expected[location_id]
		assert_str(String(profile.mood)).override_failure_message(String(location_id)).is_equal(String(want[0]))
		assert_str(String(profile.music)).override_failure_message(String(location_id)).is_equal(String(want[1]))
		assert_str(String(profile.surface)).override_failure_message(String(location_id)).is_equal(String(want[2]))
		assert_bool(AudioIds.AMB_UNCANNY in profile.ambience).is_false()
	var hq := content.find_location(&"loc_demo_hq")
	assert_bool(AudioIds.AMB_FIRE in hq.ambience and AudioIds.AMB_ROOM in hq.ambience).is_true()


## Music sits under the key gameplay cues in the starting mix (tuned by ear at M14).
func test_the_key_cues_sit_above_the_music() -> void:
	var content := load(AudioContent.PATH) as AudioContent
	var loudest_music := -INF
	for track: MusicTrackData in content.music:
		loudest_music = maxf(loudest_music, track.volume_db)
	for id: StringName in [AudioIds.ENEMY_WINDUP, AudioIds.HIT, AudioIds.GUARD_ALARMED, AudioIds.PLAYER_HURT]:
		assert_float(content.find_sound(id).volume_db).override_failure_message(String(id)).is_greater(loudest_music)
