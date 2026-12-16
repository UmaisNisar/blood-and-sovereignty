extends GdUnitTestSuite
## The audio lint (tests/m12/content_audio_lint.gd) catches planted problems: each test builds content (and,
## for the ledger and credits rules, a small project in a temp folder under user://) with one of each
## problem and expects every one in the report. Real streams are only loaded, never changed (they are
## shared, cached resources); fake files are fresh in-memory streams given a unique path.

const Lint := preload("res://tests/m12/content_audio_lint.gd")
const LOOPING_MP3 := "res://assets/audio/music/macleod_water_lily.mp3"
const ONE_SHOT_MP3 := "res://assets/audio/music/macleod_resignation.mp3"
const LOOPING_OGG := "res://assets/audio/ambience/ylmir_rain_3.ogg"
const SHORT_OGG := "res://assets/audio/sfx/kenney_interface_sounds/tick_001.ogg"
const WINDUP_OGG := "res://assets/audio/sfx/kenney_rpg_audio/drawKnife1.ogg"
const LICENCE_HEADER := "| Path (file or folder) | Method | Source (URL or tool) | Author | Licence or terms | Verified (date, archived proof) | Attribution text required | Modifications | Status | Added (date) |\n|---|---|---|---|---|---|---|---|---|---|\n"
const PROVENANCE_HEADER := "| Asset id and path | Method | Tool or code (and who wrote the code) | Created (date) | Prompt and settings, or code reference | Reference inputs (own approved images only) | Manual modifications (what, by whom, time) | Steam classification | Final approval (owner, date) or \"not approved\" |\n|---|---|---|---|---|---|---|---|---|\n"

var _root: String


func before_test() -> void:
	_root = create_temp_dir("m12_content_audio_lint")


func after_test() -> void:
	GdUnitFileAccess.delete_directory(_root)


# --- Ids, streams, the wind-up ----------------------------------------------------------------------------

func test_the_lint_reports_every_planted_id_problem() -> void:
	var content := _complete_content()
	content.music.remove_at(0)  # mus_hq has no content
	content.music.append(_music(&"mus_waltz", LOOPING_MP3, true))
	content.ambience.append(_ambience(AudioIds.AMB_RAIN, LOOPING_OGG))
	content.sounds.append(null)
	_expect(_lint(content).check_ids(), [
		"music 'mus_hq': has no content",
		"music 'mus_waltz': is not an AudioIds id",
		"ambience 'amb_rain': is listed more than once",
		"sound: an empty slot",
	])


func test_the_lint_reports_every_planted_stream_problem() -> void:
	var content := _complete_content()
	content.music[0] = _music(AudioIds.MUS_HQ, ONE_SHOT_MP3, true)  # imported without a loop
	var town := _music(AudioIds.MUS_TOWN, LOOPING_MP3, true)
	town.loop = false
	content.music[1] = town
	content.music[5] = _music(AudioIds.MUS_DAWN, ONE_SHOT_MP3, true)  # the dawn piece set to loop
	content.music[2].stream = null
	content.ambience[0] = _ambience(AudioIds.AMB_HARBOUR, ONE_SHOT_MP3)
	content.ambience[1].stream = _fake("res://assets/audio/ambience/lint_test_missing.ogg")
	content.ambience[2].stream = AudioStreamWAV.new()
	var empty := content.find_sound(AudioIds.DOOR)
	empty.streams = []
	var odd := content.find_sound(AudioIds.HIT)
	odd.bus = AudioIds.MUSIC
	odd.max_voices = 0
	odd.min_interval_ms = -5
	odd.pitch_steps = PackedFloat32Array([1.0, 0.0])
	content.find_sound(AudioIds.UI_CONFIRM).positional = true
	_expect(_lint(content).check_streams(), [
		"music 'mus_hq': must loop (MusicTrackData.loop true, imported stream loops false)",
		"music 'mus_town': must loop (MusicTrackData.loop false, imported stream loops true)",
		"music 'mus_dawn': must not loop",
		"music 'mus_interior': has no stream",
		"ambience 'amb_harbour': the stream must loop",
		"ambience 'amb_rain': 'res://assets/audio/ambience/lint_test_missing.ogg' does not exist",
		"ambience 'amb_gaslamp': the stream is not a file",
		"sound 'sfx_door': has no stream",
		"sound 'sfx_hit': plays on 'Music', not SFX",
		"sound 'sfx_hit': max_voices must be at least 1",
		"sound 'sfx_hit': min_interval_ms is negative",
		"sound 'sfx_hit': pitch step 0.00 is not positive",
		"sound 'sfx_ui_confirm': UI sounds are never positional",
	])


