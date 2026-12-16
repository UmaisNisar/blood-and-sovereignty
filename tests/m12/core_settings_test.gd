extends GdUnitTestSuite
## Audio settings (M12 plan G5) and the bus layout: volumes and mute reach the real AudioServer buses at once;
## AudioSettings round-trips a ConfigFile, clamps, and falls back to defaults (with a reason) for a damaged or
## missing file; an empty `settings_path` reads and writes nothing. Files only under user://test_settings/;
## the real user://settings.cfg is never touched. The buses are restored after every test.

const Fx := preload("res://tests/m12/core_fixtures.gd")
const FOLDER := "user://test_settings/"
const PATH := FOLDER + "core_settings.cfg"

var _audio: Fx.AudioManagerScript
var _buses: Array[Vector2] = []


func before_test() -> void:
	_buses = Fx.snapshot_buses()
	_audio = Fx.manager(self, Fx.content())
	_remove_file()


func after_test() -> void:
	_audio.free()
	Fx.restore_buses(_buses)
	_remove_file()


func test_bus_layout_has_four_buses_sending_to_master() -> void:
	assert_str(str(ProjectSettings.get_setting("audio/buses/default_bus_layout"))) \
			.is_equal("res://default_bus_layout.tres")
	assert_int(AudioServer.bus_count).is_equal(4)
	assert_str(AudioServer.get_bus_name(0)).is_equal("Master")
	for bus: StringName in [AudioIds.MUSIC, AudioIds.AMBIENCE, AudioIds.SFX]:
		var index := AudioServer.get_bus_index(bus)
		assert_int(index).override_failure_message("no bus %s" % bus).is_greater(0)
		assert_str(String(AudioServer.get_bus_send(index))).is_equal("Master")
	var layout := load("res://default_bus_layout.tres") as AudioBusLayout
	assert_object(layout).is_not_null()


func test_volumes_and_mute_apply_to_the_real_buses() -> void:
	var settings_sent: Array[bool] = []
	_audio.settings_changed.connect(func() -> void: settings_sent.append(true))
	_audio.set_volume(AudioIds.MUSIC, 0.5)
	var music := AudioServer.get_bus_index(AudioIds.MUSIC)
	assert_float(AudioServer.get_bus_volume_db(music)).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_float(_audio.get_volume(AudioIds.MUSIC)).is_equal(0.5)
	_audio.set_volume(AudioIds.SFX, 0.0)
	var sfx := AudioServer.get_bus_index(AudioIds.SFX)
	assert_bool(AudioServer.is_bus_mute(sfx)).is_true()
	assert_float(AudioServer.get_bus_volume_db(sfx)).is_less_equal(_audio.SILENT_DB)
	_audio.set_volume(AudioIds.SFX, 2.0)
	assert_float(_audio.get_volume(AudioIds.SFX)).is_equal(1.0)
	assert_bool(AudioServer.is_bus_mute(sfx)).is_false()
	assert_float(AudioServer.get_bus_volume_db(sfx)).is_equal_approx(0.0, 0.001)
	_audio.set_volume(AudioIds.AMBIENCE, -1.0)
	assert_float(_audio.get_volume(AudioIds.AMBIENCE)).is_equal(0.0)
	_audio.set_muted(true)
	assert_bool(_audio.is_muted()).is_true()
	assert_bool(AudioServer.is_bus_mute(0)).is_true()
	_audio.set_muted(false)
	assert_bool(AudioServer.is_bus_mute(0)).is_false()
	assert_int(settings_sent.size()).is_equal(6)
	_audio.set_volume(&"Voice", 0.3)  # not a bus: nothing changes
	assert_int(settings_sent.size()).is_equal(6)


func test_defaults_are_applied_on_ready() -> void:
	for bus: StringName in AudioIds.BUSES:
		assert_float(_audio.get_volume(bus)).is_equal(AudioSettings.DEFAULT_VOLUMES[bus])
	var music := AudioServer.get_bus_index(AudioIds.MUSIC)
	assert_float(AudioServer.get_bus_volume_db(music)).is_equal_approx(linear_to_db(0.8), 0.01)
	assert_bool(_audio.is_muted()).is_false()


