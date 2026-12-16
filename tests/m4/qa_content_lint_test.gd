extends GdUnitTestSuite
## Content lint over the real location registry (M4 plan §4 and §6 "shared facts"). Every check returns
## a list of problems, so a failure names the location and the node. The last test runs the same lint on
## a deliberately broken registry (tests/m4/fixtures/qa_broken_*) and expects every kind of problem, so
## the lint itself is shown to fail when content is wrong.
##
## Physics checks use the player's real feet shape from player.tscn. Walkable floor is found by a flood
## fill on a GRID-px lattice from the location's first spawn: a lattice point is floor when it is inside
## the bounds and the feet there touch nothing on the `world` layer.

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const BROKEN_REGISTRY_PATH := "res://tests/m4/fixtures/qa_broken_registry.tres"
const PLAYER_SCENE := "res://actors/player/player.tscn"
const WORLD_MASK := 1
const TRIGGER_MASK := 1 << 7
## Lattice step in px: below the feet's 10×6 px, so a 1-tile gap always contains lattice points.
const GRID := 4

var _feet_shape: Shape2D
var _feet_offset: Transform2D
## registry path -> {category: PackedStringArray}, so the flood fill runs once per registry.
var _physics_cache: Dictionary[String, Dictionary] = {}


func before() -> void:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	var feet := player.get_node(^"FeetShape") as CollisionShape2D
	_feet_shape = feet.shape
	_feet_offset = feet.transform
	player.free()


func test_every_entry_is_a_location_with_bounds_sorted_and_spawns() -> void:
	assert_array(_structure_problems(_registry(REGISTRY_PATH))).is_empty()


func test_every_door_and_exit_targets_a_registered_location_and_spawn() -> void:
	assert_array(_link_problems(_registry(REGISTRY_PATH))).is_empty()


func test_no_spawn_lies_inside_an_exit() -> void:
	var problems: Dictionary = await _physics_problems(REGISTRY_PATH)
	assert_array(problems["exit"]).is_empty()


func test_every_spawn_is_inside_bounds_and_clear_of_walls() -> void:
	var problems: Dictionary = await _physics_problems(REGISTRY_PATH)
	assert_array(problems["spawn"]).is_empty()


func test_every_interactable_has_free_floor_within_reach() -> void:
	var problems: Dictionary = await _physics_problems(REGISTRY_PATH)
	assert_array(problems["interactable"]).is_empty()


func test_every_spawn_and_exit_is_reachable_on_foot() -> void:
	var problems: Dictionary = await _physics_problems(REGISTRY_PATH)
	assert_array(problems["reach"]).is_empty()


func test_lint_reports_every_problem_in_a_broken_registry() -> void:
	var registry := _registry(BROKEN_REGISTRY_PATH)
	var structure := _structure_problems(registry)
	var links := _link_problems(registry)
	var physics: Dictionary = await _physics_problems(BROKEN_REGISTRY_PATH)
	var all: Array = Array(structure) + Array(links)
	for category: String in ["exit", "spawn", "interactable", "reach"]:
		all.append_array(physics[category])
	var text := "\n".join(PackedStringArray(all))
	for expected: String in [
		"loc_qa_missing_file: no scene",
		"loc_qa_not_a_location: not a Location",
		"loc_qa_wrong_id: location_id is loc_qa_broken",
		"loc_qa_bare: bounds have no area",
		"loc_qa_bare: no y-sorted Sorted node",
		"loc_qa_bare: no spawn points",
		"loc_qa_broken: Exits/ExitNowhere targets unregistered location loc_qa_unregistered",
		"loc_qa_broken: Sorted/DoorBadSpawn targets missing spawn loc_qa_broken/no_such_spawn",
		"loc_qa_broken: spawn in_exit is inside exit ExitNowhere",
		"loc_qa_broken: spawn in_wall: the feet overlap a wall",
		"loc_qa_broken: spawn outside is outside the bounds",
		"loc_qa_broken: Sorted/InspectBuried has no free floor within 24 px",
		"loc_qa_broken: Sorted/DoorBadSpawn has no collision shape",
		"loc_qa_broken: spawn outside is not reachable from start",
	]:
		assert_str(text).contains(expected)


# --- Checks -------------------------------------------------------------------------------------------

