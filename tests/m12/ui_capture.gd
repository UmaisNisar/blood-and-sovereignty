extends "res://tests/m6/ui_capture.gd"
## Screenshots of the M12 audio settings at 640×360 in a real window: the pause menu with its Audio row, the
## audio settings as they open, after changes (a volume at 0%, Mute on) and with the gamepad's hint. A
## FakeAudio and a fake SaveManager stand in for the autoloads: no settings or save file is read or written.
## The M6 capture's helpers (`_shot`, `_act`, `_frames`, the study as background) are reused.
##
##   & $env:GODOT_BIN --path . --scene res://tests/m12/ui_capture.tscn -- --capture=<absolute dir>
##
## Prints `CAPTURE <path>` per shot, then `CAPTURE_DONE`. Exit 0 done, 1 a shot failed, 2 bad arguments.

const Fakes := preload("res://tests/m12/ui_fakes.gd")


func _run() -> void:
	_add_background()
	_saves = FakeSaves.new()
	add_child(_saves)
	var audio := Fakes.FakeAudio.new()
	audio.volumes = {&"Master": 0.8, &"Music": 0.6, &"Ambience": 0.7, &"SFX": 1.0}
	add_child(audio)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var pause := (load(PAUSE_SCENE) as PackedScene).instantiate() as PauseMenu
	pause.save_manager = _saves
	pause.quit_handler = func() -> void: pass
	pause.ui_sounds.audio = audio
	layer.add_child(pause)
	pause.get_audio_screen().audio = audio
	pause.get_audio_screen().ui_sounds.audio = audio
	await _frames(3)
	pause.open()
	for _i: int in 2:
		await _act(&"move_down")
	await _shot("m12_pause_menu_audio_row.png")
	await _act(&"interact")
	await _shot("m12_audio_settings.png")
	await _act(&"move_down")
	for _i: int in 6:
		await _act(&"move_left")
	for _i: int in 3:
		await _act(&"move_down")
	await _act(&"interact")
	await _shot("m12_audio_settings_music_0_muted.png")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_X
	pad.pressed = true
	get_tree().root.push_input(pad)
	await _shot("m12_audio_settings_gamepad.png")
	await _act(&"cancel")
	await _shot("m12_pause_menu_after_audio.png")
	print("CAPTURE_SOUNDS %s" % [audio.sfx])
	print("CAPTURE_CALLS %s" % [audio.calls])
	print("CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)