func test_the_lint_reports_a_sound_that_shares_the_windup_file() -> void:
	var content := _complete_content()
	content.find_sound(AudioIds.HIT).streams = [load(SHORT_OGG), load(WINDUP_OGG)]
	_expect(_lint(content).check_windup(), [
		"sound 'sfx_hit': plays '%s', a wind-up file" % WINDUP_OGG,
	])


func test_complete_planted_content_passes_the_content_rules() -> void:
	var lint := _lint(_complete_content())
	var problems := lint.check_ids()
	problems.append_array(lint.check_streams())
	problems.append_array(lint.check_windup())
	problems.append_array(lint.check_locations())
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


# --- Locations --------------------------------------------------------------------------------------------

func test_the_lint_reports_every_planted_location_problem() -> void:
	var content := _complete_content()
	content.locations = [
		_profile(&"loc_a", AudioIds.MOOD_HOME, AudioIds.MUS_HQ, [AudioIds.AMB_FIRE], AudioIds.SURFACE_WOOD),
		_profile(&"loc_a", AudioIds.MOOD_HOME, AudioIds.MUS_HQ, [AudioIds.AMB_FIRE], AudioIds.SURFACE_WOOD),
		_profile(&"loc_b", &"gloomy", AudioIds.MUS_COMBAT, [], &"carpet"),
		_profile(&"loc_c", AudioIds.MOOD_TOWN, &"mus_jig", [AudioIds.AMB_RAIN, AudioIds.AMB_RAIN, &"amb_birds"], AudioIds.SURFACE_STONE),
		_profile(&"loc_d", AudioIds.MOOD_TOWN, AudioIds.MUS_UNCANNY, [AudioIds.AMB_UNCANNY], AudioIds.SURFACE_STONE),
		_profile(&"loc_e", AudioIds.MOOD_UNCANNY, AudioIds.MUS_TOWN, [AudioIds.AMB_UNCANNY], AudioIds.SURFACE_STONE),
		_profile(&"loc_unknown", AudioIds.MOOD_TOWN, AudioIds.MUS_TOWN, [AudioIds.AMB_RAIN], AudioIds.SURFACE_STONE),
		null,
	]
	var registry := _registry([&"loc_a", &"loc_b", &"loc_c", &"loc_d", &"loc_e", &"loc_missing"])
	_expect(Lint.new(content, registry, _root).check_locations(), [
		"location 'loc_a': has more than one profile",
		"location 'loc_b': mood 'gloomy' is not one of",
		"location 'loc_b': music 'mus_combat' plays for a state, not a place",
		"location 'loc_b': has no ambience",
		"location 'loc_b': surface 'carpet' is not one of",
		"location 'loc_c': music 'mus_jig' is not a music id",
		"location 'loc_c': ambience 'amb_rain' is listed twice",
		"location 'loc_c': ambience 'amb_birds' is not an ambience id",
		"location 'loc_d': mood 'town' with music 'mus_uncanny'; uncanny music belongs to uncanny places only",
		"location 'loc_d': the uncanny drone in an ordinary (town) place",
		"location 'loc_e': mood 'uncanny' with music 'mus_town'",
		"location 'loc_unknown': is not in the location registry",
		"locations: an empty slot",
		"location 'loc_missing': is in the registry but has no audio profile",
	])


# --- Ledgers, provenance, placeholders, credits ------------------------------------------------------------