func _structure_problems(registry: LocationRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	for id: StringName in registry.scenes:
		var path: String = registry.scene_path(id)
		if not ResourceLoader.exists(path):
			problems.append("%s: no scene at %s" % [id, path])
			continue
		var node := (load(path) as PackedScene).instantiate()
		var location := node as Location
		if location == null:
			problems.append("%s: not a Location (%s)" % [id, path])
			node.free()
			continue
		if location.location_id != id:
			problems.append("%s: location_id is %s" % [id, location.location_id])
		if not location.bounds.has_area():
			problems.append("%s: bounds have no area" % id)
		var sorted := location.get_node_or_null(^"Sorted") as Node2D
		if sorted == null or not sorted.y_sort_enabled:
			problems.append("%s: no y-sorted Sorted node" % id)
		if _spawns(location).is_empty():
			problems.append("%s: no spawn points" % id)
		location.free()
	return problems


func _link_problems(registry: LocationRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	for id: StringName in registry.scenes:
		var location := _instance(registry, id)
		if location == null:
			continue
		for node: Node in location.find_children("*", "", true, false):
			if not (node is Door or node is Exit):
				continue
			var label: String = "%s: %s" % [id, location.get_path_to(node)]
			var target: StringName = node.get(&"target_location")
			var spawn: StringName = node.get(&"target_spawn")
			var target_location: Location = null
			if registry.has_location(target):
				target_location = _instance(registry, target)
			if target_location == null:
				problems.append("%s targets unregistered location %s" % [label, target])
				continue
			if target_location.get_spawn(spawn) == null:
				problems.append("%s targets missing spawn %s/%s" % [label, target, spawn])
			target_location.free()
		location.free()
	return problems


## Adds each location to the tree in turn (at the origin, alone in the physics space) and checks spawns,
## interactables and exits against the walls and the walkable floor.
func _physics_problems(registry_path: String) -> Dictionary:
	if _physics_cache.has(registry_path):
		return _physics_cache[registry_path]
	var result: Dictionary = {"exit": [], "spawn": [], "interactable": [], "reach": []}
	var registry := _registry(registry_path)
	for id: StringName in registry.scenes:
		var location := _instance(registry, id)
		if location == null:
			continue
		add_child(location)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check_location(id, location, result)
		remove_child(location)
		location.free()
	_physics_cache[registry_path] = result
	return result


func _check_location(id: StringName, location: Location, result: Dictionary) -> void:
	var space := location.get_world_2d().direct_space_state
	var bounds := Rect2(location.bounds)
	var spawns := _spawns(location)
	for spawn: SpawnPoint in spawns:
		var feet: Vector2 = spawn.global_position
		if not bounds.has_point(feet):
			result["spawn"].append("%s: spawn %s is outside the bounds" % [id, spawn.name])
		if not _feet_hits(space, feet, WORLD_MASK, false).is_empty():
			result["spawn"].append("%s: spawn %s: the feet overlap a wall" % [id, spawn.name])
		var exits: Array[Node] = _feet_hits(space, feet, TRIGGER_MASK, true)
		for exit: Node in _point_hits(space, feet):
			if exit not in exits:
				exits.append(exit)
		for exit: Node in exits:
			# M14: only exits count. A HintZone (agent G) shares the trigger layer and may cover a spawn on purpose
			# (hint_move is placed around the HQ's `rest` spawn, docs/quests/slice_world_hooks.md).
			if exit is HintZone:
				continue
			result["exit"].append("%s: spawn %s is inside exit %s" % [id, spawn.name, exit.name])
	if spawns.is_empty():
		return
	var floor_points := _flood(space, bounds, spawns[0].global_position)
	for spawn: SpawnPoint in spawns.slice(1):
		if not _near_any(floor_points, spawn.global_position, GRID):
			result["reach"].append("%s: spawn %s is not reachable from %s" % [id, spawn.name, spawns[0].name])
	var reached_exits: Dictionary[Node, bool] = {}
	for p: Vector2 in floor_points:
		for exit: Node in _feet_hits(space, p, TRIGGER_MASK, true):
			reached_exits[exit] = true
	for node: Node in location.find_children("*", "", true, false):
		var label: String = "%s: %s" % [id, location.get_path_to(node)]
		if node is Exit and not reached_exits.has(node):
			result["reach"].append("%s cannot be walked into" % label)
		if not node is Interactable:
			continue
		if not _has_shape(node):
			result["interactable"].append("%s has no collision shape" % label)
		var reach: float = InteractionTargeting.DEFAULT_REACH
		if not _near_any(floor_points, (node as Node2D).global_position, reach):
			result["interactable"].append("%s has no free floor within %d px" % [label, int(reach)])


## Walkable lattice points connected to `start` (4-neighbour flood fill).
func _flood(space: PhysicsDirectSpaceState2D, bounds: Rect2, start: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var seen: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		var p: Vector2 = start + Vector2(cell * GRID)
		if not bounds.has_point(p) or not _feet_hits(space, p, WORLD_MASK, false).is_empty():
			continue
		points.append(p)
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(cell + step):
				seen[cell + step] = true
				queue.append(cell + step)
	return points


func _feet_hits(space: PhysicsDirectSpaceState2D, feet: Vector2, mask: int, areas: bool) -> Array[Node]:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _feet_shape
	query.transform = Transform2D(0.0, feet) * _feet_offset
	query.collision_mask = mask
	query.collide_with_areas = areas
	query.collide_with_bodies = not areas
	var hits: Array[Node] = []
	for hit: Dictionary in space.intersect_shape(query, 32):
		if hit["collider"] not in hits:
			hits.append(hit["collider"])
	return hits


func _point_hits(space: PhysicsDirectSpaceState2D, point: Vector2) -> Array[Node]:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = TRIGGER_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hits: Array[Node] = []
	for hit: Dictionary in space.intersect_point(query, 32):
		hits.append(hit["collider"])
	return hits


func _near_any(points: PackedVector2Array, target: Vector2, distance: float) -> bool:
	for p: Vector2 in points:
		if p.distance_to(target) <= distance:
			return true
	return false


func _has_shape(node: Node) -> bool:
	for child: Node in node.get_children():
		if child is CollisionShape2D and (child as CollisionShape2D).shape != null:
			return true
	return false


func _spawns(location: Location) -> Array[SpawnPoint]:
	var spawns: Array[SpawnPoint] = []
	var parent := location.get_node_or_null(^"SpawnPoints")
	if parent != null:
		for child: Node in parent.get_children():
			if child is SpawnPoint:
				spawns.append(child as SpawnPoint)
	return spawns


func _registry(path: String) -> LocationRegistry:
	return load(path) as LocationRegistry


## The location for `id`, or null when it is missing or not a Location. Not in the tree.
func _instance(registry: LocationRegistry, id: StringName) -> Location:
	var path: String = registry.scene_path(id)
	if not ResourceLoader.exists(path):
		return null
	var node := (load(path) as PackedScene).instantiate()
	if node is Location:
		return node as Location
	node.free()
	return null
