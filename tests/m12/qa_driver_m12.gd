extends "res://tests/m11/qa_driver_m11.gd"
## QA M12 (test harness, not game code): the M11 driver (unchanged, with M6–M10 underneath) plus what audio QA
## needs in the real main scene. Headless the dummy audio driver makes no sound, so this records what the game
## **asked** the `Audio` autoload to play, and what Audio's read-only hooks say it is doing:
## - every `sfx_played` (id, process frame, physics frame), `music_changed` and `ambience_changed`;
## - a sample every process frame: the music track on the player and its fade gain, the requested track, the
##   frame's delta, the ambience layers' gains, how many Music-bus players are playing;
## - every enemy telegraph that appears (the physics frame it was first seen visible) and, at the moment of each
##   `sfx_enemy_windup`, which enemies' telegraphs were visible (the cue and the picture in the same call);
## - at each guard cue, the guard's glyph text then (the "?" / "!" is the visual counterpart).
## Menus are driven with named-action keys (W/S/A/D, E, Esc) or simulated gamepad buttons (no physical pad).
## Presses in menus are paced on physics frames (a person can't press faster than that); every wait is capped
## in real time, as in M6–M11.

const PAD_START := JOY_BUTTON_START
const PAD_LEFT_BUTTON := JOY_BUTTON_DPAD_LEFT
const PAD_RIGHT_BUTTON := JOY_BUTTON_DPAD_RIGHT
## Physics frames between two menu presses (about 100 ms at 60 Hz).
const MENU_GAP := 6
## Floating slack on the fade budgets.
const EPSILON := 0.0005

## [id, process frame, physics frame, msec].
var sfx: Array[Array] = []
## [id, process frame].
var music_requests: Array[Array] = []
## [id, process frame] per Audio.music_finished (a track that does not loop reached the end of its file).
var music_finished: Array[Array] = []
## [frame, id] for each track change at gain above silence that was a natural end (music_finished in that frame):
## not a cut by the game's fader, but whether the file ends quietly is not checkable headless.
var natural_ends: Array[Array] = []
## [ids, process frame].
var ambience_requests: Array[Array] = []
## [process frame, track now, gain now, requested, delta, Music-bus players playing, {ambience id: gain}].
var samples: Array[Array] = []
## [physics frame, enemy name] when a telegraph was first seen visible.
var telegraphs_seen: Array[Array] = []
## [physics frame, names of enemies whose telegraph was visible at that moment] per sfx_enemy_windup.
var windups_heard: Array[Array] = []
## [id, the guard's glyph text at that moment] per guard cue.
var guard_cues: Array[Array] = []

var _telegraph_was: Dictionary[int, bool] = {}


func _init(main_node: Node) -> void:
	super(main_node)
	Audio.sfx_played.connect(_on_sfx_played)
	Audio.music_changed.connect(_on_music_changed)
	Audio.ambience_changed.connect(_on_ambience_changed)
	Audio.music_finished.connect(_on_music_finished)
	tree.process_frame.connect(_on_process_frame)
	tree.physics_frame.connect(_on_physics_frame_m12)


func dispose() -> void:
	for button: JoyButton in [PAD_START, PAD_LEFT_BUTTON, PAD_RIGHT_BUTTON]:
		pad_button(button, false)
	for pair: Array in [[Audio.sfx_played, _on_sfx_played], [Audio.music_changed, _on_music_changed],
			[Audio.ambience_changed, _on_ambience_changed], [Audio.music_finished, _on_music_finished],
			[tree.process_frame, _on_process_frame],
			[tree.physics_frame, _on_physics_frame_m12]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])
	super.dispose()


func director() -> AudioDirector:
	return main.get_tree().get_first_node_in_group(AudioDirector.GROUP) as AudioDirector


func audio_screen() -> AudioSettingsScreen:
	return pause_menu().get_node(^"AudioSettings") as AudioSettingsScreen


# --- What was played ------------------------------------------------------------------------------------

## The ids played since index `from` of `sfx`, in order.
func sfx_ids(from: int = 0) -> Array[StringName]:
	var ids: Array[StringName] = []
	for i: int in range(from, sfx.size()):
		ids.append(sfx[i][0])
	return ids


func count(id: StringName, from: int = 0) -> int:
	return sfx_ids(from).count(id)


## The entries of `sfx` for `id` since `from`.
func entries(id: StringName, from: int = 0) -> Array[Array]:
	var found: Array[Array] = []
	for i: int in range(from, sfx.size()):
		if sfx[i][0] == id:
			found.append(sfx[i])
	return found


func wait_sfx(id: StringName, from: int, what: String, limit_ms: int = WAIT_MS) -> bool:
	return await wait_until(func() -> bool: return count(id, from) > 0, what, limit_ms)


