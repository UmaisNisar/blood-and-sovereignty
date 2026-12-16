extends SceneTree
## Builds the M12 audio content (M12 plan G2, G3, G6; agent R): one AudioContent (AudioContent.PATH) that
## gives every id in AudioIds (MUSIC_IDS, AMBIENCE_IDS, SFX_IDS) its streams, and a LocationAudioData for each
## location in the location registry. The files, their sources and licences are in assets/ASSET_LICENSES.md;
## the reasons for each choice are in the comments below. Claude chose every file from its source's
## description, instrumentation, tags and duration without listening: the owner judges the sound at M14.
##
## Run, from the project root:
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/content/build_m12_audio.gd
## Step 1 makes sure every music and ambience loop is imported as a loop (`loop=true` for .ogg/.mp3,
## `edit/loop_mode=2` Forward for .wav, in the file's .import) and that the non-looping ones are not. If it
## had to change a .import file it stops (exit 1) and asks for `--import` and this builder again, because the
## streams it would load are the old imports. Step 2 writes AudioContent.PATH (it OVERWRITES it; once edited by
## hand, that file is the source of truth). An output whose text is unchanged keeps its old bytes.
##
## Mix (volume_db): set by reasoning only, so music sits under ambience, and ambience under the key effects
## (the wind-up, hits, guard alerts). Every value needs tuning by ear at M14.

const MUSIC_DIR := "res://assets/audio/music/"
const AMBIENCE_DIR := "res://assets/audio/ambience/"
const SFX_DIR := "res://assets/audio/sfx/"
const PLACEHOLDER_DIR := "res://assets/placeholder/audio/"
## SceneRouter.REGISTRY_PATH (an autoload, which a `-s` script cannot name while it compiles).
const LOCATION_REGISTRY := "res://content/locations/location_registry.tres"
const RPG := SFX_DIR + "kenney_rpg_audio/"
const IMPACT := SFX_DIR + "kenney_impact_sounds/"
const UI := SFX_DIR + "kenney_interface_sounds/"
const SWISH := SFX_DIR + "artisticdude_swishes/"
const VOX := SFX_DIR + "haeldb_male_vocals/"
const MAGIC := SFX_DIR + "rubberduck_rpg_sfx/"
const WHISTLE := SFX_DIR + "dklon_whistles/"
## M14 F4/F9 (agent B): synthesised by tools/audio/make_m14_combat_sounds.gd.
const COMBAT14 := SFX_DIR + "m14_combat/"
## M14 §4C G4 (agent A2): the three abilities' synthesised cues (tools/audio/make_m14_ability_sounds.gd).
const ABILITIES14 := SFX_DIR + "m14_abilities/"
## M14 G8 (agent E): synthesised by tools/audio/make_m14_awareness_sounds.gd.
const AWARE14 := SFX_DIR + "m14_awareness/"

## Music: one composer (Kevin MacLeod) and one palette (piano, cello, low strings, harp, celesta) for one
## identity (owner: "never mix unrelated styles"). Path, volume_db, loop.
const MUSIC := {
	# Piano and cello, "calming, relaxed, uplifting", 56 bpm, "easy love theme": warm and safe for home.
	AudioIds.MUS_HQ: [MUSIC_DIR + "macleod_reawakening.mp3", -18.0, true],
	# Piano with cellos and basses, "relaxed, calming, simple and elegant": gentle piano and strings for the
	# streets, darker-toned than the HQ piece but never ominous.
	AudioIds.MUS_TOWN: [MUSIC_DIR + "macleod_water_lily.mp3", -18.0, true],
	# Satie's Gymnopedie No. 1 (1888, period-true) on solo piano, "pensive restraint": quiet, intimate rooms.
	AudioIds.MUS_INTERIOR: [MUSIC_DIR + "macleod_gymnopedie_no_1.mp3", -18.0, true],
	# Harp, celesta, cellos and deep basses, "dark, eerie, unnerving", acoustic: supernatural places only.
	AudioIds.MUS_UNCANNY: [MUSIC_DIR + "macleod_darkest_child.mp3", -19.0, true],
	# Rapid alternating strings and bassoons, "dark, driving, intense", 1:05 loop: tense and energetic.
	AudioIds.MUS_COMBAT: [MUSIC_DIR + "macleod_constancy_part_one.mp3", -15.0, true],
	# 54 s of quiet, rich solo piano, "relaxed, uplifting": a short resolving piece; it does not loop.
	AudioIds.MUS_DAWN: [MUSIC_DIR + "macleod_resignation.mp3", -16.0, false],
}

