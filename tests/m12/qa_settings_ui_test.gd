extends GdUnitTestSuite
## QA M12: the audio settings screen and UI sounds in the real game (core/main/main.tscn: the real pause menu with
## Resume, Load, Audio, Quit; the real AudioSettingsScreen; the real HQ operations board), driven with named-action
## keys and with simulated gamepad events (D-pad, left stick, A, B, Start; no physical controller).
## - Scenario 9: each of the four volumes and Mute changed with the keyboard and with the gamepad; after every
##   press the AudioServer bus shows the new value at once; closing writes the suite's test settings file only when
##   something changed (the file's values checked), and a visit with no change writes nothing.
## - Scenario 10: UI sounds on real navigation (pause menu, audio screen, the board): one sound per real move,
##   confirm, back and open; none at an edge or for a press that changed nothing.
## Settings: user://test_settings/qa_m12_settings.cfg only (deleted before and after); the player's own settings
## file is never named, read or written. Saves: user://test_saves/qa_m12_settings.

const Session := preload("res://tests/m12/qa_session_m12.gd")
const Driver := preload("res://tests/m12/qa_driver_m12.gd")
const SAVE_DIR := "user://test_saves/qa_m12_settings"
const SETTINGS := "user://test_settings/qa_m12_settings.cfg"
const UI: Array[StringName] = [AudioIds.UI_MOVE, AudioIds.UI_CONFIRM, AudioIds.UI_BACK, AudioIds.UI_OPEN]
const MOVE := AudioIds.UI_MOVE
const CONFIRM := AudioIds.UI_CONFIRM
const BACK := AudioIds.UI_BACK
const OPEN := AudioIds.UI_OPEN
const MASTER_ROW := 0
const MUSIC_ROW := 1
const AMBIENCE_ROW := 2
const SFX_ROW := 3
const MUTE_ROW := 5  # M14: Text sounds is row 4
const HINTS_ROW := 6  # M14: the last row

var _s: Session = null
var _d: Driver = null


func before_test() -> void:
	_s = Session.new()
	_d = (await _s.start_m12(self, SAVE_DIR, SETTINGS)) as Driver
	_ok(_d.error.is_empty())
	assert_str(Audio.settings_path).is_equal(SETTINGS)
	# Start from the defaults (the session puts back whatever was there before).
	for bus: StringName in AudioIds.BUSES:
		Audio.set_volume(bus, AudioSettings.DEFAULT_VOLUMES[bus])
	Audio.set_muted(false)
	_s.delete_settings_file()


func after_test() -> void:
	await _s.stop()


