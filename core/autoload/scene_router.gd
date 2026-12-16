extends Node
## Autoload `SceneRouter` (TDD §4.2, §7): swaps the one loaded location inside Main's WorldRoot. No
## `class_name` (it would clash with the autoload name).
##
## A transition runs in this order: block the player's input, fade out, free the old location, add the
## new one, put the player at the spawn point, snap the camera, fade in, release the input. Everything
## that can fail (unknown id, missing scene, a scene that is not a Location, a missing spawn point) is
## checked before the fade starts, so an error leaves the current location exactly as it was.

## The new location is in place and the player stands at the spawn (the screen is still black).
signal location_changed(location_id: StringName)
## A transition was accepted; the player's input is blocked from here on.
signal transition_started
## The fade-in ended and the player has control again.
signal transition_finished

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
## The reason SceneRouter blocks the player's input with (plan §6).
const INPUT_BLOCK := &"transition"

## Seconds to fade to black when leaving a location.
@export_range(0.0, 2.0, 0.05) var fade_out_seconds: float = 0.25
## Seconds to fade back in on arrival.
@export_range(0.0, 2.0, 0.05) var fade_in_seconds: float = 0.3
## Seconds to fade in on the first arrival, which starts from black (game start).
@export_range(0.0, 3.0, 0.05) var first_fade_in_seconds: float = 0.6

## The location list. Loaded from REGISTRY_PATH the first time it is needed; tests may assign their own.
var registry: LocationRegistry = null

var _world_root: Node2D = null
var _player: Player = null
var _camera: WorldCamera = null
var _fade: ScreenFade = null
var _current: Location = null
var _transitioning: bool = false
## Bumped by setup(), so a transition still awaiting a fade from an earlier setup gives up on resume.
var _generation: int = 0


## Called by Main: where locations go, the player, the camera and the fade. Calling it again (a new Main,
## or a test) forgets the previous location and cancels any running transition.
func setup(world_root: Node2D, player: Player, camera: WorldCamera, fade: ScreenFade) -> void:
	_world_root = world_root
	_player = player
	_camera = camera
	_fade = fade
	_current = null
	_transitioning = false
	_generation += 1


## Fades out, swaps to `location_id`, places the player at `spawn_id`, snaps the camera, fades in.
## Ignored while another transition runs. On an error it reports with push_error and changes nothing.
## `on_faded`, if given, runs once the screen is black and before the new location enters the tree (M6:
## loading a save applies its state there, so nothing visibly changes mid-fade). It is not called when the
## transition is ignored, fails validation or is abandoned.
func go_to(location_id: StringName, spawn_id: StringName, on_faded: Callable = Callable()) -> void:
	if _transitioning:
		return
	if not _is_set_up():
		push_error("SceneRouter.go_to(%s): setup() has not been called." % location_id)
		return
	var next := _instance_location(location_id, spawn_id)
	if next == null:
		return

	var generation := _generation
	var first_arrival := not is_instance_valid(_current)
	_transitioning = true
	if _player.is_inside_tree():
		_player.block_input(INPUT_BLOCK)
	transition_started.emit()

	# Also the first arrival awaits one frame here, which takes the swap out of any physics callback (an
	# Exit fires from body_entered, where the physics tree must not change).
	await _fade.fade_out(0.0 if first_arrival else fade_out_seconds)
	if generation != _generation or not _is_set_up():
		next.free()
		_end_abandoned(generation)
		return

	if on_faded.is_valid():
		on_faded.call()
	_swap_to(next)
	var spawn := next.get_spawn(spawn_id)
	var sorted := next.get_sorted_root()
	sorted.add_child(_player)
	_player.block_input(INPUT_BLOCK)  # Already held unless this is the first arrival.
	_player.place_at(sorted.to_local(spawn.global_position), spawn.facing)
	# Location.bounds is in the location's own coordinates; the camera works in global ones.
	var offset := Vector2i(next.global_position.floor())
	_camera.set_bounds(Rect2i(next.bounds.position + offset, next.bounds.size))
	_camera.follow(_player)
	_camera.snap_to_target()
	location_changed.emit(location_id)

	await _fade.fade_in(first_fade_in_seconds if first_arrival else fade_in_seconds)
	if generation != _generation or not _is_set_up():
		_end_abandoned(generation)
		return
	_player.unblock_input(INPUT_BLOCK)
	_transitioning = false
	transition_finished.emit()


## A transition gave up because its nodes went away. If no newer setup() took over, clear the flag, or
## every later go_to() would be ignored (code review, M4).
func _end_abandoned(generation: int) -> void:
	if generation == _generation:
		_transitioning = false


func is_transitioning() -> bool:
	return _transitioning


## The loaded location, or null before the first arrival.
func current_location() -> Location:
	return _current


func _is_set_up() -> bool:
	return is_instance_valid(_world_root) and is_instance_valid(_player) \
			and is_instance_valid(_camera) and is_instance_valid(_fade)


## Loads and instances the location, and checks it has the spawn. Returns null after a push_error.
## The instance is not in the tree yet.
func _instance_location(location_id: StringName, spawn_id: StringName) -> Location:
	var locations := _get_registry()
	if locations == null:
		return null
	if not locations.has_location(location_id):
		push_error("SceneRouter: unknown location '%s' (not in the location registry)." % location_id)
		return null
	var path := locations.scene_path(location_id)
	var scene: PackedScene = null
	if not path.is_empty() and ResourceLoader.exists(path):
		scene = load(path) as PackedScene
	if scene == null:
		push_error("SceneRouter: location '%s' has no loadable scene at '%s'." % [location_id, path])
		return null
	var node := scene.instantiate()
	var location := node as Location
	if location == null:
		push_error("SceneRouter: the scene for '%s' (%s) is not a Location." % [location_id, path])
		node.free()
		return null
	if not location.has_node(^"Sorted"):
		push_error("SceneRouter: location '%s' has no Sorted node." % location_id)
		location.free()
		return null
	if location.get_spawn(spawn_id) == null:
		push_error("SceneRouter: location '%s' has no spawn point '%s'." % [location_id, spawn_id])
		location.free()
		return null
	return location


## Takes the player out of the old location, frees it, and adds `next` under the world root.
func _swap_to(next: Location) -> void:
	var parent := _player.get_parent()
	if parent != null:
		parent.remove_child(_player)
	if is_instance_valid(_current):
		var old_parent := _current.get_parent()
		if old_parent != null:
			old_parent.remove_child(_current)
		_current.queue_free()
	_current = next
	_world_root.add_child(next)


func _get_registry() -> LocationRegistry:
	if registry == null:
		if not ResourceLoader.exists(REGISTRY_PATH):
			push_error("SceneRouter: no location registry at '%s'." % REGISTRY_PATH)
			return null
		registry = load(REGISTRY_PATH) as LocationRegistry
		if registry == null:
			push_error("SceneRouter: '%s' is not a LocationRegistry." % REGISTRY_PATH)
	return registry
