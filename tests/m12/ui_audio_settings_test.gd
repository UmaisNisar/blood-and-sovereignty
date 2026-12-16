extends GdUnitTestSuite
## The audio settings screen (M12 plan G5): its rows and values, stepping each volume by 10% with clamping at
## 0 and 100%, Mute, changes applied at once, the settings saved when it closes, keyboard and gamepad (one
## step per stick push), working while the tree is paused, a box that never changes, and opening from the
## pause menu and going back to it. Settings are saved only by a real close after a change: never unchanged,
## never when freed, never by a pause menu whose audio settings were not opened. A FakeAudio stands in for the Audio autoload: nothing real is written.

const SCREEN_SCENE := "res://ui/menus/audio_settings_screen.tscn"
const PAUSE_SCENE := "res://ui/menus/pause_menu.tscn"
const Fakes := preload("res://tests/m12/ui_fakes.gd")
const FakeSaves := preload("res://tests/m6/fixtures/ui_fake_save_manager.gd")
const BOX_SIZE := Vector2(240, 160)  # M14: seven rows (Text sounds and Hints added)
const PAUSE_BOX_SIZE := Vector2(208, 112)

var _keys: Fakes = Fakes.new()
var _layer: CanvasLayer
var _audio: Fakes.FakeAudio
var _saves: FakeSaves
var _opened: Array[StringName] = []
var _closed: Array[StringName] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_opened.clear()
	_closed.clear()
	EventBus.menu_opened.connect(_on_opened)
	EventBus.menu_closed.connect(_on_closed)
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_audio = Fakes.FakeAudio.new()
	_audio.volumes = {&"Master": 1.0, &"Music": 0.7, &"Ambience": 0.55, &"SFX": 0.0}
	_layer.add_child(_audio)
	_saves = FakeSaves.new()


func after_test() -> void:
	EventBus.menu_opened.disconnect(_on_opened)
	EventBus.menu_closed.disconnect(_on_closed)
	_layer.free()
	_saves.free()
	get_tree().paused = false


func _on_opened(menu_id: StringName) -> void:
	_opened.append(menu_id)


func _on_closed(menu_id: StringName) -> void:
	_closed.append(menu_id)


func _screen() -> AudioSettingsScreen:
	var screen := (load(SCREEN_SCENE) as PackedScene).instantiate() as AudioSettingsScreen
	screen.audio = _audio
	screen.ui_sounds.audio = _audio
	_layer.add_child(screen)
	return screen


## Opens `screen` and waits a frame, so the next press is not the opening one.
func _open(screen: AudioSettingsScreen) -> void:
	screen.open()
	await _keys.next_frame()


func _pause_menu() -> PauseMenu:
	var menu := (load(PAUSE_SCENE) as PackedScene).instantiate() as PauseMenu
	menu.save_manager = _saves
	menu.transition_check = func() -> bool: return false
	menu.quit_handler = func() -> void: pass
	menu.ui_sounds.audio = _audio
	_layer.add_child(menu)
	menu.get_audio_screen().audio = _audio
	menu.get_audio_screen().ui_sounds.audio = _audio
	return menu


# --- Rows and values -----------------------------------------------------------------------------------

func test_it_shows_the_four_volumes_and_mute_from_audio() -> void:
	var screen := _screen()
	assert_bool(screen.visible).is_false()
	await _open(screen)
	assert_bool(screen.is_open()).is_true()
	assert_array(Array(screen.get_row_texts())).is_equal(["Master", "Music", "Ambience", "Effects", "Text sounds",
			"Mute", "Hints"])
	# 0.55 rounds to 60% (floor(v + 0.5)); the fill is 8 px per step.
	assert_array(Array(screen.get_value_texts())).is_equal(["100%", "70%", "60%", "0%", "On", "Off", "On"])
	assert_array([screen.get_fill_width(0), screen.get_fill_width(1), screen.get_fill_width(3)]).is_equal([80.0, 56.0,
			0.0])
	assert_int(screen.get_selected()).is_equal(0)
	assert_str(screen.get_hint()).is_equal("[A] [D] Change  [Esc] Back")
	assert_array(_opened).is_equal([AudioSettingsScreen.MENU_ID])
	assert_array(Array(_audio.calls)).is_empty()


