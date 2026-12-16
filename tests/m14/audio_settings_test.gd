extends GdUnitTestSuite
## M14 E9 (R8), agent U: the "Text sounds" setting and the per-machine settings helper (MachineSettings).
## - AudioSettings keeps `text_sounds` (on by default) in the [audio] section; a damaged value falls back to on and
##   is named; saving keeps every other section of the file (the guidance's "Hints" lives there).
## - MachineSettings reads a default for a missing file, key, empty path or wrong type; writes only on a net
##   change and keeps the rest of the file; an empty path writes nothing.
## - The settings screen (titled "Settings" since M14): a "Hints" switch, `[guide] hints` read on opening and written
##   on close only when it changed, without saving the audio settings; the GuidanceDirector reads the new value.
## - The audio settings screen: a "Text sounds" switch row that flips with interact, left or right, applies at
##   once and is saved on close only when it really changed.
## Files: only under user://test_settings/m14_audio/ (deleted before and after). The player's settings file is
## never named, read or written.

const SCREEN_SCENE := "res://ui/menus/audio_settings_screen.tscn"
const Fakes := preload("res://tests/m12/ui_fakes.gd")
const Core := preload("res://tests/m12/core_fixtures.gd")
const DIR := "user://test_settings/m14_audio"
const PATH := DIR + "/settings.cfg"
const TEXT_ROW := 4
const HINTS_ROW := 6

var _keys: Fakes = Fakes.new()
var _buses: Array[Vector2] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_clean()
	_buses = Core.snapshot_buses()


func after_test() -> void:
	_clean()
	Core.restore_buses(_buses)


func _clean() -> void:
	for file: String in [PATH, PATH + MachineSettings.TEMP_SUFFIX]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	if DirAccess.dir_exists_absolute(DIR):
		DirAccess.remove_absolute(DIR)