## Ambience: field recordings where they exist; one procedural placeholder (the gas lamp). Path, volume_db.
const AMBIENCE := {
	# Work With Sounds: small waves against a fishing boat's hull, a windy harbour (no engines described).
	AudioIds.AMB_HARBOUR: [AMBIENCE_DIR + "wws_small_waves_harbour.ogg", -12.0],
	# Ylmir: rain recorded at a window, released as a loop (45 s, the longest of the four).
	AudioIds.AMB_RAIN: [AMBIENCE_DIR + "ylmir_rain_3.ogg", -14.0],
	# Placeholder: nothing licensed was a plain gas-lamp hiss (the candidates had a turbine or a motor in them).
	AudioIds.AMB_GASLAMP: [PLACEHOLDER_DIR + "amb_gaslamp_placeholder.wav", -20.0],
	# PagDev: "wood burning on fireplace", a 29 s loop.
	AudioIds.AMB_FIRE: [AMBIENCE_DIR + "pagdev_fireplace.wav", -12.0],
	# M14 E9: the owner removed the ticking clock (bart's loop, deleted with its ledger row). Room tone is now Ylmir's
	# rain (recorded at a window) kept far down: rain heard through the walls, a quiet bed for interiors. It never
	# plays together with AMB_RAIN (streets), so the one recording is never doubled.
	AudioIds.AMB_ROOM: [AMBIENCE_DIR + "ylmir_rain_3.ogg", -24.0],
	# JaggedStone: a loopable low wind with water drips; subtle, for supernatural places only.
	AudioIds.AMB_UNCANNY: [AMBIENCE_DIR + "jaggedstone_dungeon_ambient.ogg", -14.0],
}

const PITCH_STEPS := [1.0, 0.97, 1.03]

var _failed: bool = false


func _initialize() -> void:
	var changed := _ensure_loop_imports()
	if _failed:
		quit(1)
		return
	if not changed.is_empty():
		printerr("BUILD_M12_AUDIO: set the loop flag in %d .import file(s): %s. Run --import, then this builder again."
				% [changed.size(), ", ".join(changed)])
		quit(1)
		return
	var content := AudioContent.new()
	content.music = _music()
	content.ambience = _ambience()
	content.sounds = _sounds()
	content.locations = _locations()
	if not _failed:
		_save(content, AudioContent.PATH)
	quit(1 if _failed else 0)


# --- Music and ambience -----------------------------------------------------------------------------------

func _music() -> Array[MusicTrackData]:
	var list: Array[MusicTrackData] = []
	for id: StringName in AudioIds.MUSIC_IDS:
		var entry: Array = MUSIC[id]
		var track := MusicTrackData.new()
		track.id = id
		track.stream = _stream(entry[0], entry[2])
		track.volume_db = entry[1]
		track.loop = entry[2]
		list.append(track)
	return list


func _ambience() -> Array[AmbienceData]:
	var list: Array[AmbienceData] = []
	for id: StringName in AudioIds.AMBIENCE_IDS:
		var entry: Array = AMBIENCE[id]
		var layer := AmbienceData.new()
		layer.id = id
		layer.stream = _stream(entry[0], true)
		layer.volume_db = entry[1]
		list.append(layer)
	return list


# --- Sound effects ----------------------------------------------------------------------------------------