func test_volume_steps_round_to_whole_tenths() -> void:
	assert_array([AudioSettingsScreen.volume_steps(0.0), AudioSettingsScreen.volume_steps(0.04),
			AudioSettingsScreen.volume_steps(0.05), AudioSettingsScreen.volume_steps(0.94),
			AudioSettingsScreen.volume_steps(1.0), AudioSettingsScreen.volume_steps(-0.3),
			AudioSettingsScreen.volume_steps(1.7)]).is_equal([0, 0, 1, 9, 10, 0, 10])


# --- Stepping, clamping, applying at once --------------------------------------------------------------

func test_left_and_right_step_each_volume_and_apply_at_once() -> void:
	var screen := _screen()
	await _open(screen)
	await _keys.press_later(&"move_left")  # Master 100 -> 90
	assert_array(Array(_audio.calls)).is_equal(["set_volume Master 0.9"])
	assert_str(screen.get_value_texts()[0]).is_equal("90%")
	assert_float(screen.get_fill_width(0)).is_equal(72.0)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_right")  # Music 70 -> 80
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_left")  # Ambience 60 -> 50
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_right")  # Effects 0 -> 10
	assert_array(Array(_audio.calls)).is_equal(["set_volume Master 0.9", "set_volume Music 0.8",
			"set_volume Ambience 0.5", "set_volume SFX 0.1"])
	assert_array(Array(screen.get_value_texts())).is_equal(["90%", "80%", "50%", "10%", "On", "Off", "On"])
	assert_int(_audio.saves).is_equal(0)  # applied, not yet saved


func test_volumes_clamp_at_0_and_100_percent() -> void:
	var screen := _screen()
	await _open(screen)
	await _keys.press_later(&"move_right")  # Master is already 100%
	assert_array(Array(_audio.calls)).is_empty()
	for _i: int in 3:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_left")  # Effects is already 0%
	assert_array(Array(_audio.calls)).is_empty()
	for _i: int in 12:
		await _keys.press_later(&"move_right")
	assert_str(screen.get_value_texts()[3]).is_equal("100%")
	assert_float(_audio.volumes[&"SFX"]).is_equal_approx(1.0, 0.0001)
	assert_int(_audio.calls.size()).is_equal(10)
	for _i: int in 12:
		await _keys.press_later(&"move_left")
	assert_str(screen.get_value_texts()[3]).is_equal("0%")
	assert_float(_audio.volumes[&"SFX"]).is_equal(0.0)
	assert_int(_audio.calls.size()).is_equal(20)


func test_mute_switches_with_interact_and_with_left_or_right() -> void:
	var screen := _screen()
	await _open(screen)
	for _i: int in 8:  # past the last row (M14: Hints): it stays there
		await _keys.press_later(&"move_down")
	assert_int(screen.get_selected()).is_equal(6)
	await _keys.press_later(&"move_up")  # Mute
	assert_int(screen.get_selected()).is_equal(5)
	await _keys.press_later(&"interact")
	assert_bool(_audio.muted).is_true()
	assert_str(screen.get_value_texts()[5]).is_equal("On")
	await _keys.press_later(&"move_right")
	assert_bool(_audio.muted).is_false()
	await _keys.press_later(&"move_left")
	assert_array(Array(_audio.calls)).is_equal(["set_muted true", "set_muted false", "set_muted true"])
	assert_array(Array(screen.get_value_texts())).is_equal(["100%", "70%", "60%", "0%", "On", "On", "On"])
	await _keys.press_later(&"move_up")
	await _keys.press_later(&"move_up")
	var sounds_before := _audio.sfx.size()
	await _keys.press_later(&"interact")  # interact on a volume row does nothing, and makes no confirm sound
	assert_int(_audio.calls.size()).is_equal(3)
	assert_int(_audio.sfx.size()).is_equal(sounds_before)


# --- Closing and saving --------------------------------------------------------------------------------

func test_back_saves_once_and_closes() -> void:
	var screen := _screen()
	var closed: Array[int] = []
	screen.closed.connect(func() -> void: closed.append(1))
	await _open(screen)
	await _keys.press_later(&"move_left")
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_bool(screen.is_open()).is_false()
	assert_bool(screen.visible).is_false()
	assert_array(Array(_audio.calls)).is_equal(["set_volume Master 0.9", "save_settings"])
	assert_array(closed).is_equal([1])
	assert_array(_closed).is_equal([AudioSettingsScreen.MENU_ID])
	await _keys.tap_key_later(KEY_ESCAPE)  # closed: nothing more
	assert_int(_audio.saves).is_equal(1)