func _write_raw(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


# --- AudioSettings ------------------------------------------------------------------------------------------

func test_text_sounds_is_on_by_default_and_round_trips_through_the_test_file() -> void:
	var settings := AudioSettings.new()
	assert_bool(settings.text_sounds).is_true()
	settings.text_sounds = false
	settings.muted = true
	assert_int(settings.save_to(PATH)).is_equal(OK)
	var loaded := AudioSettings.new()
	assert_int(loaded.load_from(PATH)).is_equal(OK)
	assert_bool(loaded.text_sounds).is_false()
	assert_bool(loaded.muted).is_true()
	assert_str(loaded.problem).is_empty()
	loaded.reset()
	assert_bool(loaded.text_sounds).is_true()


func test_a_damaged_text_sounds_value_falls_back_to_on_and_is_named() -> void:
	_write_raw("[audio]\nversion=1\nmuted=false\ntext_sounds=\"loud\"\n")
	var loaded := AudioSettings.new()
	assert_int(loaded.load_from(PATH)).is_equal(OK)
	assert_bool(loaded.text_sounds).is_true()
	assert_str(loaded.problem).contains("text_sounds")


func test_saving_the_audio_settings_keeps_other_sections() -> void:
	assert_int(MachineSettings.write(PATH, "guide", "hints", false)).is_equal(OK)
	var settings := AudioSettings.new()
	settings.text_sounds = false
	assert_int(settings.save_to(PATH)).is_equal(OK)
	assert_bool(MachineSettings.read(PATH, "guide", "hints", true)).is_false()
	assert_bool(MachineSettings.read(PATH, AudioSettings.SECTION, AudioSettings.TEXT_SOUNDS_KEY, true)).is_false()
	# And the other way round: a hint switch written later keeps the audio settings.
	assert_int(MachineSettings.write(PATH, "guide", "hints", true)).is_equal(OK)
	var loaded := AudioSettings.new()
	assert_int(loaded.load_from(PATH)).is_equal(OK)
	assert_bool(loaded.text_sounds).is_false()


# --- MachineSettings ----------------------------------------------------------------------------------------

func test_read_gives_the_default_for_no_path_no_file_no_key_or_another_type() -> void:
	assert_bool(MachineSettings.read("", "guide", "hints", true)).is_true()
	assert_bool(MachineSettings.read(PATH, "guide", "hints", true)).is_true()
	_write_raw("[guide]\nhints=3\nother=false\n")
	assert_bool(MachineSettings.read(PATH, "guide", "hints", true)).is_true()  # an int, not a bool
	assert_bool(MachineSettings.read(PATH, "guide", "missing", true)).is_true()
	assert_bool(MachineSettings.read(PATH, "guide", "other", true)).is_false()
	_write_raw("this is [not a config")
	assert_bool(MachineSettings.read(PATH, "guide", "other", true)).is_true()


func test_write_needs_a_path_and_writes_only_a_net_change() -> void:
	assert_int(MachineSettings.write("", "guide", "hints", false)).is_equal(ERR_UNCONFIGURED)
	assert_bool(DirAccess.dir_exists_absolute(DIR)).is_false()
	assert_int(MachineSettings.write(PATH, "guide", "hints", false)).is_equal(OK)
	# A marker the ConfigFile would drop if it rewrote the file.
	var file := FileAccess.open(PATH, FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string("; unchanged marker\n")
	file.close()
	assert_int(MachineSettings.write(PATH, "guide", "hints", false)).is_equal(OK)  # the same value
	assert_str(FileAccess.get_file_as_string(PATH)).contains("unchanged marker")
	assert_int(MachineSettings.write(PATH, "guide", "hints", true)).is_equal(OK)  # a change: rewritten
	assert_str(FileAccess.get_file_as_string(PATH)).not_contains("unchanged marker")
	assert_bool(MachineSettings.read(PATH, "guide", "hints", false)).is_true()


# --- The Audio node and the screen ------------------------------------------------------------------------

func test_the_audio_node_saves_and_loads_text_sounds_at_its_test_path() -> void:
	var audio := Core.manager(self, Core.content())
	audio.settings_path = PATH
	var changes: Array[int] = []
	audio.settings_changed.connect(func() -> void: changes.append(1))
	audio.set_text_sounds(false)
	audio.set_text_sounds(false)  # no change: no signal
	assert_int(changes.size()).is_equal(1)
	assert_int(audio.save_settings()).is_equal(OK)
	var fresh := Core.manager(self, Core.content())
	fresh.settings_path = PATH
	assert_int(fresh.load_settings()).is_equal(OK)
	assert_bool(fresh.text_sounds_enabled()).is_false()
	audio.free()
	fresh.free()


func _screen(audio: Fakes.FakeAudio) -> AudioSettingsScreen:
	var layer := auto_free(CanvasLayer.new()) as CanvasLayer
	get_tree().root.add_child(layer)
	layer.add_child(audio)
	var screen := (load(SCREEN_SCENE) as PackedScene).instantiate() as AudioSettingsScreen
	screen.audio = audio
	screen.ui_sounds.audio = audio
	layer.add_child(screen)
	return screen


func test_the_screen_has_a_text_sounds_switch_saved_only_on_a_net_change() -> void:
	var audio := Fakes.FakeAudio.new()
	var screen := _screen(audio)
	screen.open()
	await _keys.next_frame()
	assert_str(screen.get_row_texts()[TEXT_ROW]).is_equal("Text sounds")
	assert_str(screen.get_value_texts()[TEXT_ROW]).is_equal("On")
	for _i: int in TEXT_ROW:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	assert_bool(audio.text_sounds).is_false()
	assert_str(screen.get_value_texts()[TEXT_ROW]).is_equal("Off")
	await _keys.press_later(&"move_right")
	assert_bool(audio.text_sounds).is_true()
	await _keys.press_later(&"cancel")  # flipped and back: no net change, nothing saved
	assert_int(audio.saves).is_equal(0)
	screen.open()
	await _keys.next_frame()
	for _i: int in TEXT_ROW:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_left")
	await _keys.press_later(&"cancel")
	assert_bool(audio.text_sounds).is_false()
	assert_int(audio.saves).is_equal(1)
	assert_array(Array(audio.calls)).is_equal(["set_text_sounds false", "set_text_sounds true",
			"set_text_sounds false", "save_settings"])
	# The words fit their label: nothing is cut to an ellipsis.
	var label := screen.get_node("Box/Name%d" % TEXT_ROW) as Label
	assert_bool(label.get_minimum_size().x <= label.size.x or not label.clip_text).is_true()
	assert_float(label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			label.get_theme_font_size(&"font_size")).x).is_less_equal(label.size.x)


func test_the_settings_screen_shows_and_writes_the_hints_switch_and_guidance_reads_it() -> void:
	assert_int(MachineSettings.write(PATH, "guide", "hints", false)).is_equal(OK)
	var audio := Fakes.FakeAudio.new()
	audio.settings_path = PATH
	var screen := _screen(audio)
	screen.open()
	await _keys.next_frame()
	assert_str((screen.get_node("Box/Title") as Label).text).is_equal("Settings")
	assert_str(screen.get_row_texts()[HINTS_ROW]).is_equal("Hints")
	assert_str(screen.get_value_texts()[HINTS_ROW]).is_equal("Off")  # read from the file
	for _i: int in HINTS_ROW + 2:  # past the last row: it stays on Hints
		await _keys.press_later(&"move_down")
	assert_int(screen.get_selected()).is_equal(HINTS_ROW)
	await _keys.press_later(&"interact")
	assert_str(screen.get_value_texts()[HINTS_ROW]).is_equal("On")
	assert_bool(MachineSettings.read(PATH, "guide", "hints", false)).is_false()  # written on close, not before
	await _keys.press_later(&"cancel")
	assert_bool(MachineSettings.read(PATH, "guide", "hints", false)).is_true()
	assert_int(audio.saves).is_equal(0)  # the audio settings didn't change: not saved
	# The GuidanceDirector reads the file each time it would offer a hint.
	var saved_path: String = Audio.settings_path
	Audio.settings_path = PATH
	var guidance := GuidanceDirector.new()
	var enabled: bool = bool(guidance.call(&"_hints_enabled"))
	Audio.settings_path = saved_path
	guidance.free()
	assert_bool(enabled).is_true()
	# Flipped and flipped back: no net change, the file isn't rewritten.
	var file := FileAccess.open(PATH, FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string("; unchanged marker
")
	file.close()
	screen.open()
	await _keys.next_frame()
	for _i: int in HINTS_ROW:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_left")
	await _keys.press_later(&"move_right")
	await _keys.press_later(&"cancel")
	assert_str(FileAccess.get_file_as_string(PATH)).contains("unchanged marker")


## M14 review: a settings file that exists but can't be parsed (or read) is never written over, by either writer;
## it stays byte-identical, the write reports the error, and no temporary file is left behind.
func test_an_unreadable_settings_file_is_never_written_over() -> void:
	var damaged := "[audio]
master=0.4
[guide
hints=false
this is not a config line
"
	_write_raw(damaged)
	var before := FileAccess.get_file_as_bytes(PATH)
	assert_int(MachineSettings.write(PATH, "guide", "hints", true)).is_equal(ERR_FILE_CANT_READ)
	var settings := AudioSettings.new()
	settings.text_sounds = false
	assert_int(settings.save_to(PATH)).is_equal(ERR_FILE_CANT_READ)
	var audio := Core.manager(self, Core.content())
	audio.settings_path = PATH
	audio.set_volume(AudioIds.MUSIC, 0.3)
	assert_int(audio.save_settings()).is_equal(ERR_FILE_CANT_READ)
	audio.free()
	assert_array(Array(FileAccess.get_file_as_bytes(PATH))).is_equal(Array(before))
	assert_bool(FileAccess.file_exists(PATH + MachineSettings.TEMP_SUFFIX)).is_false()


## The write goes through a temporary file that replaces the old one: the result is complete and nothing is left over.
func test_a_write_replaces_the_file_whole_and_leaves_no_temporary_file() -> void:
	assert_int(MachineSettings.write(PATH, "guide", "hints", false)).is_equal(OK)  # a first run: no file yet
	var settings := AudioSettings.new()
	settings.muted = true
	assert_int(settings.save_to(PATH)).is_equal(OK)  # over the existing file
	assert_bool(FileAccess.file_exists(PATH + MachineSettings.TEMP_SUFFIX)).is_false()
	var loaded := AudioSettings.new()
	assert_int(loaded.load_from(PATH)).is_equal(OK)
	assert_bool(loaded.muted).is_true()
	assert_bool(MachineSettings.read(PATH, "guide", "hints", true)).is_false()