## Kenney's three CC0 packs carry the everyday sounds (one producer, one style); the rest come from a few
## CC0/CC-BY OpenGameArt and Wikimedia Commons sources chosen to sit with them (see ASSET_LICENSES.md).
func _sounds() -> Array[SoundData]:
	return [
		# UI (Kenney Interface Sounds): soft ticks and clicks, never positional.
		_ui(AudioIds.UI_MOVE, [UI + "tick_001.ogg", UI + "tick_002.ogg"], -14.0, 40),
		_ui(AudioIds.UI_CONFIRM, [UI + "select_001.ogg"], -12.0, 60),
		_ui(AudioIds.UI_BACK, [UI + "back_001.ogg"], -12.0, 60),
		_ui(AudioIds.UI_OPEN, [UI + "open_001.ogg"], -12.0, 100),
		# Footsteps (Kenney Impact Sounds): five takes per surface, cycled with small pitch steps.
		_sfx(AudioIds.STEP_STONE, _numbered(IMPACT + "footstep_concrete_%03d.ogg", 5), -14.0, PITCH_STEPS, true, 3, 120),
		_sfx(AudioIds.STEP_WOOD, _numbered(IMPACT + "footstep_wood_%03d.ogg", 5), -14.0, PITCH_STEPS, true, 3, 120),
		# World interaction (Kenney RPG Audio): a door opening, a metal latch, turning pages, a leather pouch,
		# a book closing (the save), a hammer on wood (a facility built in the HQ).
		_sfx(AudioIds.DOOR, [RPG + "doorOpen_1.ogg", RPG + "doorOpen_2.ogg"], -8.0, [], true, 2, 200),
		_sfx(AudioIds.INTERACT, [RPG + "metalClick.ogg"], -10.0, [1.0, 1.05], true, 2, 100),
		_sfx(AudioIds.INSPECT, [RPG + "bookFlip1.ogg", RPG + "bookFlip2.ogg", RPG + "bookFlip3.ogg"], -10.0, [], true, 2, 150),
		_sfx(AudioIds.PICKUP, [RPG + "handleSmallLeather.ogg", RPG + "handleSmallLeather2.ogg"], -8.0, [], true, 2, 100),
		_sfx(AudioIds.SAVE, [RPG + "bookClose.ogg"], -8.0, [], false, 1, 300),
		_sfx(AudioIds.BUILD, [IMPACT + "impactWood_heavy_000.ogg", IMPACT + "impactWood_heavy_001.ogg"], -6.0, [], false, 1, 200),
		# Melee (M14 F9, the claw attack): synthesised claw rakes, an air rush with three quick tears, one per claw
		# (three light takes, two heavy ones, lower and with a body thump); Kenney punches for the impacts. They
		# replace artisticdude's weapon swishes (swish-2, 3, 7, 9, 10, 12 are no longer played).
		_sfx(AudioIds.SWING_LIGHT, [COMBAT14 + "claw_light_0.wav", COMBAT14 + "claw_light_1.wav", COMBAT14 + "claw_light_2.wav"], -8.0, [1.0, 1.05], true, 3, 60),
		_sfx(AudioIds.SWING_HEAVY, [COMBAT14 + "claw_heavy_0.wav", COMBAT14 + "claw_heavy_1.wav"], -6.0, [1.0, 0.95], true, 3, 80),
		_sfx(AudioIds.HIT, _numbered(IMPACT + "impactPunch_medium_%03d.ogg", 3), -4.0, PITCH_STEPS, true, 4, 40),
		_sfx(AudioIds.PLAYER_HURT, _numbered(IMPACT + "impactPunch_heavy_%03d.ogg", 2), -4.0, [], false, 2, 120),
		# Adrian's voice is HaelDB's first vocalist throughout (effort, hurt, death): one voice for one man.
		_sfx(AudioIds.PLAYER_DEATH, [VOX + "1yell3.wav"], -4.0, [], false, 1, 1000),
		# Enemies: HaelDB's third vocalist, so they never sound like Adrian.
		_sfx(AudioIds.ENEMY_HURT, [VOX + "3grunt1.wav", VOX + "3grunt3.wav", VOX + "3grunt5.wav"], -6.0, PITCH_STEPS, true, 3, 80),
		_sfx(AudioIds.ENEMY_DEATH, [VOX + "3yell2.wav", VOX + "3yell12.wav"], -6.0, [], true, 2, 150),
		# The wind-up (owner: distinct from every other sound, readable): a blade drawn from its sheath, a
		# bright metallic scrape that no other id uses, loud in the mix. The wind-up is also visible (M8).
		_sfx(AudioIds.ENEMY_WINDUP, [RPG + "drawKnife1.ogg", RPG + "drawKnife2.ogg", RPG + "drawKnife3.ogg"], -2.0, [], true, 4, 0),
		# Guards: a short whistle when something catches their attention; a struck bell for the alarm.
		_sfx(AudioIds.GUARD_SUSPICIOUS, [WHISTLE + "whistle_1.wav", WHISTLE + "whistle_2.wav"], -6.0, [], true, 2, 400),
		_sfx(AudioIds.GUARD_ALARMED, [IMPACT + "impactBell_heavy_000.ogg", IMPACT + "impactBell_heavy_001.ogg"], -4.0, [], true, 2, 400),
		# M14 G8 (agent E): a guard setting off to look (a low "hm?", quieter than the whistle), and a guard's police
		# whistle calling his comrades to a body (two blasts; louder, it carries). Both synthesised.
		_sfx(AudioIds.GUARD_INVESTIGATE, [AWARE14 + "guard_investigate.wav"], -9.0, [1.0, 0.95], true, 2, 400),
		_sfx(AudioIds.GUARD_CALL, [AWARE14 + "guard_call.wav"], -6.0, [], true, 1, 800),
		# M14 §4D H6 (agent E): the stagger's impact, a thump and a stumble (synthesised), over the hit and the grunt.
		_sfx(AudioIds.ENEMY_STAGGER, [AWARE14 + "enemy_stagger.wav"], -4.0, [1.0, 0.94], true, 2, 150),
		# M14 §4G F1 (agent F1; tools/audio/make_m14_combat_sounds.gd, synthesised, candidates): a heavy, staggering or
		# killing hit's impact instead of the light punch; a killed body landing; an enemy's strike leaving the
		# wind-up; a feed torn off; a blow through the Veil's mist. Each has its visual (ImpactBurst, the slash).
		_sfx(AudioIds.HIT_HEAVY, [COMBAT14 + "hit_heavy.wav"], -4.0, PITCH_STEPS, true, 3, 60),
		_sfx(AudioIds.ENEMY_FALL, [COMBAT14 + "enemy_fall.wav"], -5.0, [1.0, 0.95], true, 2, 150),
		_sfx(AudioIds.ENEMY_STRIKE, [COMBAT14 + "enemy_strike.wav"], -7.0, [1.0, 1.04], true, 3, 80),
		_sfx(AudioIds.FEED_BREAK, [COMBAT14 + "feed_break.wav"], -6.0, [], true, 1, 200),
		_sfx(AudioIds.VEIL_EVADE, [COMBAT14 + "veil_evade.wav"], -7.0, [], true, 1, 150),
		# Vampire abilities: Ogrebane's teleport for the shadow step, bart's heartbeat for the senses (on: the beat;
		# off: the same beat slower and quieter) and a fast heartbeat for feeding (blood, without gore: the owner's
		# cozy-not-grim direction). (M14 §4C G2: Blood Bolt and its cast and impact rows are gone.)
		# M14 E1: Blood Veil replaces the dash and Shadow Step. It keeps Shadow Step's sound (Ogrebane's teleport,
		# a magical rush that reads as dissolving into mist); the dash's low swishes (swish-4, swish-6) are no longer
		# played. One cue per veil.
		# M14 §4C G4: the Veil's cue is now synthesised for the mist (veil_flow: the dissolve's hiss, the flow, the
		# reform's thump, 0.42 s for the 0.3 s travel), and Senses' activation is its own pulse (senses_pulse: an
		# inhale, a deep thrum with a heartbeat, a faint shimmer) in step with the SensesPulse ripple. Off is unchanged.
		_sfx(AudioIds.BLOOD_VEIL, [ABILITIES14 + "veil_flow.wav"], -6.0, [], true, 1, 200),
		_sfx(AudioIds.SENSES_ON, [ABILITIES14 + "senses_pulse.wav"], -8.0, [], false, 1, 300),
		_sfx(AudioIds.SENSES_OFF, [SFX_DIR + "bart_heartbeat_slow_reverb.wav"], -11.0, [0.8], false, 1, 300),
		# M14 §4D H5 (agent A2): feeding is four cues, each on the frame its moment shows, so a hit that breaks the
		# drink also silences what would have followed (tools/audio/make_m14_feed_sounds.gd: synthesis layered with
		# bart's heartbeats, Ogrebane's spell and artisticdude's swish, all CC0 and already here). The seize at the
		# press; the bite 0.08 s later; a gulp at 0.30, 0.52 and 0.74 s (two takes in turn, two voices so their tails
		# overlap); the restoration as the drink ends at 0.85 s and the release begins.
		_sfx(AudioIds.FEED, [ABILITIES14 + "feed_seize.wav"], -6.0, [], true, 1, 500),
		_sfx(AudioIds.FEED_BITE, [ABILITIES14 + "feed_bite.wav"], -5.0, [], true, 1, 500),
		_sfx(AudioIds.FEED_GULP, [ABILITIES14 + "feed_gulp_0.wav", ABILITIES14 + "feed_gulp_1.wav"], -8.0, [], true, 2,
				150),
		_sfx(AudioIds.FEED_RESTORE, [ABILITIES14 + "feed_restore.wav"], -6.0, [], true, 1, 500),
		# Non-verbal vocalisations (Q-25), Adrian's voice: short efforts and two hurt sounds.
		_sfx(AudioIds.VOX_EFFORT, [VOX + "1yell1.wav", VOX + "1yell9.wav", VOX + "1yell15.wav"], -10.0, [], true, 1, 250),
		_sfx(AudioIds.VOX_HURT, [VOX + "1yell4.wav", VOX + "1yell5.wav"], -6.0, [], true, 1, 250),
		# Night cues (never positional): an 18th-century tower clock striking as Adrian leaves the HQ at dusk;
		# a ship's bell, the harbour's time signal, for first light; an orchestral two-note hit from Danse
		# Macabre (Saint-Saens, 1874; arranged and performed by Kevin MacLeod, like the music) for the forced retreat.
		_sfx(AudioIds.NIGHT_BEGIN, [SFX_DIR + "wws_quarter_hour_tower_clock.ogg"], -8.0, [], false, 1, 2000),
		_sfx(AudioIds.FIRST_LIGHT, [SFX_DIR + "wws_ship_sodek_ships_bell.ogg"], -6.0, [], false, 1, 2000),
		_sfx(AudioIds.FORCED_RETREAT, [SFX_DIR + "macleod_danse_macabre_big_hit_1.mp3"], -6.0, [], false, 1, 2000),
		# M14 E9, the dialogue's typing tick: Kenney Interface Sounds' three darkest short clicks (about 10 ms; the
		# lowest high-frequency energy of the pack's clicks and ticks, measured), not the brighter ticks UI_MOVE
		# uses. Quiet, never positional; three clicks and two pitches give six turns before a repeat. TypingTicks
		# spaces them (one per three letters, 60 ms apart); the 50 ms interval here is only a backstop.
		_sfx(AudioIds.TEXT_TICK, [UI + "click_005.ogg", UI + "click_002.ogg", UI + "click_003.ogg"], -22.0,
				[1.0, 0.94], false, 2, 50),
		# M14 §4A, Adrian's abilities (§4C G2: the Frenzy, Grasp and Bolt-interrupt rows are gone with those abilities).
		# A refused press (cooling down, nothing to act on): Kenney Interface's error_008, short (0.14 s)
		# and low (the darkest of its short error sounds, measured), quiet, one voice, at most one each 450 ms.
		_sfx(AudioIds.ABILITY_REFUSED, [UI + "error_008.ogg"], -16.0, [], false, 1, 450),
	]


