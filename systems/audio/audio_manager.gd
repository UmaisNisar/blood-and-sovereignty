extends Node
## The `Audio` autoload (M12 plan G1): buses, music, ambience, sound effects, ducking and the per-machine
## audio settings. It plays ids from AudioContent and knows nothing about gameplay: the AudioDirector (in
## Main) decides what plays when. Contract (lead); implemented by agent P.
##
## - **Music:** one track at a time, on one player (MusicFader). A change fades the current track out
##   completely, then fades the new one in: two tracks are never audible together (owner, M12). Asking for
##   the playing or the waiting track does nothing. A track that does not loop (the dawn sting) fades out over
##   its last MUSIC_FADE_OUT seconds (all of it, if shorter), so it is silent when it ends whatever the
##   recording does; then it clears `current_music()` and sends `music_finished`; the director decides what
##   follows. An id
##   without content is still the requested track (it plays as silence) and is reported once.
## - **Ambience:** a set of loops for the location, one player each (AmbienceMixer); a change fades the layers
##   no longer wanted out and the new ones in (layers may overlap); unchanged layers continue untouched.
## - **Sound effects:** pooled players (SfxPool); positional when the sound and the caller allow it. Round
##   robin over a sound's streams and pitch steps (no randomness). `max_voices` and `min_interval_ms` are
##   respected. An unknown id plays nothing and is reported once. `sfx_played` only for sounds that started.
## - **Ducking:** while ducked (dialogue, menus), Music and Ambience play DUCK_DB quieter, sliding over
##   DUCK_FADE seconds; effects don't.
## - **Pause:** this node is PROCESS_MODE_ALWAYS, so music, ambience, ducking and non-positional effects (UI)
##   go on while the tree is paused (menus); positional effects pause with the world (SfxPool).
## - **Settings:** four bus volumes (0.0–1.0), mute and (M14) "Text sounds" (AudioSettings; while it is off,
##   `play_sfx(AudioIds.TEXT_TICK)` plays nothing), applied to the AudioServer buses at
##   once (0.0 mutes the bus; mute mutes Master). Saved in a ConfigFile at `settings_path`, separate from game
##   saves. Nothing is read or written until `load_settings()` / `save_settings()` is called, and
##   `settings_path` is empty by default: the real game's Main sets it to AudioSettings.DEFAULT_PATH; tests set
##   their own under `user://test_settings/` (never the real file).
## - **Tests and QA:** every request is recorded (`current_music()`, `current_ambience()`, the signals), so
##   behaviour is checkable headless, where the dummy audio driver makes no sound. Time moves only through
##   `advance(delta)` (called from `_process`); tests turn processing off and step it themselves. Read-only
##   hooks: `music_track_now()`, `music_volume_now()`, `is_music_fading()`, `ambience_level()`,
##   `ambience_player()`, `duck_db_now()`, `active_voices()`, `sfx_voice_players()`, `problems()`.

signal music_changed(id: StringName)
## A track that does not loop reached its end (silence follows). Added by P.
signal music_finished(id: StringName)
signal ambience_changed(ids: Array[StringName])
signal sfx_played(id: StringName)
signal settings_changed

## Seconds. Proposed values; a change of track never overlaps (out, then in).
const MUSIC_FADE_OUT := 1.2
const MUSIC_FADE_IN := 1.8
## Entering combat fades faster, but never cuts.
const MUSIC_FADE_OUT_FAST := 0.4
const MUSIC_FADE_IN_FAST := 0.6
const AMBIENCE_FADE := 1.5
## How much quieter Music and Ambience play while ducked.
const DUCK_DB := -8.0
## Seconds to slide into and out of the duck.
const DUCK_FADE := 0.3
## On leaving the tree with sounds playing, wait this many AudioServer mix steps (at most RELEASE_WAIT_MSEC) so
## it can retire the stopped playbacks before the engine shuts it down.
const RELEASE_MIX_STEPS := 2
const RELEASE_WAIT_MSEC := 250
## The quietest a Music or Ambience player is set to (and a bus at volume 0.0).
const SILENT_DB := AmbienceMixer.SILENT_DB

var content: AudioContent = null
## Empty: settings are neither read nor written.
var settings_path: String = ""

var _settings: AudioSettings = AudioSettings.new()
var _fader: MusicFader = MusicFader.new()
var _music_player: AudioStreamPlayer = null
## The track whose stream is on the music player (a new id restarts it, even if two ids share a stream).
var _music_on: StringName = &""
var _music_elapsed: float = 0.0
var _ambience_ids: Array[StringName] = []
var _ambience: AmbienceMixer = null
var _ducked: bool = false
var _duck_level: float = 0.0
var _sfx: SfxPool = null
var _problems: Dictionary[String, bool] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if content == null and ResourceLoader.exists(AudioContent.PATH):
		content = load(AudioContent.PATH) as AudioContent
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "Music"
	_music_player.bus = AudioIds.MUSIC
	_music_player.finished.connect(_on_music_player_finished)
	add_child(_music_player)
	_ambience = AmbienceMixer.new()
	_ambience.name = "Ambience"
	_ambience.fade_seconds = AMBIENCE_FADE
	add_child(_ambience)
	_sfx = SfxPool.new()
	_sfx.name = "Sfx"
	add_child(_sfx)
	_apply_all_buses()