func test_keyboard_changes_every_volume_and_mute_buses_follow_at_once_and_close_saves_only_a_change() -> void:
	var mark: int = _d.sfx.size()
	_ok(await _d.open_pause())
	assert_array(_ui(mark)).is_equal([OPEN])
	await _d.menu_up()  # Resume is the top: an edge
	assert_array(_ui(mark)).is_equal([OPEN])
	await _d.menu_down()
	await _d.menu_down()
	await _d.menu_down()  # Quit
	await _d.menu_down()  # the bottom edge
	assert_array(_ui(mark)).is_equal([OPEN, MOVE, MOVE, MOVE])
	await _d.menu_up()  # Audio
	await _d.menu_accept()
	assert_bool(_d.audio_screen().is_open()).is_true()
	assert_array(_ui(mark)).is_equal([OPEN, MOVE, MOVE, MOVE, MOVE, CONFIRM])  # confirm, not confirm + open
	assert_array(Array(_d.audio_screen().get_row_texts())).is_equal(["Master", "Music", "Ambience", "Effects",
			"Text sounds", "Mute", "Hints"])
	assert_array(Array(_d.audio_screen().get_value_texts())).is_equal(["100%", "80%", "100%", "100%", "On",
			"Off", "On"])

	mark = _d.sfx.size()
	await _d.menu_right()  # Master at 100%: nothing changes, no sound
	assert_array(_ui(mark)).is_empty()
	await _step_and_check(AudioIds.MASTER, false, [0.9, 0.8, 0.7], false)
	_ok(await _d.audio_to_row(MUSIC_ROW))
	await _step_and_check(AudioIds.MUSIC, false, [0.7, 0.6], false)
	_ok(await _d.audio_to_row(AMBIENCE_ROW))
	await _step_and_check(AudioIds.AMBIENCE, false, [0.9], false)
	_ok(await _d.audio_to_row(SFX_ROW))
	await _step_and_check(AudioIds.SFX, false, [0.9, 0.8, 0.7, 0.6, 0.5], false)
	_ok(await _d.audio_to_row(HINTS_ROW))
	await _d.menu_down()  # the bottom edge
	_ok(await _d.audio_to_row(MUTE_ROW))
	var before_mute: int = _d.sfx.size()
	await _d.menu_accept()
	assert_bool(Audio.is_muted()).is_true()
	assert_bool(Driver.bus_matches(AudioIds.MASTER, 0.7, true)).override_failure_message(str(Driver.bus_state(AudioIds.MASTER))).is_true()
	await _d.menu_right()
	assert_bool(Audio.is_muted()).is_false()
	assert_bool(Driver.bus_matches(AudioIds.MASTER, 0.7, false)).is_true()
	await _d.menu_left()
	assert_bool(Audio.is_muted()).is_true()
	assert_array(_ui(before_mute)).is_equal([CONFIRM, MOVE, MOVE])
	print("QA_M12 keyboard: values %s, ui sounds on the screen %s" % [_d.audio_screen().get_value_texts(), _ui(mark)])
	assert_bool(FileAccess.file_exists(SETTINGS)).override_failure_message("written before closing").is_false()

	# Back: closes, writes the test file once, the pause menu takes over.
	var before_back: int = _d.sfx.size()
	await _d.menu_back()
	assert_bool(_d.audio_screen().is_open()).is_false()
	assert_bool(_d.pause_menu().is_open()).is_true()
	assert_array(_ui(before_back)).is_equal([BACK])
	_assert_file({AudioIds.MASTER: 0.7, AudioIds.MUSIC: 0.6, AudioIds.AMBIENCE: 0.9, AudioIds.SFX: 0.5}, true)

	# A visit that changes nothing writes nothing.
	_s.delete_settings_file()
	assert_int(int(_d.pause_menu().get(&"_selected"))).is_equal(PauseMenu.Item.AUDIO)
	await _d.menu_accept()
	assert_bool(_d.audio_screen().is_open()).is_true()
	await _d.menu_down()
	await _d.menu_up()
	await _d.menu_back()
	assert_bool(_d.audio_screen().is_open()).is_false()
	assert_bool(FileAccess.file_exists(SETTINGS)).override_failure_message("a visit without a change wrote the file").is_false()
	before_back = _d.sfx.size()
	await _d.menu_back()
	assert_bool(_d.pause_menu().is_open()).is_false()
	assert_bool(_d.tree.paused).is_false()
	assert_array(_ui(before_back)).is_equal([BACK])
	# The settings stay in effect after the menus close.
	assert_bool(Driver.bus_matches(AudioIds.MUSIC, 0.6)).is_true()
	assert_bool(Driver.bus_matches(AudioIds.SFX, 0.5)).is_true()


func test_gamepad_changes_every_volume_and_mute_with_the_d_pad_stick_and_buttons_and_close_saves() -> void:
	var mark: int = _d.sfx.size()
	_ok(await _d.open_pause(true))
	_ok(await _d.open_audio_from_pause(true))
	assert_array(_ui(mark)).is_equal([OPEN, MOVE, MOVE, CONFIRM])
	mark = _d.sfx.size()
	await _step_and_check(AudioIds.MASTER, true, [0.9], false)
	# One push of the left stick steps once, however long it is held.
	var before: int = _d.sfx.size()
	_d.pad_axis(JOY_AXIS_LEFT_X, -1.0)
	await _d.physics_frames(20)
	_d.pad_axis(JOY_AXIS_LEFT_X, 0.0)
	await _d.physics_frames(Driver.MENU_GAP)
	assert_float(Audio.get_volume(AudioIds.MASTER)).is_equal_approx(0.8, 0.001)
	assert_bool(Driver.bus_matches(AudioIds.MASTER, 0.8)).is_true()
	assert_array(_ui(before)).is_equal([MOVE])
	_ok(await _d.audio_to_row(MUSIC_ROW, true))
	await _step_and_check(AudioIds.MUSIC, true, [0.9, 1.0], true)
	_ok(await _d.audio_to_row(AMBIENCE_ROW, true))
	await _step_and_check(AudioIds.AMBIENCE, true, [0.9], false)
	_ok(await _d.audio_to_row(SFX_ROW, true))
	await _step_and_check(AudioIds.SFX, true, [0.9], false)
	_ok(await _d.audio_to_row(MUTE_ROW, true))
	await _d.menu_accept(true)
	assert_bool(Audio.is_muted()).is_true()
	assert_bool(Driver.bus_matches(AudioIds.MASTER, 0.8, true)).is_true()
	print("QA_M12 gamepad: values %s, hint '%s', ui sounds %s" % [_d.audio_screen().get_value_texts(),
			_d.audio_screen().get_hint(), _ui(mark)])
	assert_bool(FileAccess.file_exists(SETTINGS)).is_false()
	await _d.menu_back(true)  # B
	assert_bool(_d.audio_screen().is_open()).is_false()
	_assert_file({AudioIds.MASTER: 0.8, AudioIds.MUSIC: 1.0, AudioIds.AMBIENCE: 0.9, AudioIds.SFX: 0.9}, true)
	await _d.menu_back(true)
	assert_bool(_d.pause_menu().is_open()).is_false()