func test_closing_without_a_change_saves_nothing() -> void:
	var screen := _screen()
	await _open(screen)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_right")  # Music 70 -> 80
	await _keys.press_later(&"move_left")  # and back: nothing differs from when it opened
	await _keys.press_later(&"move_up")
	await _keys.press_later(&"move_right")  # Master is already 100%: nothing changes
	assert_bool(screen.has_changes()).is_false()
	await _keys.press_later(&"cancel")
	assert_bool(screen.is_open()).is_false()
	assert_int(_audio.saves).is_equal(0)
	await _open(screen)  # open and close again, untouched
	await _keys.press_later(&"cancel")
	assert_int(_audio.saves).is_equal(0)
	assert_array(_closed).is_equal([AudioSettingsScreen.MENU_ID, AudioSettingsScreen.MENU_ID])


func test_a_change_then_close_saves_once() -> void:
	var screen := _screen()
	await _open(screen)
	for _i: int in 5:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")  # Mute on
	assert_bool(screen.has_changes()).is_true()
	screen.close()
	screen.close()  # already closed: nothing more
	assert_int(_audio.saves).is_equal(1)


func test_freed_while_open_after_a_change_it_closes_once_and_saves_nothing() -> void:
	var screen := _screen()
	await _open(screen)
	await _keys.press_later(&"move_left")
	screen.free()
	assert_int(_audio.saves).is_equal(0)
	assert_array(Array(_audio.calls)).is_equal(["set_volume Master 0.9"])
	assert_array(_closed).is_equal([AudioSettingsScreen.MENU_ID])


func test_it_never_saves_when_it_was_not_opened() -> void:
	var screen := _screen()
	screen.close()
	screen.free()
	var menu := _pause_menu()
	await _keys.press_later(&"pause")
	await _keys.press_later(&"cancel")
	menu.free()  # a pause menu freed without its audio settings ever opening
	var other := _pause_menu()
	await _keys.press_later(&"pause")
	other.free()  # freed while open, the audio settings unopened
	assert_int(_audio.saves).is_equal(0)
	assert_array(Array(_audio.calls)).is_empty()


func test_a_pause_menu_freed_with_changed_audio_settings_open_saves_nothing() -> void:
	var menu := _pause_menu()
	await _keys.press_later(&"pause")
	for _i: int in 2:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	await _keys.press_later(&"move_left")
	menu.free()
	assert_int(_audio.saves).is_equal(0)
	assert_bool(get_tree().paused).is_false()
	assert_array(_closed).is_equal([AudioSettingsScreen.MENU_ID, PauseMenu.MENU_ID])


# --- Input ---------------------------------------------------------------------------------------------

func test_the_gamepad_works_and_one_stick_push_steps_once() -> void:
	var screen := _screen()
	await _open(screen)
	await _keys.send_later(Fakes.button(JOY_BUTTON_DPAD_DOWN, true))
	assert_int(screen.get_selected()).is_equal(1)
	assert_str(screen.get_hint()).is_equal("(LS) Change  (B) Back")
	await _keys.send_later(Fakes.button(JOY_BUTTON_DPAD_DOWN, false))
	for value: float in [0.3, 0.6, 1.0, 0.9]:  # one push to the right: many motion events
		await _keys.send_later(Fakes.axis_x(value))
	assert_str(screen.get_value_texts()[1]).is_equal("80%")
	await _keys.send_later(Fakes.axis_x(0.1))  # back inside the dead zone: released
	await _keys.send_later(Fakes.axis_x(1.0))
	assert_str(screen.get_value_texts()[1]).is_equal("90%")
	await _keys.send_later(Fakes.axis_x(0.0))
	await _keys.send_later(Fakes.button(JOY_BUTTON_DPAD_LEFT, true))
	assert_str(screen.get_value_texts()[1]).is_equal("80%")
	await _keys.send_later(Fakes.key(KEY_D, true))
	await _keys.send_later(Fakes.key(KEY_D, true, true))  # a held key's echoes don't step again
	assert_str(screen.get_value_texts()[1]).is_equal("90%")
	await _keys.send_later(Fakes.button(JOY_BUTTON_B, true))
	assert_bool(screen.is_open()).is_false()
	assert_int(_audio.saves).is_equal(1)


func test_the_opening_press_is_ignored_and_presses_are_consumed() -> void:
	var screen := _screen()
	screen.open()
	_keys.press(&"move_right")  # the same frame as the open
	_keys.press(&"cancel")
	assert_bool(screen.is_open()).is_true()
	assert_array(Array(_audio.calls)).is_empty()