## Waits until the fade reaches full gain on `id` (the music settled).
func wait_music(id: StringName, limit_ms: int = 6000) -> bool:
	return await wait_until(func() -> bool:
		return Audio.music_track_now() == id and Audio.music_volume_now() >= 1.0 and not Audio.is_music_fading(),
		"%s at full gain (now %s at %.2f)" % [id, Audio.music_track_now(), Audio.music_volume_now()], limit_ms)


# --- Music invariants over every sampled frame ------------------------------------------------------------

## Every violation of the owner's music rules in `samples` since index `from`: never two tracks audible (the
## track on the player changes only at silence, and the new one starts at 0.0), never a cut (the gain never
## drops faster than the fast fade-out allows, never rises faster than the fast fade-in), at most one
## Music-bus player playing. Empty when all held. The only exception: a track that does not loop reaching the end of
## its file (Audio sent `music_finished` for it in that frame); that is recorded in `natural_ends` instead.
func music_violations(from: int = 0) -> PackedStringArray:
	var found := PackedStringArray()
	natural_ends.clear()
	for i: int in range(maxi(from, 1), samples.size()):
		var was: Array = samples[i - 1]
		var now: Array = samples[i]
		var delta: float = maxf(float(was[4]), float(now[4]))
		var down_budget: float = delta / Audio.MUSIC_FADE_OUT_FAST + EPSILON
		var up_budget: float = delta / Audio.MUSIC_FADE_IN_FAST + EPSILON
		if now[1] != was[1]:
			if float(now[2]) > EPSILON:
				found.append("frame %d: %s replaced %s at gain %.3f (not from silence)" % [now[0], now[1], was[1], now[2]])
			if float(was[2]) > down_budget and _finished_between(was[1], int(was[0]), int(now[0])):
				natural_ends.append([now[0], was[1]])
			elif float(was[2]) > down_budget:
				found.append("frame %d: %s was cut at gain %.3f for %s" % [now[0], was[1], was[2], now[1]])
		else:
			var change: float = float(now[2]) - float(was[2])
			if -change > down_budget:
				found.append("frame %d: %s dropped %.3f in one frame (budget %.3f)" % [now[0], now[1], -change, down_budget])
			if change > up_budget:
				found.append("frame %d: %s rose %.3f in one frame (budget %.3f)" % [now[0], now[1], change, up_budget])
		if int(now[5]) > 1:
			found.append("frame %d: %d Music-bus players playing" % [now[0], now[5]])
	return found


## Every ambience layer gain step since `from` faster than AMBIENCE_FADE allows (a cut or a jump).
func ambience_violations(from: int = 0) -> PackedStringArray:
	var found := PackedStringArray()
	for i: int in range(maxi(from, 1), samples.size()):
		var was: Dictionary = samples[i - 1][6]
		var now: Dictionary = samples[i][6]
		var budget: float = maxf(float(samples[i - 1][4]), float(samples[i][4])) / Audio.AMBIENCE_FADE + EPSILON
		for id: StringName in AudioIds.AMBIENCE_IDS:
			var change: float = absf(float(now.get(id, 0.0)) - float(was.get(id, 0.0)))
			if change > budget:
				found.append("frame %d: %s changed %.3f in one frame (budget %.3f)" % [samples[i][0], id, change, budget])
	return found


## The distinct tracks the player held at a gain above silence, in order, since `from` (what was audible).
func audible_tracks(from: int = 0) -> Array[StringName]:
	var heard: Array[StringName] = []
	for i: int in range(from, samples.size()):
		var id: StringName = samples[i][1]
		if float(samples[i][2]) > EPSILON and (heard.is_empty() or heard.back() != id):
			heard.append(id)
	return heard


# --- Menus --------------------------------------------------------------------------------------------

## One menu press, keyboard or gamepad, then MENU_GAP physics frames.
func menu_press(code: Key, button: JoyButton, pad: bool) -> void:
	if pad:
		await pad_tap_button(button)
	else:
		key(code, true)
		await physics_frames(2)
		key(code, false)
	await physics_frames(MENU_GAP)


func menu_up(pad: bool = false) -> void:
	await menu_press(KEY_W, PAD_UP, pad)


func menu_down(pad: bool = false) -> void:
	await menu_press(KEY_S, PAD_DOWN, pad)


func menu_left(pad: bool = false) -> void:
	await menu_press(KEY_A, PAD_LEFT_BUTTON, pad)


func menu_right(pad: bool = false) -> void:
	await menu_press(KEY_D, PAD_RIGHT_BUTTON, pad)


func menu_accept(pad: bool = false) -> void:
	await menu_press(KEY_E, PAD_A, pad)