func _ui(id: StringName, paths: Array, volume_db: float, min_interval_ms: int) -> SoundData:
	return _sfx(id, paths, volume_db, [], false, 2, min_interval_ms)


func _sfx(id: StringName, paths: Array, volume_db: float, pitch_steps: Array, positional: bool, max_voices: int,
		min_interval_ms: int) -> SoundData:
	var sound := SoundData.new()
	sound.id = id
	var streams: Array[AudioStream] = []
	for path: String in paths:
		streams.append(_stream(path, false))
	sound.streams = streams
	sound.bus = AudioIds.SFX
	sound.volume_db = volume_db
	sound.pitch_steps = PackedFloat32Array(pitch_steps)
	sound.positional = positional
	sound.max_voices = max_voices
	sound.min_interval_ms = min_interval_ms
	return sound


func _numbered(pattern: String, count: int) -> Array:
	var paths := []
	for i: int in count:
		paths.append(pattern % i)
	return paths


# --- Locations (G3) ---------------------------------------------------------------------------------------

## The demo has no supernatural place, so nothing uses `uncanny` (its music and ambience exist for later
## places). The arena (a closed courtyard with two brawlers) and the corridor (a quay alley with a patrolling
## guard) are danger places, but ordinary streets of Gravenholm: they stay `town` and calm (owner: no constant
## ominous drones in ordinary places) until enemies engage, when the director switches to mus_combat.
func _locations() -> Array[LocationAudioData]:
	var registry := load(LOCATION_REGISTRY) as LocationRegistry
	if registry == null:
		_fail("cannot load the location registry %s" % LOCATION_REGISTRY)
		return []
	var profiles := {
		# The HQ: home, warm and safe: its fireplace (heard only while it is visible: the AudioDirector) and the rain
		# through the walls, wooden floors. M14: no clock.
		&"loc_demo_hq": [AudioIds.MOOD_HOME, AudioIds.MUS_HQ, [AudioIds.AMB_FIRE, AudioIds.AMB_ROOM], AudioIds.SURFACE_WOOD],
		# The street: rain (its notebook clue is "swollen with rain") under the gas lamps, cobbles.
		&"loc_demo_street": [AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN, [AudioIds.AMB_RAIN, AudioIds.AMB_GASLAMP], AudioIds.SURFACE_STONE],
		# The yard: the Lamplighter's lamps and the Ferryman's harbour nearby.
		&"loc_demo_yard": [AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN, [AudioIds.AMB_HARBOUR, AudioIds.AMB_GASLAMP], AudioIds.SURFACE_STONE],
		# The study: an intimate room lit by a candelabra, wooden boards. M14: no clock, and no fire (none is visible).
		&"loc_demo_study": [AudioIds.MOOD_INTERIOR, AudioIds.MUS_INTERIOR, [AudioIds.AMB_ROOM], AudioIds.SURFACE_WOOD],
		# The arena: a closed stone courtyard in the rain; ordinary, so `town` (see above).
		&"loc_demo_arena": [AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN, [AudioIds.AMB_RAIN, AudioIds.AMB_GASLAMP], AudioIds.SURFACE_STONE],
		# The corridor: a quay alley by the water; ordinary, so `town` (see above).
		&"loc_demo_corridor": [AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN, [AudioIds.AMB_HARBOUR], AudioIds.SURFACE_STONE],
		# M13 (plan H4): the Lowtown quay, an inviting canal street at night: the harbour, rain on the cobbles and the
		# gas lamps, the street music; its guards' fight switches to combat as anywhere.
		&"loc_slice_docks": [AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN,
				[AudioIds.AMB_HARBOUR, AudioIds.AMB_RAIN, AudioIds.AMB_GASLAMP], AudioIds.SURFACE_STONE],
		# M13: the Sable warehouse, an ordinary building (no drone): room tone (M14: no clock), the canal heard through
		# the walls, plank floors.
		&"loc_slice_warehouse": [AudioIds.MOOD_INTERIOR, AudioIds.MUS_INTERIOR,
				[AudioIds.AMB_ROOM, AudioIds.AMB_HARBOUR], AudioIds.SURFACE_WOOD],
	}
	var list: Array[LocationAudioData] = []
	var ids: Array = registry.scenes.keys()
	ids.sort()
	for location_id: StringName in ids:
		if not profiles.has(location_id):
			_fail("location '%s' is in the registry but has no audio profile here" % location_id)
			continue
		var entry: Array = profiles[location_id]
		var profile := LocationAudioData.new()
		profile.location_id = location_id
		profile.mood = entry[0]
		profile.music = entry[1]
		var ambience: Array[StringName] = []
		ambience.assign(entry[2])
		profile.ambience = ambience
		profile.surface = entry[3]
		list.append(profile)
	return list