func test_the_lint_reports_every_planted_ledger_problem() -> void:
	_write("assets/audio/sfx/unledgered.wav", "x")
	_write("assets/audio/sfx/ai_voice.wav", "x")
	_write("assets/audio/sfx/made_here.wav", "x")
	_write("assets/audio/sfx/made_by_ai_code.wav", "x")
	_write("assets/audio/music/stray_placeholder.wav", "x")
	_write("assets/placeholder/audio/bought.wav", "x")
	_write("assets/placeholder/audio/hiss.wav", "x")
	_ledgers(
			_row("assets/audio/sfx/ai_voice.wav", "generative-ai", "`CC0-1.0`", "None", "candidate")
			+ _row("assets/audio/sfx/made_here.wav", "procedural", "Project-made", "None", "candidate")
			+ _row("assets/audio/sfx/made_by_ai_code.wav", "procedural", "Project-made", "None", "candidate")
			+ _row("assets/audio/music/stray_placeholder.wav", "procedural", "Project-made", "None", "placeholder")
			+ _row("assets/placeholder/audio/bought.wav", "third-party", "`CC0-1.0`", "None", "placeholder")
			+ _row("assets/placeholder/audio/hiss.wav", "procedural", "Project-made", "None", "candidate"),
			_provenance("assets/audio/sfx/made_by_ai_code.wav", "`ai-assisted`")
			+ _provenance("assets/audio/music/stray_placeholder.wav", "`procedural`")
			+ _provenance("assets/placeholder/audio/hiss.wav", "`procedural`"))
	var content := AudioContent.new()
	var sound := SoundData.new()
	sound.id = AudioIds.HIT
	sound.streams = [_fake("res://assets/audio/sfx/played_unledgered_lint_test.wav"), _fake("res://other/lint_test_outside.wav"),
			_fake("res://assets/placeholder/audio/hiss.wav")]
	content.sounds = [sound]
	_expect(Lint.new(content, _registry([]), _root).check_ledgers(), [
		"ledger: 'assets/audio/sfx/unledgered.wav' has no licence row",
		"ledger: 'res://assets/audio/sfx/played_unledgered_lint_test.wav' (played by the content) has no licence row",
		"ledger: the content plays 'res://other/lint_test_outside.wav', outside assets/",
		"ledger: 'assets/placeholder/audio/hiss.wav' is under assets/placeholder/ but its status is 'candidate'",
		"`assets/audio/sfx/ai_voice.wav`: Method 'generative-ai'; audio is third-party, procedural or human-made",
		"`assets/audio/sfx/made_here.wav`: made for the project but has no PROVENANCE.md entry",
		"`assets/audio/sfx/made_by_ai_code.wav`: PROVENANCE.md says 'ai-assisted'; no AI-generated audio",
		"`assets/audio/music/stray_placeholder.wav`: a placeholder outside assets/placeholder/",
		"`assets/placeholder/audio/bought.wav`: third-party audio is not a placeholder",
		"`assets/placeholder/audio/hiss.wav`: under assets/placeholder/ but its status is 'candidate'",
	])


func test_a_clean_planted_ledger_passes() -> void:
	_write("assets/audio/sfx/pack/a.ogg", "x")
	_write("assets/audio/sfx/pack/b.ogg", "x")
	_write("assets/placeholder/audio/hiss.wav", "x")
	_ledgers(_row("assets/audio/sfx/pack/", "third-party", "`CC-BY-4.0` (link)", "\"Pack\" by Someone, CC BY 4.0", "candidate")
			+ _row("assets/placeholder/audio/hiss.wav", "procedural", "Project-made", "None", "placeholder"),
			_provenance("assets/placeholder/audio/hiss.wav", "`procedural`"))
	_write("assets/CREDITS.md", AssetCredits.generate(_root))
	var content := AudioContent.new()
	var sound := SoundData.new()
	sound.id = AudioIds.HIT
	sound.streams = [_fake("res://assets/audio/sfx/pack/a.ogg"), _fake("res://assets/placeholder/audio/hiss.wav")]
	content.sounds = [sound]
	var lint := Lint.new(content, _registry([]), _root)
	var problems := lint.check_ledgers()
	problems.append_array(lint.check_credits())
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_the_lint_reports_every_planted_credits_problem() -> void:
	_write("assets/audio/a.ogg", "x")
	_write("assets/audio/b.ogg", "x")
	_write("assets/audio/c.ogg", "x")
	_write("assets/audio/d.ogg", "x")
	_ledgers(_row("assets/audio/a.ogg", "third-party", "`CC-BY-3.0`", "None", "candidate")
			+ _row("assets/audio/b.ogg", "third-party", "`OGA-BY-3.0`", "\"B\" by Bee, OGA-BY 3.0", "candidate")
			+ _row("assets/audio/c.ogg", "third-party", "`CC-BY-4.0`", "\"C\" by Sea, CC BY 4.0", "candidate")
			+ _row("assets/audio/d.ogg", "third-party", "`CC0-1.0`", "None", "candidate"))
	# A hand-written file: lists c.ogg with the wrong text, and b.ogg not at all.
	_write("assets/CREDITS.md", "# Asset credits\n\n- \"C\" by somebody else\n  Files: `assets/audio/c.ogg`.\n")
	_expect(Lint.new(AudioContent.new(), _registry([]), _root).check_credits(), [
		"credits: ledger line 3 `assets/audio/a.ogg` (CC-BY-3.0): needs attribution text in the ledger",
		"credits: ledger line 4 `assets/audio/b.ogg` (OGA-BY-3.0): is not in assets/CREDITS.md",
		"credits: ledger line 5 `assets/audio/c.ogg` (CC-BY-4.0): its attribution text is not in assets/CREDITS.md",
		"credits: assets/CREDITS.md is out of date with the ledger",
	])
	var problems := Lint.new(AudioContent.new(), _registry([]), _root).check_credits()
	assert_str("\n".join(problems)).not_contains("d.ogg")  # CC0 needs no credit


