class_name Location
extends Node2D
## The root of every location scene (TDD §4.2). Children follow the template: CanvasModulate, Ground,
## Walls, Sorted (y-sorted; the player is added here), Overhead, Lights, SpawnPoints, Exits.

@export var location_id: StringName
## The playable area in this scene's coordinates, in whole pixels. The camera stays inside it; an area
## smaller than the viewport is centred.
@export var bounds: Rect2i


## The spawn point named `spawn_id` under SpawnPoints, or null.
func get_spawn(spawn_id: StringName) -> SpawnPoint:
	var spawns := get_node_or_null(^"SpawnPoints")
	if spawns == null:
		return null
	return spawns.get_node_or_null(NodePath(String(spawn_id))) as SpawnPoint


## The y-sorted node that actors are added to.
func get_sorted_root() -> Node2D:
	return get_node(^"Sorted") as Node2D