# --- Streams and import flags -----------------------------------------------------------------------------

## Loads `path` and checks it loops exactly when `loop` says (the import flag set in step 1).
func _stream(path: String, loop: bool) -> AudioStream:
	var stream := load(path) as AudioStream
	if stream == null:
		_fail("cannot load the stream %s" % path)
		return null
	if loop and not stream_loops(stream):
		_fail("%s should loop but its import does not; run --import" % path)
	return stream


## Whether an imported stream loops by itself.
static func stream_loops(stream: AudioStream) -> bool:
	if stream is AudioStreamWAV:
		return (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
	if stream is AudioStreamOggVorbis:
		return (stream as AudioStreamOggVorbis).loop
	if stream is AudioStreamMP3:
		return (stream as AudioStreamMP3).loop
	return false


## Step 1: every music and ambience file's .import loops exactly as the tables say. Returns the files whose
## .import it changed.
func _ensure_loop_imports() -> PackedStringArray:
	var wanted := {}
	for id: StringName in MUSIC:
		wanted[MUSIC[id][0]] = MUSIC[id][2]
	for id: StringName in AMBIENCE:
		wanted[AMBIENCE[id][0]] = true
	var changed := PackedStringArray()
	for path: String in wanted:
		var import_path: String = path + ".import"
		if not FileAccess.file_exists(import_path):
			_fail("%s has no .import file; run --import first" % path)
			continue
		var text := FileAccess.get_file_as_string(import_path)
		var updated := _with_loop(text, path.get_extension(), wanted[path])
		if updated != text:
			var file := FileAccess.open(import_path, FileAccess.WRITE)
			file.store_string(updated)
			file.close()
			changed.append(path)
	return changed


static func _with_loop(text: String, extension: String, loop: bool) -> String:
	if extension == "wav":
		var regex := RegEx.create_from_string("(?m)^edit/loop_mode=\\d+$")
		return regex.sub(text, "edit/loop_mode=%d" % (2 if loop else 1))
	var flag := RegEx.create_from_string("(?m)^loop=(true|false)$")
	return flag.sub(text, "loop=%s" % ("true" if loop else "false"))


# --- Saving -----------------------------------------------------------------------------------------------

func _fail(message: String) -> void:
	printerr("BUILD_M12_AUDIO: " + message)
	_failed = true


func _save(resource: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var old: PackedByteArray = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		_fail("save %s: %s" % [path, error_string(err)])
	elif not old.is_empty() and _without_ids(old) == _without_ids(FileAccess.get_file_as_bytes(path)):
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(old)
		file.close()
		print("unchanged ", path)
	else:
		print("saved ", path)


## Sub-resource ids and the file's uid are generated per save; the content is everything else.
func _without_ids(bytes: PackedByteArray) -> String:
	var ids := RegEx.create_from_string("(uid=\"uid://[a-z0-9]+\"|\"Resource_[A-Za-z0-9]+\"|\"[0-9]+_[a-z0-9]+\")")
	return ids.sub(bytes.get_string_from_utf8(), "", true)