func test_the_lint_reports_missing_credits() -> void:
	_ledgers(_row("assets/audio/a.ogg", "third-party", "`CC-BY-3.0`", "\"A\" by Ay", "candidate"))
	_expect(Lint.new(AudioContent.new(), _registry([]), _root).check_credits(), [
		"credits: assets/CREDITS.md is missing",
	])


# --- Helpers ----------------------------------------------------------------------------------------------

func _lint(content: AudioContent) -> Lint:
	return Lint.new(content, _registry([]), _root)


## Every id filled with real, correctly looping streams; the wind-up has its own file.
func _complete_content() -> AudioContent:
	var content := AudioContent.new()
	for id: StringName in AudioIds.MUSIC_IDS:
		var one_shot := id == AudioIds.MUS_DAWN
		content.music.append(_music(id, ONE_SHOT_MP3 if one_shot else LOOPING_MP3, not one_shot))
	for id: StringName in AudioIds.AMBIENCE_IDS:
		content.ambience.append(_ambience(id, LOOPING_OGG))
	for id: StringName in AudioIds.SFX_IDS:
		var sound := SoundData.new()
		sound.id = id
		sound.streams = [load(WINDUP_OGG if id == AudioIds.ENEMY_WINDUP else SHORT_OGG)]
		sound.positional = not id in Lint.UI_IDS
		content.sounds.append(sound)
	return content


static func _music(id: StringName, path: String, loop: bool) -> MusicTrackData:
	var track := MusicTrackData.new()
	track.id = id
	track.stream = load(path)
	track.loop = loop
	return track


static func _ambience(id: StringName, path: String) -> AmbienceData:
	var layer := AmbienceData.new()
	layer.id = id
	layer.stream = load(path)
	return layer


static func _profile(location_id: StringName, mood: StringName, music: StringName, ambience: Array,
		surface: StringName) -> LocationAudioData:
	var profile := LocationAudioData.new()
	profile.location_id = location_id
	profile.mood = mood
	profile.music = music
	var layers: Array[StringName] = []
	layers.assign(ambience)
	profile.ambience = layers
	profile.surface = surface
	return profile


static func _registry(ids: Array) -> LocationRegistry:
	var registry := LocationRegistry.new()
	for id: StringName in ids:
		registry.scenes[id] = "res://x/%s.tscn" % id
	return registry


## A fresh in-memory stream that claims `path` (no file behind it unless the test writes one).
static func _fake(path: String) -> AudioStream:
	var stream := AudioStreamWAV.new()
	stream.resource_path = path
	return stream


func _write(relative: String, text: String) -> void:
	var path := _root.path_join(relative)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Licence rows start on line 3 of the planted ASSET_LICENSES.md.
func _ledgers(licence_rows: String, provenance_rows: String = "") -> void:
	_write("assets/ASSET_LICENSES.md", LICENCE_HEADER + licence_rows + "\nAfter.\n")
	_write("assets/PROVENANCE.md", "# Provenance\n\n" + PROVENANCE_HEADER
			+ (provenance_rows if not provenance_rows.is_empty() else "| _(none yet)_ | | | | | | | | |\n"))


static func _row(path: String, method: String, licence: String, attribution: String, status: String) -> String:
	return "| `%s` | `%s` | https://example.org/%s | Someone | %s | 2026-11-03, proof | %s | none | `%s` | 2026-11-03 |\n" % [
			path, method, path.get_file(), licence, attribution, status]


static func _provenance(path: String, method: String) -> String:
	return "| `id`: `%s` | %s | a tool | 2026-11-03 | code | none | none | No | not approved |\n" % [path, method]


func _expect(problems: PackedStringArray, expected: Array[String]) -> void:
	var text := "\n".join(problems)
	for line: String in expected:
		assert_str(text).override_failure_message("missing: %s\nin:\n%s" % [line, text]).contains(line)