func test_settings_round_trip_through_the_file() -> void:
	_audio.settings_path = PATH
	_audio.set_volume(AudioIds.MASTER, 0.7)
	_audio.set_volume(AudioIds.AMBIENCE, 0.25)
	_audio.set_muted(true)
	assert_int(_audio.save_settings()).is_equal(OK)
	assert_bool(FileAccess.file_exists(PATH)).is_true()
	var other := Fx.manager(self, Fx.content())
	other.settings_path = PATH
	assert_int(other.load_settings()).is_equal(OK)
	assert_float(other.get_volume(AudioIds.MASTER)).is_equal_approx(0.7, 0.0001)
	assert_float(other.get_volume(AudioIds.AMBIENCE)).is_equal_approx(0.25, 0.0001)
	assert_float(other.get_volume(AudioIds.MUSIC)).is_equal_approx(0.8, 0.0001)
	assert_bool(other.is_muted()).is_true()
	assert_bool(AudioServer.is_bus_mute(0)).is_true()
	assert_str(other.settings_problem()).is_empty()
	other.free()


func test_out_of_range_and_damaged_values_in_the_file() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := ConfigFile.new()
	file.set_value(AudioSettings.SECTION, "music", 3.5)
	file.set_value(AudioSettings.SECTION, "sfx", -2)
	file.set_value(AudioSettings.SECTION, "ambience", "loud")
	file.set_value(AudioSettings.SECTION, AudioSettings.MUTED_KEY, "yes")
	file.save(PATH)
	var settings := AudioSettings.new()
	assert_int(settings.load_from(PATH)).is_equal(OK)
	assert_float(settings.get_volume(AudioIds.MUSIC)).is_equal(1.0)
	assert_float(settings.get_volume(AudioIds.SFX)).is_equal(0.0)
	assert_float(settings.get_volume(AudioIds.AMBIENCE)).is_equal(1.0)
	assert_bool(settings.muted).is_false()
	assert_str(settings.problem).contains("ambience").contains("muted")


func test_a_damaged_file_falls_back_to_defaults_with_a_reason() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("[audio\nmusic = = ((\n")
	file.close()
	_audio.set_volume(AudioIds.MUSIC, 0.1)
	_audio.settings_path = PATH
	assert_int(_audio.load_settings()).is_not_equal(OK)
	assert_float(_audio.get_volume(AudioIds.MUSIC)).is_equal(AudioSettings.DEFAULT_VOLUMES[AudioIds.MUSIC])
	assert_str(_audio.settings_problem()).contains("could not be read")


func test_a_missing_file_gives_defaults_with_a_reason() -> void:
	_audio.set_volume(AudioIds.SFX, 0.3)
	_audio.settings_path = PATH
	assert_int(_audio.load_settings()).is_equal(ERR_FILE_NOT_FOUND)
	assert_float(_audio.get_volume(AudioIds.SFX)).is_equal(1.0)
	assert_str(_audio.settings_problem()).contains("no settings file")


func test_an_empty_path_reads_and_writes_nothing() -> void:
	assert_str(_audio.settings_path).is_empty()
	_audio.set_volume(AudioIds.MUSIC, 0.3)
	assert_int(_audio.save_settings()).is_equal(ERR_UNCONFIGURED)
	assert_int(_audio.load_settings()).is_equal(ERR_UNCONFIGURED)
	assert_float(_audio.get_volume(AudioIds.MUSIC)).is_equal(0.3)
	assert_bool(FileAccess.file_exists(PATH)).is_false()


func test_clamp_volume() -> void:
	assert_float(AudioSettings.clamp_volume(-0.5)).is_equal(0.0)
	assert_float(AudioSettings.clamp_volume(0.4)).is_equal(0.4)
	assert_float(AudioSettings.clamp_volume(9.0)).is_equal(1.0)
	assert_float(AudioSettings.clamp_volume(NAN, 0.8)).is_equal(0.8)
	assert_float(AudioSettings.clamp_volume(INF, 0.6)).is_equal(0.6)


func _remove_file() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
