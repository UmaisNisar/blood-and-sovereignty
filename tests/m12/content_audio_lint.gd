extends RefCounted
## The audio content lint (M12 plan G2, G3, G6, G7; agent R). Every check returns problems naming what is
## wrong and where; empty means the content passes.
##
## The rules:
## - Ids: every id in AudioIds (MUSIC_IDS, AMBIENCE_IDS, SFX_IDS) has exactly one entry; no entry has an id
##   outside its list; no empty slot.
## - Streams: every music and ambience entry has a stream, every sound at least one; every stream's file
##   exists and loads. Music loops (MusicTrackData.loop and the imported stream both) except mus_dawn, which
##   loops in neither; every ambience stream loops. Sounds play on the SFX bus, with at least one voice, a
##   non-negative interval and positive pitch steps; UI sounds are never positional.
## - The wind-up (owner: distinct from every other sound): no file it plays is played by another id.
## - Locations: every location in the registry has one profile and no profile names another location; each has
##   a valid mood, a music id that is a place (not combat or dawn), at least one valid ambience id (none twice)
##   and a valid surface. `uncanny` mood, music and ambience go together, and only with each other.
## - Ledgers (under `root`, res:// in normal use): every file under assets/audio/ and assets/placeholder/audio/
##   and every res://assets/ file the content plays has a licence row (ArtLedger.row_for, so a folder row
##   counts); content plays nothing outside assets/. Placeholders only under assets/placeholder/: a row there
##   has status `placeholder`, a `placeholder` row lies there, and a third-party row never does.
## - No AI-generated audio: every audio row's Method is third-party, procedural or human-made, and a made-for-
##   project audio row's PROVENANCE.md entry names no AI method.
## - Credits: every CC-BY / OGA-BY row (whole ledger) has attribution text and appears, with that text, in
##   assets/CREDITS.md, which matches what tools/audio/make_credits.gd generates from the ledger.

const AUDIO_FOLDERS: PackedStringArray = ["assets/audio", "assets/placeholder/audio"]
const PLACEHOLDER_FOLDER := "assets/placeholder/"
const ALLOWED_METHODS: PackedStringArray = ["third-party", "procedural", "human-made"]
const AI_METHODS: PackedStringArray = ["generative-ai", "ai-assisted", "ai-referenced", "ai-pixel-map"]
const UI_IDS: Array[StringName] = [AudioIds.UI_MOVE, AudioIds.UI_CONFIRM, AudioIds.UI_BACK, AudioIds.UI_OPEN]
## Music that plays for a state, never for a place (LocationAudioData.music).
const STATE_MUSIC: Array[StringName] = [AudioIds.MUS_COMBAT, AudioIds.MUS_DAWN]
## Music that does not loop: the dawn report's short piece.
const ONE_SHOT_MUSIC: Array[StringName] = [AudioIds.MUS_DAWN]

var content: AudioContent
var registry: LocationRegistry
## The project folder whose ledgers and credits are checked (res:// in normal use; a temp folder in tests).
var root: String


func _init(audio_content: AudioContent, location_registry: LocationRegistry, ledger_root: String = "res://") -> void:
	content = audio_content
	registry = location_registry
	root = ledger_root


func check_all() -> PackedStringArray:
	var problems := check_ids()
	problems.append_array(check_streams())
	problems.append_array(check_windup())
	problems.append_array(check_locations())
	problems.append_array(check_ledgers())
	problems.append_array(check_credits())
	return problems


# --- Ids --------------------------------------------------------------------------------------------------

func check_ids() -> PackedStringArray:
	var problems := PackedStringArray()
	_ids("music", content.music.map(func(e: MusicTrackData) -> Variant: return e.id if e != null else null),
			AudioIds.MUSIC_IDS, problems)
	_ids("ambience", content.ambience.map(func(e: AmbienceData) -> Variant: return e.id if e != null else null),
			AudioIds.AMBIENCE_IDS, problems)
	_ids("sound", content.sounds.map(func(e: SoundData) -> Variant: return e.id if e != null else null),
			AudioIds.SFX_IDS, problems)
	return problems