## Quitting while sounds play leaked their streams and playbacks ("ObjectDB instances were leaked", "resources
## still in use" at exit; M12 exit-leak check): the AudioServer retires a stopped playback on its mixing
## thread a mix step or two later, and when the engine shut down first it never did. So on leaving the tree
## (the game quitting, or a test freeing its Audio node) every player stops and drops its stream, and, if any
## was playing, this waits RELEASE_MIX_STEPS mix steps (at most RELEASE_WAIT_MSEC).
func _exit_tree() -> void:
	if not _stop_all_players():
		return
	var deadline := Time.get_ticks_msec() + RELEASE_WAIT_MSEC
	var mixes := 0
	var since := AudioServer.get_time_since_last_mix()
	while mixes < RELEASE_MIX_STEPS and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
		var now := AudioServer.get_time_since_last_mix()
		if now < since:
			mixes += 1
		since = now


func _process(delta: float) -> void:
	advance(delta)


## Moves fades, ducking and effect voices on by `delta` seconds (called every frame; tests call it directly).
func advance(delta: float) -> void:
	var duck_target := 1.0 if _ducked else 0.0
	_duck_level = move_toward(_duck_level, duck_target, delta / DUCK_FADE)
	_music_elapsed += delta
	_fader.step(delta)
	_sync_music()
	var track := _track(_fader.loaded)
	if track != null and not track.loop and track.stream != null and track.stream.get_length() > 0.0 \
			and _music_elapsed >= track.stream.get_length():
		_end_music()
	if _ambience != null:
		_ambience.advance(delta, duck_db_now())
	if _sfx != null:
		_sfx.advance(delta, is_inside_tree() and get_tree().paused)


func play_music(id: StringName, fast: bool = false) -> void:
	var out_seconds := MUSIC_FADE_OUT_FAST if fast else MUSIC_FADE_OUT
	var in_seconds := MUSIC_FADE_IN_FAST if fast else MUSIC_FADE_IN
	if not _fader.request(id, out_seconds, in_seconds):
		return
	if id != &"" and _track(id) == null:
		_report("music id %s has no track" % id)
	_sync_music()
	music_changed.emit(id)


func stop_music(fast: bool = false) -> void:
	play_music(&"", fast)


## The music id requested last (playing or fading in); &"" for none.
func current_music() -> StringName:
	return _fader.target


func set_ambience(ids: Array[StringName]) -> void:
	var wanted: Array[StringName] = []
	for id: StringName in ids:
		if not wanted.has(id):
			wanted.append(id)
	if wanted == _ambience_ids:
		return
	_ambience_ids = wanted
	if _ambience != null:
		for id: StringName in _ambience.set_wanted(wanted, content):
			_report("ambience id %s has no stream" % id)
	ambience_changed.emit(wanted.duplicate())


func current_ambience() -> Array[StringName]:
	return _ambience_ids.duplicate()


## Plays sound `id`; at `position` (world coordinates) when given and the sound is positional.
func play_sfx(id: StringName, position: Variant = null) -> void:
	if content == null or _sfx == null:
		return
	if id == AudioIds.TEXT_TICK and not _settings.text_sounds:
		return
	var data := content.find_sound(id)
	if data == null or data.streams.is_empty():
		_report("sound id %s has no streams" % id)
		return
	var bus := data.bus
	if AudioServer.get_bus_index(bus) < 0:
		_report("sound id %s uses unknown bus %s; SFX used" % [id, bus], false)
		bus = AudioIds.SFX
	if _sfx.play(data, position, bus):
		sfx_played.emit(id)


func set_ducked(ducked: bool) -> void:
	_ducked = ducked


func is_ducked() -> bool:
	return _ducked


## 0.0–1.0, for one of AudioIds.BUSES.
func set_volume(bus: StringName, value: float) -> void:
	var before := _settings.get_volume(bus)
	if not _settings.set_volume(bus, value):
		_report("unknown bus %s" % bus, false)
		return
	_apply_bus(bus)
	if _settings.get_volume(bus) != before:
		settings_changed.emit()


func get_volume(bus: StringName) -> float:
	return _settings.get_volume(bus)


func set_muted(muted: bool) -> void:
	if _settings.muted == muted:
		return
	_settings.muted = muted
	_apply_bus(AudioIds.MASTER)
	settings_changed.emit()


func is_muted() -> bool:
	return _settings.muted


## The "Text sounds" switch (M14 E9): dialogue typing ticks.
func set_text_sounds(on: bool) -> void:
	if _settings.text_sounds == on:
		return
	_settings.text_sounds = on
	settings_changed.emit()


func text_sounds_enabled() -> bool:
	return _settings.text_sounds