func test_the_board_sounds_once_per_real_move_confirm_and_back_and_never_at_an_edge() -> void:
	_ok(await _d.opening_night_to_dusk())
	var mark: int = _d.sfx.size()
	_ok(await _d.open_board())
	await _d.physics_frames(Driver.MENU_GAP)
	assert_array(_ui(mark)).is_equal([OPEN])
	var board: OperationsBoard = _d.board()
	var presses: Array[String] = []
	# Every direction, several times: a move sound exactly when the board's cursor changed.
	for code: Key in [KEY_W, KEY_A, KEY_S, KEY_S, KEY_S, KEY_S, KEY_S, KEY_S, KEY_S, KEY_D, KEY_D, KEY_W, KEY_A, KEY_A]:
		var before: Variant = board.call(&"_ui_cursor")
		var at: int = _d.sfx.size()
		await _d.menu_press(code, JOY_BUTTON_INVALID, false)
		var moved: bool = before != board.call(&"_ui_cursor")
		var heard: Array[StringName] = _ui(at)
		presses.append("%s:%s%s" % [OS.get_keycode_string(code), "moved" if moved else "edge", heard])
		assert_array(heard).override_failure_message("%s: moved %s, heard %s" % [OS.get_keycode_string(code), moved,
				heard]).is_equal([MOVE] if moved else [])
	print("QA_M12 board presses: %s" % [presses])
	assert_bool(presses.any(func(p: String) -> bool: return p.contains("edge"))).override_failure_message(
			"no edge was reached").is_true()
	var at_confirm: int = _d.sfx.size()
	await _d.menu_accept()
	await _d.menu_back()
	assert_bool(board.is_open()).is_false()
	assert_array(_ui(at_confirm)).override_failure_message("confirm then back: %s" % [_ui(at_confirm)]) \
			.is_equal([CONFIRM, BACK])


# --- Helpers --------------------------------------------------------------------------------------------

## The UI sounds since `from`, in order.
func _ui(from: int) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in _d.sfx_ids(from):
		if UI.has(id):
			found.append(id)
	return found


## On the selected row of the open audio screen: one press per value (left, or right with `up`), each checked at
## once on Audio, the AudioServer bus and the shown percentage, each with one move sound.
func _step_and_check(bus: StringName, pad: bool, values: Array, up: bool) -> void:
	for value: float in values:
		var at: int = _d.sfx.size()
		if up:
			await _d.menu_right(pad)
		else:
			await _d.menu_left(pad)
		assert_float(Audio.get_volume(bus)).override_failure_message("%s is %.2f, not %.2f" % [bus,
				Audio.get_volume(bus), value]).is_equal_approx(value, 0.001)
		assert_bool(Driver.bus_matches(bus, value, Audio.is_muted())).override_failure_message("%s bus %s for %.2f"
				% [bus, Driver.bus_state(bus), value]).is_true()
		assert_str(_d.audio_screen().get_value_texts()[_d.audio_screen().get_selected()]).is_equal(
				"%d%%" % roundi(value * 100.0))
		assert_array(_ui(at)).is_equal([MOVE])


func _assert_file(volumes: Dictionary, muted: bool) -> void:
	assert_bool(FileAccess.file_exists(SETTINGS)).override_failure_message("the test settings file was not written") \
			.is_true()
	var file := ConfigFile.new()
	assert_int(file.load(SETTINGS)).is_equal(OK)
	for bus: StringName in volumes:
		assert_float(float(file.get_value(AudioSettings.SECTION, AudioSettings.key_for(bus), -1.0))) \
				.override_failure_message("%s in the file" % bus).is_equal_approx(float(volumes[bus]), 0.001)
	assert_bool(bool(file.get_value(AudioSettings.SECTION, AudioSettings.MUTED_KEY, not muted))).is_equal(muted)
	print("QA_M12 settings file %s: %s" % [SETTINGS, FileAccess.get_file_as_string(SETTINGS).replace("\n", " ")])


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error if _d != null else "no driver").is_true()