func test_it_works_while_the_tree_is_paused() -> void:
	var screen := _screen()
	get_tree().paused = true
	await _open(screen)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_left")
	assert_array(Array(_audio.calls)).is_equal(["set_volume Music 0.6"])
	await _keys.press_later(&"cancel")
	assert_bool(screen.is_open()).is_false()
	assert_int(_audio.saves).is_equal(1)


# --- Layout --------------------------------------------------------------------------------------------

func test_the_box_never_changes_and_sits_in_the_middle() -> void:
	var screen := _screen()
	await _open(screen)
	await get_tree().process_frame
	var box := screen.get_node("Box") as Control
	var parts: PackedStringArray = ["Box", "Box/Title", "Box/Hint", "Box/Name0", "Box/Value0", "Box/Track1",
			"Box/Name4", "Box/Value4"]
	var expected: Array[Rect2] = _rects(screen, parts)
	assert_vector(box.size).is_equal(BOX_SIZE)
	assert_vector(box.global_position).is_equal(((screen.get_viewport_rect().size - BOX_SIZE) / 2.0).floor())
	await _keys.send_later(Fakes.button(JOY_BUTTON_X, true))  # the hint changes to the gamepad's
	await _keys.press_later(&"move_left")
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_right")
	for _i: int in 3:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	await get_tree().process_frame
	assert_array(_rects(screen, parts)).is_equal(expected)
	for path: String in ["Box/Name0", "Box/Value0", "Box/Hint"]:
		assert_bool(box.get_global_rect().encloses((screen.get_node(path) as Control).get_global_rect())) \
				.override_failure_message(path).is_true()


func _rects(root: Node, paths: PackedStringArray) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for path: String in paths:
		rects.append((root.get_node(path) as Control).get_global_rect())
	return rects


# --- From the pause menu -------------------------------------------------------------------------------

func test_the_pause_menu_opens_it_and_back_returns_there() -> void:
	var menu := _pause_menu()
	await _keys.press_later(&"pause")
	assert_array(Array(menu.get_item_texts())).is_equal(["Resume", "Load", "Settings", "Quit"])
	assert_vector((menu.get_node("Box") as Control).size).is_equal(PAUSE_BOX_SIZE)
	for _i: int in 2:
		await _keys.press_later(&"move_down")
	assert_int(menu.get_selected()).is_equal(PauseMenu.Item.AUDIO)
	await _keys.press_later(&"interact")
	var screen := menu.get_audio_screen()
	assert_bool(screen.is_open()).is_true()
	assert_bool((menu.get_node("Box") as Control).visible).is_false()
	assert_array(_opened).is_equal([PauseMenu.MENU_ID, AudioSettingsScreen.MENU_ID])
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_left")  # Music 70 -> 60, while the tree is paused
	assert_bool(get_tree().paused).is_true()
	assert_array(Array(_audio.calls)).is_equal(["set_volume Music 0.6"])
	await _keys.tap_key_later(KEY_ESCAPE)  # back one step: to the pause menu, not out of it
	assert_bool(screen.is_open()).is_false()
	assert_bool(menu.is_open()).is_true()
	assert_bool((menu.get_node("Box") as Control).visible).is_true()
	assert_int(menu.get_selected()).is_equal(PauseMenu.Item.AUDIO)
	assert_bool(get_tree().paused).is_true()
	assert_int(_audio.saves).is_equal(1)
	assert_array(_closed).is_equal([AudioSettingsScreen.MENU_ID])
	await _keys.tap_key_later(KEY_ESCAPE)
	assert_bool(menu.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_array(_closed).is_equal([AudioSettingsScreen.MENU_ID, PauseMenu.MENU_ID])
	assert_int(_audio.saves).is_equal(1)


func test_closing_the_pause_menu_closes_the_audio_settings_and_saves_a_change() -> void:
	var menu := _pause_menu()
	await _keys.press_later(&"pause")
	for _i: int in 2:
		await _keys.press_later(&"move_down")
	await _keys.press_later(&"interact")
	assert_bool(menu.get_audio_screen().is_open()).is_true()
	await _keys.press_later(&"move_left")  # Master 100 -> 90
	menu.close()
	assert_bool(menu.get_audio_screen().is_open()).is_false()
	assert_int(_audio.saves).is_equal(1)
	assert_bool(get_tree().paused).is_false()
	assert_array(_closed).is_equal([AudioSettingsScreen.MENU_ID, PauseMenu.MENU_ID])