func _ids(kind: String, ids: Array, allowed: Array[StringName], problems: PackedStringArray) -> void:
	var seen: Array[StringName] = []
	for id: Variant in ids:
		if id == null:
			problems.append("%s: an empty slot" % kind)
			continue
		if not id in allowed:
			problems.append("%s '%s': is not an AudioIds id" % [kind, id])
		elif id in seen:
			problems.append("%s '%s': is listed more than once" % [kind, id])
		seen.append(id)
	for id: StringName in allowed:
		if not id in seen:
			problems.append("%s '%s': has no content" % [kind, id])


# --- Streams ----------------------------------------------------------------------------------------------

func check_streams() -> PackedStringArray:
	var problems := PackedStringArray()
	for track: MusicTrackData in content.music:
		if track == null:
			continue
		var where := "music '%s'" % track.id
		if _stream(track.stream, where, problems):
			var one_shot := track.id in ONE_SHOT_MUSIC
			if one_shot and (track.loop or stream_loops(track.stream)):
				problems.append("%s: must not loop (a short resolving piece)" % where)
			elif not one_shot and not (track.loop and stream_loops(track.stream)):
				problems.append("%s: must loop (MusicTrackData.loop %s, imported stream loops %s)"
						% [where, track.loop, stream_loops(track.stream)])
	for layer: AmbienceData in content.ambience:
		if layer == null:
			continue
		var where := "ambience '%s'" % layer.id
		if _stream(layer.stream, where, problems) and not stream_loops(layer.stream):
			problems.append("%s: the stream must loop (set loop in its .import)" % where)
	for sound: SoundData in content.sounds:
		if sound == null:
			continue
		var where := "sound '%s'" % sound.id
		if sound.streams.is_empty():
			problems.append("%s: has no stream" % where)
		for i: int in sound.streams.size():
			_stream(sound.streams[i], "%s stream %d" % [where, i], problems)
		if sound.bus != AudioIds.SFX:
			problems.append("%s: plays on '%s', not %s" % [where, sound.bus, AudioIds.SFX])
		if sound.max_voices < 1:
			problems.append("%s: max_voices must be at least 1" % where)
		if sound.min_interval_ms < 0:
			problems.append("%s: min_interval_ms is negative" % where)
		for pitch: float in sound.pitch_steps:
			if pitch <= 0.0:
				problems.append("%s: pitch step %.2f is not positive" % [where, pitch])
		if sound.id in UI_IDS and sound.positional:
			problems.append("%s: UI sounds are never positional" % where)
	return problems


## Reports a missing stream, a missing file or one that does not load. True when the stream is usable.
func _stream(stream: AudioStream, where: String, problems: PackedStringArray) -> bool:
	if stream == null:
		problems.append("%s: has no stream" % where)
		return false
	var path := stream.resource_path
	if path.is_empty():
		problems.append("%s: the stream is not a file" % where)
		return false
	# The file itself, not the resource cache (an in-memory resource can claim any path).
	if not (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".import")):
		problems.append("%s: '%s' does not exist" % [where, path])
		return false
	if not load(path) is AudioStream:
		problems.append("%s: '%s' does not load as an AudioStream" % [where, path])
		return false
	return true