## Esc (cancel and pause) or the B button.
func menu_back(pad: bool = false) -> void:
	await menu_press(KEY_ESCAPE, PAD_B, pad)


## Esc or Start: the pause menu opens.
func open_pause(pad: bool = false) -> bool:
	await menu_press(KEY_ESCAPE, PAD_START, pad)
	return pause_menu().is_open() or fail("the pause menu did not open")


## From the open pause menu (on Resume): down twice to Audio, accept. True when the audio screen opened.
func open_audio_from_pause(pad: bool = false) -> bool:
	await menu_down(pad)
	await menu_down(pad)
	await menu_accept(pad)
	return audio_screen().is_open() or fail("Audio did not open the audio settings")


## On the open audio screen: the cursor to row `row` (AudioSettingsScreen.ROWS index) with real presses.
func audio_to_row(row: int, pad: bool = false) -> bool:
	for i: int in 8:
		if audio_screen().get_selected() == row:
			return true
		if audio_screen().get_selected() < row:
			await menu_down(pad)
		else:
			await menu_up(pad)
	return audio_screen().get_selected() == row or fail("the audio screen's cursor is on %d, not %d"
			% [audio_screen().get_selected(), row])


## The AudioServer's view of a bus: [volume_db, muted].
static func bus_state(bus: StringName) -> Array:
	var index: int = AudioServer.get_bus_index(bus)
	return [AudioServer.get_bus_volume_db(index), AudioServer.is_bus_mute(index)]


## Whether the AudioServer bus shows volume `value` (0.0–1.0) and, for Master, Mute `muted`.
static func bus_matches(bus: StringName, value: float, muted: bool = false) -> bool:
	var state: Array = bus_state(bus)
	var db: float = linear_to_db(value) if value > 0.0 else AudioSettings.SILENT_DB
	var want_mute: bool = value <= 0.0 or (bus == AudioIds.MASTER and muted)
	return absf(float(state[0]) - db) < 0.01 and bool(state[1]) == want_mute


# --- Recording ----------------------------------------------------------------------------------------

func _on_sfx_played(id: StringName) -> void:
	sfx.append([id, Engine.get_process_frames(), Engine.get_physics_frames(), Time.get_ticks_msec()])
	if id == AudioIds.ENEMY_WINDUP:
		var shown: Array[String] = []
		for node: Node in tree.get_nodes_in_group(Enemy.GROUP):
			var enemy := node as Enemy
			if enemy != null and enemy.get_telegraph().visible:
				shown.append(String(enemy.name))
		windups_heard.append([Engine.get_physics_frames(), shown])
	elif id == AudioIds.GUARD_SUSPICIOUS or id == AudioIds.GUARD_ALARMED:
		var watched: Guard = tree.get_first_node_in_group(Enemy.GROUP) as Guard
		for node: Node in tree.get_nodes_in_group(Enemy.GROUP):
			if node is Guard:
				watched = node as Guard
		guard_cues.append([id, watched.get_glyph().text if watched != null else "<no guard>"])


func _on_music_changed(id: StringName) -> void:
	music_requests.append([id, Engine.get_process_frames()])


func _finished_between(id: StringName, after: int, until: int) -> bool:
	for entry: Array in music_finished:
		if entry[0] == id and int(entry[1]) >= after and int(entry[1]) <= until:
			return true
	return false


func _on_music_finished(id: StringName) -> void:
	music_finished.append([id, Engine.get_process_frames()])


func _on_ambience_changed(ids: Array[StringName]) -> void:
	ambience_requests.append([ids, Engine.get_process_frames()])


func _on_process_frame() -> void:
	var playing: int = 0
	for node: Node in Audio.find_children("*", "AudioStreamPlayer", true, false):
		if is_instance_valid(node) and not node.is_queued_for_deletion() and (node as AudioStreamPlayer).bus == AudioIds.MUSIC 				and (node as AudioStreamPlayer).playing:
			playing += 1
	var layers: Dictionary = {}
	for id: StringName in AudioIds.AMBIENCE_IDS:
		layers[id] = Audio.ambience_level(id)
	samples.append([Engine.get_process_frames(), Audio.music_track_now(), Audio.music_volume_now(),
			Audio.current_music(), Audio.get_process_delta_time(), playing, layers])


func _on_physics_frame_m12() -> void:
	for node: Node in tree.get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null:
			continue
		var visible: bool = enemy.get_telegraph().visible
		var key_id: int = enemy.get_instance_id()
		if visible and not _telegraph_was.get(key_id, false):
			telegraphs_seen.append([Engine.get_physics_frames(), String(enemy.name)])
		_telegraph_was[key_id] = visible