## Reads `settings_path` (missing or damaged: defaults, reported) and applies it. ERR_UNCONFIGURED, touching
## nothing, when `settings_path` is empty.
func load_settings() -> Error:
	if settings_path.is_empty():
		return ERR_UNCONFIGURED
	var error := _settings.load_from(settings_path)
	if error == ERR_FILE_NOT_FOUND:
		print("Audio: %s" % _settings.problem)
	elif not _settings.problem.is_empty():
		push_warning("Audio: %s" % _settings.problem)
	_apply_all_buses()
	settings_changed.emit()
	return error


## Writes the current volumes and mute to `settings_path`. ERR_UNCONFIGURED when it is empty.
func save_settings() -> Error:
	if settings_path.is_empty():
		return ERR_UNCONFIGURED
	var result := _settings.save_to(settings_path)
	if result != OK:
		push_warning("Audio.save_settings(): could not write %s (%s); the change lasts until the game closes."
				% [settings_path, error_string(result)])
	return result


## Why the last load_settings() fell back to defaults; empty when it read cleanly.
func settings_problem() -> String:
	return _settings.problem


# --- Read-only hooks for tests, QA and the debug menu ---

## The track on the music player (it may be fading); &"" for none.
func music_track_now() -> StringName:
	return _fader.loaded


## The music's gain on the player, 0.0–1.0: the change fade and, for a track that does not loop, its end
## fade (before the track's volume_db, ducking and the bus).
func music_volume_now() -> float:
	return minf(_fader.level, _end_gain())


func is_music_fading() -> bool:
	return _fader.is_fading() or _end_gain() < 1.0


## An ambience layer's fade gain, 0.0–1.0; 0.0 when it has no player (never started or faded out).
func ambience_level(id: StringName) -> float:
	return _ambience.level(id) if _ambience != null else 0.0


func ambience_player(id: StringName) -> AudioStreamPlayer:
	return _ambience.player(id) if _ambience != null else null


## The dB currently taken off Music and Ambience by ducking (0.0 to DUCK_DB).
func duck_db_now() -> float:
	return DUCK_DB * _duck_level


func active_voices(id: StringName) -> int:
	return _sfx.active_voices(id) if _sfx != null else 0


func sfx_voice_players(id: StringName) -> Array[Node]:
	return _sfx.voice_players(id) if _sfx != null else ([] as Array[Node])


## Every distinct problem reported so far (unknown ids, missing buses), each once.
func problems() -> PackedStringArray:
	return PackedStringArray(_problems.keys())


func _track(id: StringName) -> MusicTrackData:
	return content.find_music(id) if content != null and id != &"" else null


## Puts the fader's track and gain on the player; a new track restarts from the beginning.
func _sync_music() -> void:
	if _music_player == null:
		return
	var track := _track(_fader.loaded)
	if _music_on != _fader.loaded:
		_music_on = _fader.loaded
		_music_player.stop()
		_music_player.stream = track.stream if track != null else null
		_music_elapsed = 0.0
		if _music_player.stream != null:
			_music_player.play()
	var base_db := track.volume_db if track != null else 0.0
	_music_player.volume_db = AmbienceMixer.player_db(base_db, music_volume_now(), duck_db_now())


## 1.0, except over the last MUSIC_FADE_OUT seconds of a track that does not loop, where it falls to 0.0 at
## the track's end (a track shorter than the fade starts below 1.0 and falls at the same rate).
func _end_gain() -> float:
	var track := _track(_music_on)
	if track == null or track.loop or track.stream == null or track.stream.get_length() <= 0.0:
		return 1.0
	return clampf((track.stream.get_length() - _music_elapsed) / MUSIC_FADE_OUT, 0.0, 1.0)


func _end_music() -> void:
	var was_target := _fader.target == _fader.loaded
	var ended := _fader.track_ended()
	_sync_music()
	if ended != &"" and was_target:
		music_finished.emit(ended)


## Stops every player under this node and clears its stream. True if any of them had a playback.
func _stop_all_players() -> bool:
	var any_playing := false
	for node: Node in find_children("*", "", true, false):
		if not (node is AudioStreamPlayer or node is AudioStreamPlayer2D):
			continue
		any_playing = any_playing or bool(node.call(&"has_stream_playback"))
		node.call(&"stop")
		node.set(&"stream", null)
	return any_playing


func _apply_all_buses() -> void:
	for bus: StringName in AudioIds.BUSES:
		_apply_bus(bus)


func _apply_bus(bus: StringName) -> void:
	if not _settings.apply_bus(bus):
		_report("bus %s is missing from the bus layout" % bus, false)


## Reports a problem once. Content problems stay quiet while there is no AudioContent (before it exists).
func _report(problem: String, needs_content: bool = true) -> void:
	if (needs_content and content == null) or _problems.has(problem):
		return
	_problems[problem] = true
	push_warning("Audio: %s" % problem)


func _on_music_player_finished() -> void:
	var track := _track(_fader.loaded)
	if track != null and track.loop:
		_music_player.play()
	elif track != null:
		_end_music()
