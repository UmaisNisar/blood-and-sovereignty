extends Node
## The persistent main scene (TDD §4.1): World/WorldRoot holds one location at a time, World/WorldCamera
## follows the player, UI is layer 10 and Transition (the ScreenFade) is layer 20. Main creates the one
## player, hands everything to SceneRouter, and starts the game at `start_location` from black. Its child
## Respawn (made here) takes Adrian back to the last checkpoint when he dies, and restores his Health when
## he rests or a load finishes (M8 plan D9, D10). Its AudioDirector (M12) decides what the `Audio` autoload
## plays. Its GuidanceDirector (M14) drives the objective tracker, the pick-up toast and the hint cards, and records
## visited places. When Main is the scene the game started with, it also points Audio at the per-machine settings file
## and reads it (never writes it); a Main that a test or a QA harness instances leaves Audio's settings alone.

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")

@export var start_location: StringName = &"loc_demo_street"
@export var start_spawn: StringName = &"start"
## Continue (M13 plan H1): a save slot to load instead of travelling to `start_location`. -1, the default, starts
## the trip as before. A load SaveManager refuses is reported, and Main makes its start trip instead.
@export var start_slot: int = -1
## Called with the error, instead of the start trip, when `start_slot`'s load is refused (the title's Continue
## returns to the title: never the demo street). Unset: the start trip, as before.
var start_slot_refused: Callable = Callable()

var _player: Player = null
var _respawn: Respawn = null

@onready var _world_root: Node2D = $World/WorldRoot
@onready var _camera: WorldCamera = $World/WorldCamera
@onready var _fade: ScreenFade = $Transition/ScreenFade


func _ready() -> void:
	_use_real_audio_settings()
	_player = PLAYER_SCENE.instantiate() as Player
	SceneRouter.setup(_world_root, _player, _camera, _fade)
	_respawn = Respawn.new()
	_respawn.name = "Respawn"
	_respawn.player = _player
	_respawn.start_location = start_location
	_respawn.start_spawn = start_spawn
	add_child(_respawn)
	if start_slot >= 0:
		var error := SaveManager.load_slot(start_slot)
		if error == OK:
			return
		push_warning("Main: could not load save slot %d (%s)." % [start_slot, error_string(error)])
		if start_slot_refused.is_valid():
			start_slot_refused.call(error)
			return
	SceneRouter.go_to(start_location, start_spawn)


## The settings file Main should point Audio at (M12 plan G5), or "" to leave Audio as it is: the real
## per-machine file only when no path is set yet (a test sets its own first) **and** Main is the scene the game
## started with. Tests and QA harnesses instance Main under their own scene, so they never get the real file.
static func audio_settings_path_for(current_path: String, is_started_scene: bool) -> String:
	if not current_path.is_empty() or not is_started_scene:
		return ""
	return AudioSettings.DEFAULT_PATH


## Reads the player's audio settings in the real game. Main only reads: saving is the audio settings
## screen's, when the player changes something.
func _use_real_audio_settings() -> void:
	var path := audio_settings_path_for(Audio.settings_path, get_tree().current_scene == self)
	if path.is_empty():
		return
	Audio.settings_path = path
	Audio.load_settings()  # A missing file (first run) or a damaged one: defaults, reported by Audio.


func _notification(what: int) -> void:
	# The player lives inside the loaded location and is freed with it. If no location ever loaded (a bad
	# start id), it never got a parent, so free it here rather than leak it.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_player) and _player.get_parent() == null:
		_player.free()
