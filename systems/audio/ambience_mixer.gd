class_name AmbienceMixer
extends Node
## The `Audio` autoload's ambience (M12 plan G1, G3): one AudioStreamPlayer per wanted loop, on the Ambience
## bus. `set_wanted` fades the layers no longer wanted out (then frees their players) and new ones in; a
## layer wanted before and after is left untouched, and one asked back while leaving turns up from where it
## is. Layers may overlap (unlike music). Time moves only through `advance()`. It runs whenever the Audio node
## runs (also while the tree is paused).


## The quietest a Music or Ambience player is set to; a fade gain of 0.0 maps here.
const SILENT_DB := -80.0


## One loop, fading toward `target` (1.0 wanted, 0.0 leaving).
class Layer:
	var player: AudioStreamPlayer = null
	var base_db: float = 0.0
	var level: float = 0.0
	var target: float = 1.0


## Seconds for a full fade in or out.
var fade_seconds: float = 1.5
var _layers: Dictionary[StringName, Layer] = {}


## Fades towards exactly `wanted` (deduplicated by the caller). Returns the ids that have no stream (they
## still count as layers, and play as silence) so the caller can report them.
func set_wanted(wanted: Array[StringName], content: AudioContent) -> Array[StringName]:
	var missing: Array[StringName] = []
	for id: StringName in _layers:
		_layers[id].target = 1.0 if wanted.has(id) else 0.0
	for id: StringName in wanted:
		if not _layers.has(id) and not _start(id, content):
			missing.append(id)
	return missing


## Moves the fades on; `duck_db` is taken off every layer (0.0 when not ducked).
func advance(delta: float, duck_db: float) -> void:
	for id: StringName in _layers.keys():
		var layer := _layers[id]
		layer.level = move_toward(layer.level, layer.target, delta / fade_seconds)
		if layer.level <= 0.0 and layer.target <= 0.0:
			layer.player.queue_free()
			_layers.erase(id)
		else:
			layer.player.volume_db = player_db(layer.base_db, layer.level, duck_db)


## A Music or Ambience player's volume: its content's dB, its fade gain (0.0–1.0) and the duck (dB, 0.0 or
## less); SILENT_DB at gain 0.0, whatever the content's dB.
static func player_db(base_db: float, gain: float, duck_db: float) -> float:
	if gain <= 0.0001:
		return SILENT_DB
	return maxf(base_db + linear_to_db(gain) + duck_db, SILENT_DB)


## A layer's fade gain, 0.0–1.0; 0.0 when it has no player (never started or faded out).
func level(id: StringName) -> float:
	return _layers[id].level if _layers.has(id) else 0.0


func player(id: StringName) -> AudioStreamPlayer:
	return _layers[id].player if _layers.has(id) else null


func _start(id: StringName, content: AudioContent) -> bool:
	var data := content.find_ambience(id) if content != null else null
	var layer := Layer.new()
	layer.player = AudioStreamPlayer.new()
	layer.player.name = "Ambience_%s" % id
	layer.player.bus = AudioIds.AMBIENCE
	layer.player.volume_db = SILENT_DB
	add_child(layer.player)
	_layers[id] = layer
	if data == null or data.stream == null:
		return false
	layer.base_db = data.volume_db
	layer.player.stream = data.stream
	# Ambience always loops, whatever the stream's own loop setting.
	layer.player.finished.connect(layer.player.play)
	layer.player.play()
	return true
