class_name SfxPool
extends Node
## The `Audio` autoload's sound-effect players (M12 plan G1, G2): a fixed pool of AudioStreamPlayer (UI and
## other non-positional sounds) and of AudioStreamPlayer2D (sounds at a world position). Round robin over a
## sound's streams and pitch steps, no randomness; `max_voices` and `min_interval_ms` per id.
##
## Time is the pool's own clock, moved by `advance()` (the Audio autoload calls it every frame; tests step it),
## so voice counts and intervals are deterministic and never read the wall clock. A voice ends after its
## stream's length divided by its pitch.
##
## **Pause:** this node and the non-positional players run while the tree is paused (menu sounds play in the
## pause menu). The positional players sit under `World`, a PROCESS_MODE_PAUSABLE node, so the world's sounds
## pause with the world; their voices' time stops too.

## Voices per kind; a new sound past the limit takes over the oldest voice of its kind.
const NON_POSITIONAL_VOICES := 8
const POSITIONAL_VOICES := 16
## Pixels: a positional sound fades to silence about one screen width (640 px) from the listener.
const MAX_DISTANCE := 640.0


class Voice:
	var player: Node = null
	var id: StringName = &""
	var positional: bool = false
	## Seconds left; INF when the stream's length is unknown (then it ends when the player stops).
	var remaining: float = 0.0
	var started_ms: float = 0.0


var _flat: Array[AudioStreamPlayer] = []
var _spatial: Array[AudioStreamPlayer2D] = []
var _world: Node2D = null
var _voices: Array[Voice] = []
## The next variation per id (round robin).
var _turn: Dictionary[StringName, int] = {}
## The clock time (ms) each id last started.
var _last_ms: Dictionary[StringName, float] = {}
var _clock_ms: float = 0.0


func _ready() -> void:
	_world = Node2D.new()
	_world.name = "World"
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	for index: int in NON_POSITIONAL_VOICES:
		var player := AudioStreamPlayer.new()
		player.name = "Flat%d" % index
		add_child(player)
		_flat.append(player)
	for index: int in POSITIONAL_VOICES:
		var player := AudioStreamPlayer2D.new()
		player.name = "Spatial%d" % index
		player.max_distance = MAX_DISTANCE
		_world.add_child(player)
		_spatial.append(player)


## Moves the clock on. While `world_paused`, positional voices keep their time (their players are paused).
func advance(delta: float, world_paused: bool) -> void:
	_clock_ms += delta * 1000.0
	for index: int in range(_voices.size() - 1, -1, -1):
		var voice := _voices[index]
		if voice.positional and world_paused:
			continue
		voice.remaining -= delta
		var stopped := is_inf(voice.remaining) and not bool(voice.player.get(&"playing"))
		if voice.remaining <= 0.0 or stopped:
			voice.player.call(&"stop")
			_voices.remove_at(index)


## Starts `data` (a known sound with at least one stream); at `at` when it is a Vector2 and the sound is
## positional. Returns false, starting nothing, when the id's interval or voice limit says skip, or the
## variation whose turn it is has no stream.
func play(data: SoundData, at: Variant, bus: StringName) -> bool:
	var id := data.id
	if data.min_interval_ms > 0 and _last_ms.has(id) and _clock_ms - _last_ms[id] < float(data.min_interval_ms):
		return false
	if active_voices(id) >= maxi(data.max_voices, 1):
		return false
	var turn: int = _turn.get(id, 0)
	_turn[id] = turn + 1
	var stream := data.streams[turn % data.streams.size()]
	if stream == null:
		return false
	var pitch := 1.0
	if not data.pitch_steps.is_empty():
		pitch = maxf(data.pitch_steps[turn % data.pitch_steps.size()], 0.01)
	var voice := Voice.new()
	voice.id = id
	voice.positional = data.positional and (at is Vector2 or at is Vector2i)
	voice.player = _take_player(voice.positional)
	var length := stream.get_length()
	voice.remaining = length / pitch if length > 0.0 else INF
	voice.started_ms = _clock_ms
	if voice.positional:
		var spatial := voice.player as AudioStreamPlayer2D
		spatial.global_position = Vector2(at)
	voice.player.set(&"stream", stream)
	voice.player.set(&"bus", bus)
	voice.player.set(&"volume_db", data.volume_db)
	voice.player.set(&"pitch_scale", pitch)
	voice.player.call(&"play")
	_voices.append(voice)
	_last_ms[id] = _clock_ms
	return true


## How many voices of `id` are sounding now (a test hook).
func active_voices(id: StringName) -> int:
	var count := 0
	for voice: Voice in _voices:
		if voice.id == id:
			count += 1
	return count


## The players of the sounding voices of `id`, oldest first (test hook: stream, pitch, position, kind).
func voice_players(id: StringName) -> Array[Node]:
	var players: Array[Node] = []
	for voice: Voice in _voices:
		if voice.id == id:
			players.append(voice.player)
	return players


func clock_ms() -> float:
	return _clock_ms


func _take_player(positional: bool) -> Node:
	var pool: Array[Node] = []
	pool.assign(_spatial if positional else _flat)
	for player: Node in pool:
		if not _is_busy(player):
			return player
	var oldest: Voice = null
	for voice: Voice in _voices:
		if voice.positional == positional and (oldest == null or voice.started_ms < oldest.started_ms):
			oldest = voice
	oldest.player.call(&"stop")
	_voices.erase(oldest)
	return oldest.player


func _is_busy(player: Node) -> bool:
	for voice: Voice in _voices:
		if voice.player == player:
			return true
	return false