## Whether an imported stream loops by itself.
static func stream_loops(stream: AudioStream) -> bool:
	if stream is AudioStreamWAV:
		return (stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
	if stream is AudioStreamOggVorbis:
		return (stream as AudioStreamOggVorbis).loop
	if stream is AudioStreamMP3:
		return (stream as AudioStreamMP3).loop
	return false


# --- The wind-up ------------------------------------------------------------------------------------------

func check_windup() -> PackedStringArray:
	var problems := PackedStringArray()
	var windup := content.find_sound(AudioIds.ENEMY_WINDUP)
	if windup == null:
		return problems  # check_ids reports it
	var own: PackedStringArray = []
	for stream: AudioStream in windup.streams:
		if stream != null:
			own.append(stream.resource_path)
	for sound: SoundData in content.sounds:
		if sound == null or sound.id == AudioIds.ENEMY_WINDUP:
			continue
		for stream: AudioStream in sound.streams:
			if stream != null and stream.resource_path in own:
				problems.append("sound '%s': plays '%s', a wind-up file; the wind-up must be distinct from every other sound"
						% [sound.id, stream.resource_path])
	return problems


# --- Locations --------------------------------------------------------------------------------------------

func check_locations() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen: Array[StringName] = []
	for profile: LocationAudioData in content.locations:
		if profile == null:
			problems.append("locations: an empty slot")
			continue
		var where := "location '%s'" % profile.location_id
		if not registry.has_location(profile.location_id):
			problems.append("%s: is not in the location registry" % where)
		elif profile.location_id in seen:
			problems.append("%s: has more than one profile" % where)
		seen.append(profile.location_id)
		if not profile.mood in AudioIds.MOODS:
			problems.append("%s: mood '%s' is not one of %s" % [where, profile.mood, AudioIds.MOODS])
		if not profile.music in AudioIds.MUSIC_IDS:
			problems.append("%s: music '%s' is not a music id" % [where, profile.music])
		elif profile.music in STATE_MUSIC:
			problems.append("%s: music '%s' plays for a state, not a place" % [where, profile.music])
		if profile.ambience.is_empty():
			problems.append("%s: has no ambience" % where)
		var layers: Array[StringName] = []
		for layer: StringName in profile.ambience:
			if not layer in AudioIds.AMBIENCE_IDS:
				problems.append("%s: ambience '%s' is not an ambience id" % [where, layer])
			elif layer in layers:
				problems.append("%s: ambience '%s' is listed twice" % [where, layer])
			layers.append(layer)
		if not profile.surface in AudioIds.SURFACES:
			problems.append("%s: surface '%s' is not one of %s" % [where, profile.surface, AudioIds.SURFACES])
		# Owner: unsettling textures only in supernatural places, and no constant drone in ordinary ones.
		var uncanny := profile.mood == AudioIds.MOOD_UNCANNY
		if uncanny != (profile.music == AudioIds.MUS_UNCANNY):
			problems.append("%s: mood '%s' with music '%s'; uncanny music belongs to uncanny places only, and they use it"
					% [where, profile.mood, profile.music])
		if not uncanny and AudioIds.AMB_UNCANNY in profile.ambience:
			problems.append("%s: the uncanny drone in an ordinary (%s) place" % [where, profile.mood])
	for location_id: StringName in registry.scenes:
		if not location_id in seen:
			problems.append("location '%s': is in the registry but has no audio profile" % location_id)
	return problems


# --- Ledgers, provenance, placeholders --------------------------------------------------------------------

func check_ledgers() -> PackedStringArray:
	var problems := PackedStringArray()
	var parsed := AssetCredits.rows(root)
	if not str(parsed["error"]).is_empty():
		problems.append("ledgers: %s" % parsed["error"])
		return problems
	var rows: Array[Dictionary] = []
	for row: Dictionary in parsed["rows"]:
		rows.append({"path": row["path"], "method": row["method"], "status": ArtLedger._value(row["Status"]),
				"line": row["line"]})
	# Every audio file on disk has a row.
	var files := PackedStringArray()
	for folder: String in AUDIO_FOLDERS:
		ArtLedger._list_files(root, folder, files)
	for path: String in files:
		if path.get_extension() in ["import", "uid", "md"]:
			continue
		if ArtLedger.row_for(path, rows).is_empty():
			problems.append("ledger: '%s' has no licence row" % path)
	# Every file the content plays has a row, under assets/.
	for path: String in referenced_paths():
		var relative := path.trim_prefix("res://")
		if not relative.begins_with("assets/"):
			problems.append("ledger: the content plays '%s', outside assets/" % path)
			continue
		var row := ArtLedger.row_for(relative, rows)
		if row.is_empty():
			problems.append("ledger: '%s' (played by the content) has no licence row" % path)
		elif relative.begins_with(PLACEHOLDER_FOLDER) and row["status"] != "placeholder":
			problems.append("ledger: '%s' is under assets/placeholder/ but its status is '%s'" % [relative, row["status"]])
	# Placeholders only under assets/placeholder/; no AI-generated audio.
	var provenance := ArtLedger._read_table(root.path_join(ArtLedger.PROVENANCE_PATH), "| Asset id and path")
	for row: Dictionary in rows:
		var path: String = row["path"]
		var where := "ledger line %d `%s`" % [row["line"], path]
		var under_placeholder := path.begins_with(PLACEHOLDER_FOLDER)
		if row["status"] == "placeholder" and not under_placeholder:
			problems.append("%s: a placeholder outside assets/placeholder/" % where)
		if under_placeholder and row["method"] == "third-party":
			problems.append("%s: third-party audio is not a placeholder; it belongs under assets/audio/" % where)
		if under_placeholder and row["status"] != "placeholder":
			problems.append("%s: under assets/placeholder/ but its status is '%s'" % [where, row["status"]])
		if not _is_audio(path):
			continue
		if not row["method"] in ALLOWED_METHODS:
			problems.append("%s: Method '%s'; audio is third-party, procedural or human-made (no AI-generated audio)"
					% [where, row["method"]])
		elif row["method"] != "third-party":
			problems.append_array(_provenance_problems(path, where, provenance))
	return problems


func _provenance_problems(path: String, where: String, provenance: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if not str(provenance.get("error", "")).is_empty():
		problems.append("%s: %s" % [where, provenance["error"]])
		return problems
	var method_column: int = (provenance["header"] as PackedStringArray).find("Method")
	for entry: Dictionary in provenance["rows"]:
		var cells: PackedStringArray = entry["cells"]
		if cells.is_empty() or not cells[0].contains("`%s`" % path):
			continue
		var method := cells[method_column] if method_column >= 0 and method_column < cells.size() else ""
		for ai: String in AI_METHODS:
			if method.contains(ai):
				problems.append("%s: PROVENANCE.md says '%s'; no AI-generated audio" % [where, ai])
		return problems
	problems.append("%s: made for the project but has no PROVENANCE.md entry" % where)
	return problems


func _is_audio(path: String) -> bool:
	for folder: String in AUDIO_FOLDERS:
		if path == folder + "/" or path.begins_with(folder + "/"):
			return true
	return false


## Every stream file the content plays (res:// paths), sorted, each once.
func referenced_paths() -> PackedStringArray:
	var paths := PackedStringArray()
	var streams: Array[AudioStream] = []
	for track: MusicTrackData in content.music:
		if track != null:
			streams.append(track.stream)
	for layer: AmbienceData in content.ambience:
		if layer != null:
			streams.append(layer.stream)
	for sound: SoundData in content.sounds:
		if sound != null:
			streams.append_array(sound.streams)
	for stream: AudioStream in streams:
		if stream != null and not stream.resource_path.is_empty() and not stream.resource_path in paths:
			paths.append(stream.resource_path)
	paths.sort()
	return paths


# --- Credits ----------------------------------------------------------------------------------------------

func check_credits() -> PackedStringArray:
	var problems := PackedStringArray()
	var parsed := AssetCredits.rows(root)
	if not str(parsed["error"]).is_empty():
		problems.append("credits: %s" % parsed["error"])
		return problems
	var path := root.path_join(AssetCredits.CREDITS_PATH)
	var credits := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	if credits.is_empty():
		problems.append("credits: %s is missing; run tools/audio/make_credits.gd" % AssetCredits.CREDITS_PATH)
	for row: Dictionary in parsed["rows"]:
		if not AssetCredits.needs_credit(row):
			continue
		var where := "credits: ledger line %d `%s` (%s)" % [row["line"], row["path"], row["licence"]]
		var text := str(row["Attribution text required"])
		if text.is_empty() or text.to_lower().begins_with("none"):
			problems.append("%s: needs attribution text in the ledger" % where)
		elif not credits.is_empty() and not credits.contains("`%s`" % row["path"]):
			problems.append("%s: is not in %s" % [where, AssetCredits.CREDITS_PATH])
		elif not credits.is_empty() and not credits.contains(text):
			problems.append("%s: its attribution text is not in %s" % [where, AssetCredits.CREDITS_PATH])
	if not credits.is_empty() and credits != AssetCredits.generate(root):
		problems.append("credits: %s is out of date with the ledger; run tools/audio/make_credits.gd" % AssetCredits.CREDITS_PATH)
	return problems
