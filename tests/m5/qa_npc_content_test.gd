extends GdUnitTestSuite
## QA M5: content lint for NPCs in the real locations. Extends the M4 lint (tests/m4/qa_content_lint_test.gd)
## without editing it: that lint finds walkable floor with the `world` layer only, so an NPC's body, which
## the player collides with (player.tscn mask = world | npc), is invisible to it, and an NpcHook always has
## "free floor within reach" there because the floor under the NPC's own feet counts.
##
## Here the floor is flood-filled with the player's real collision mask, so present NPCs are obstacles:
## - every NPC stands under the y-sorted `Sorted` node, inside the bounds, clear of walls, with a registered
##   character and a dialogue whose start title exists;
## - every NpcHook has reachable floor within the player's reach, NPCs included as obstacles;
## - no NPC cuts off a spawn, an exit or another interactable;
## - an absent NPC (PresenceCondition unmet) blocks no floor anywhere.
## The real content is checked with the Ferryman's flag both unset and set. The last test runs the same
## checks on a planted fixture (tests/m5/fixtures/qa_npc_broken_location.tscn) and expects every problem.

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const BROKEN_PATH := "res://tests/m5/fixtures/qa_npc_broken_location.tscn"
const PLAYER_SCENE := "res://actors/player/player.tscn"
const FERRYMAN_FLAG := &"flag_demo_ferryman_called"
const WORLD_MASK := 1
const TRIGGER_MASK := 1 << 7
## Lattice step in px, as in the M4 lint.
const GRID := 4

var _feet_shape: Shape2D
var _feet_offset: Transform2D
## The player's collision mask, read from player.tscn so the lint follows the real player.
var _player_mask: int = 0
var _characters: CharacterRegistry


func before() -> void:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	var feet := player.get_node(^"FeetShape") as CollisionShape2D
	_feet_shape = feet.shape
	_feet_offset = feet.transform
	_player_mask = player.collision_mask
	player.free()
	_characters = load(CharacterRegistry.PATH) as CharacterRegistry


func before_test() -> void:
	GameState.reset()


func after_test() -> void:
	GameState.reset()


func test_the_player_collides_with_npcs() -> void:
	# The rest of this suite only matters if NPC bodies block the player.
	assert_int(_player_mask & (1 << 2)).override_failure_message("player.tscn no longer collides with the npc layer").is_not_zero()


func test_the_real_content_has_npcs_to_check() -> void:
	var count: Array[int] = [0]
	await _each_real_location(func(_id: StringName, location: Location) -> void:
		count[0] += _npcs(location).size())
	# The yard's two, and the HQ's demo recruit (M10). M13 (plan H9, a content count pin): the slice adds Ida at the
	# HQ, Hanne and Bram on the quay, and Ida and the Factor in the warehouse, so 8. M14 adds Hanne at the HQ stove
	# (her briefing, plan §4C G7) and the quay's four townsfolk (lamplighter, fishwife, two dockhands; §4B F5): 13.
	assert_int(count[0]).is_equal(13)


func test_every_npc_is_placed_and_wired_correctly() -> void:
	for flag_set: bool in [false, true]:
		_set_ferryman(flag_set)
		var problems := await _real_problems(&"placement")
		assert_array(problems).override_failure_message("flag %s:\n%s" % [flag_set, "\n".join(problems)]).is_empty()


func test_every_npc_can_be_talked_to_from_reachable_floor() -> void:
	_set_ferryman(true)
	var problems := await _real_problems(&"talk")
	assert_array(problems).override_failure_message("\n".join(problems)).is_empty()


func test_npcs_cut_off_no_spawn_exit_or_interactable() -> void:
	for flag_set: bool in [false, true]:
		_set_ferryman(flag_set)
		var problems := await _real_problems(&"blocked")
		assert_array(problems).override_failure_message("flag %s:\n%s" % [flag_set, "\n".join(problems)]).is_empty()


func test_an_absent_ferryman_blocks_no_floor_anywhere() -> void:
	_set_ferryman(false)
	var problems := await _real_problems(&"absent")
	assert_array(problems).override_failure_message("\n".join(problems)).is_empty()
	# And the check is not vacuous: the Ferryman really is absent in the yard.
	var absent: Array[String] = []
	await _each_real_location(func(_id: StringName, location: Location) -> void:
		for npc: Npc in _npcs(location):
			if not _is_present(npc):
				absent.append(String(npc.name)))
	# M13 (plan H9, a content pin): with no story state the slice's gated NPCs are absent too: Ida at the HQ (not
	# yet a candidate) and Bram on the quay (the captives not yet freed). M14 (§4C G7): Hanne at the HQ stove waits
	# only while her briefing is pending, a flag New Game sets, so with no story state she is absent as well.
	assert_array(absent).contains_exactly_in_any_order(["Ferryman", "Ida", "Bram", "HanneHq"])


func test_a_present_ferryman_does_block_floor() -> void:
	# The other side of the absent check: present, the Ferryman's body is an obstacle on the npc layer.
	_set_ferryman(true)
	var blocked: Array[bool] = [false]
	await _each_real_location(func(_id: StringName, location: Location) -> void:
		for npc: Npc in _npcs(location):
			if npc.name == &"Ferryman":
				var space := location.get_world_2d().direct_space_state
				blocked[0] = not _feet_hits(space, npc.global_position, 1 << 2).is_empty())
	assert_bool(blocked[0]).is_true()


func test_lint_reports_every_planted_npc_problem() -> void:
	var location := (load(BROKEN_PATH) as PackedScene).instantiate() as Location
	add_child(location)
	await _settle()
	var all: Array[String] = []
	for category: StringName in [&"placement", &"talk", &"blocked"]:
		all.append_array(_check(&"loc_qa_npc_broken", location, category))
	remove_child(location)
	location.free()
	var text := "\n".join(PackedStringArray(all))
	for expected: String in [
		"loc_qa_npc_broken: Unsorted is not under the y-sorted Sorted node",
		"loc_qa_npc_broken: Sorted/InWall: the feet overlap a wall",
		"loc_qa_npc_broken: Sorted/NoTitle: dialogue has no title 'no_such_title'",
		"loc_qa_npc_broken: Sorted/Boxed/NpcHook has no reachable floor within 24 px",
		"loc_qa_npc_broken: Sorted/InWall/NpcHook has no reachable floor within 24 px",
		"loc_qa_npc_broken: spawn far is cut off from start",
		"loc_qa_npc_broken: Exits/ExitEast cannot be walked into",
	]:
		assert_str(text).contains(expected)
	# The control: the doorman is the only thing between start and the exit.
	assert_str(text).not_contains("Sorted/Doorman/NpcHook has no reachable floor")


# --- Checks ---------------------------------------------------------------------------------------------

func _real_problems(category: StringName) -> Array[String]:
	var problems: Array[String] = []
	await _each_real_location(func(id: StringName, location: Location) -> void:
		problems.append_array(_check(id, location, category)))
	return problems


## Adds each real location to the tree in turn, alone at the origin, and calls `visit(id, location)`.
func _each_real_location(visit: Callable) -> void:
	var registry := load(REGISTRY_PATH) as LocationRegistry
	for id: StringName in registry.scenes:
		var location := (load(registry.scene_path(id)) as PackedScene).instantiate() as Location
		add_child(location)
		await _settle()
		visit.call(id, location)
		remove_child(location)
		location.free()


func _check(id: StringName, location: Location, category: StringName) -> Array[String]:
	var problems: Array[String] = []
	var space := location.get_world_2d().direct_space_state
	var bounds := Rect2(location.bounds)
	var spawns := _spawns(location)
	var start: Vector2 = spawns[0].global_position if not spawns.is_empty() else Vector2.ZERO
	match category:
		&"placement":
			for npc: Npc in _npcs(location):
				problems.append_array(_placement_problems(id, location, npc, space, bounds))
		&"talk":
			var floor_points := _flood(space, bounds, start, _player_mask)
			for npc: Npc in _npcs(location):
				var hook := npc.get_hook()
				if hook == null or not _is_present(npc):
					continue
				if not _near_any(floor_points, hook.global_position, InteractionTargeting.DEFAULT_REACH):
					problems.append("%s: %s has no reachable floor within %d px"
							% [id, location.get_path_to(hook), int(InteractionTargeting.DEFAULT_REACH)])
		&"blocked":
			var floor_points := _flood(space, bounds, start, _player_mask)
			for spawn: SpawnPoint in spawns.slice(1):
				if not _near_any(floor_points, spawn.global_position, GRID):
					problems.append("%s: spawn %s is cut off from %s" % [id, spawn.name, spawns[0].name])
			var reached: Dictionary[Node, bool] = {}
			for p: Vector2 in floor_points:
				for exit: Node in _area_hits(space, p):
					reached[exit] = true
			for node: Node in location.find_children("*", "", true, false):
				var label: String = "%s: %s" % [id, location.get_path_to(node)]
				if node is Exit and not reached.has(node):
					problems.append("%s cannot be walked into" % label)
				if node is Interactable and not node is NpcHook \
						and not _near_any(floor_points, (node as Node2D).global_position, InteractionTargeting.DEFAULT_REACH):
					problems.append("%s is cut off by an NPC (no reachable floor within reach)" % label)
		&"absent":
			# Present NPCs are excluded, so only what is left on the npc layer (an absent NPC) could differ.
			var present: Array[RID] = []
			for npc: Npc in _npcs(location):
				if _is_present(npc):
					present.append(npc.get_rid())
			# M8: enemies (layer `enemy`) also block the player, but this check is about absent NPCs only.
			var with_absent := _flood(space, bounds, start, _player_mask & ~CombatLayers.ENEMY, present)
			var without := _flood(space, bounds, start, WORLD_MASK)
			if with_absent != without:
				problems.append("%s: absent NPCs block %d floor points" % [id, without.size() - with_absent.size()])
			for npc: Npc in _npcs(location):
				if _is_present(npc):
					continue
				if npc.collision_layer != 0 or npc.visible:
					problems.append("%s: absent %s is still visible or collidable" % [id, npc.name])
				if npc.get_hook() != null and npc.get_hook().enabled:
					problems.append("%s: absent %s can still be talked to" % [id, npc.name])
	return problems


func _placement_problems(id: StringName, location: Location, npc: Npc, space: PhysicsDirectSpaceState2D,
		bounds: Rect2) -> Array[String]:
	var problems: Array[String] = []
	var label: String = "%s: %s" % [id, location.get_path_to(npc)]
	var sorted := location.get_node_or_null(^"Sorted") as Node2D
	if sorted == null or npc.get_parent() != sorted or not sorted.y_sort_enabled:
		problems.append("%s is not under the y-sorted Sorted node" % label)
	if not bounds.has_point(npc.global_position):
		problems.append("%s: the feet are outside the bounds" % label)
	if not _feet_hits(space, npc.global_position, WORLD_MASK).is_empty():
		problems.append("%s: the feet overlap a wall" % label)
	if npc.character == null or not _characters.has(npc.character.id):
		problems.append("%s: character is missing or not in the character registry" % label)
	var dialogue := npc.dialogue as DialogueResource
	if dialogue == null:
		problems.append("%s: no dialogue" % label)
	elif not npc.dialogue_start.is_empty() and not dialogue.cues.has(npc.dialogue_start):
		problems.append("%s: dialogue has no title '%s'" % [label, npc.dialogue_start])
	var hook := npc.get_hook()
	if hook == null or hook.character_id != (npc.character.id if npc.character != null else &""):
		problems.append("%s: the NpcHook is missing or not wired to the character" % label)
	return problems


## Walkable lattice points connected to `start` (4-neighbour flood fill), with `mask` as obstacles.
func _flood(space: PhysicsDirectSpaceState2D, bounds: Rect2, start: Vector2, mask: int,
		exclude: Array[RID] = []) -> PackedVector2Array:
	var points := PackedVector2Array()
	var seen: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		var p: Vector2 = start + Vector2(cell * GRID)
		if not bounds.has_point(p) or not _feet_hits(space, p, mask, exclude).is_empty():
			continue
		points.append(p)
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(cell + step):
				seen[cell + step] = true
				queue.append(cell + step)
	return points


## Bodies on `mask`, except `exclude`, that the player's feet shape at `feet` would touch.
func _feet_hits(space: PhysicsDirectSpaceState2D, feet: Vector2, mask: int, exclude: Array[RID] = []) -> Array:
	var query := PhysicsShapeQueryParameters2D.new()
	query.exclude = exclude
	query.shape = _feet_shape
	query.transform = Transform2D(0.0, feet) * _feet_offset
	query.collision_mask = mask
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_shape(query, 8)


## Exits the player's feet at `feet` would enter.
func _area_hits(space: PhysicsDirectSpaceState2D, feet: Vector2) -> Array[Node]:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _feet_shape
	query.transform = Transform2D(0.0, feet) * _feet_offset
	query.collision_mask = TRIGGER_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hits: Array[Node] = []
	for hit: Dictionary in space.intersect_shape(query, 8):
		hits.append(hit["collider"] as Node)
	return hits


func _near_any(points: PackedVector2Array, target: Vector2, distance: float) -> bool:
	for p: Vector2 in points:
		if p.distance_to(target) <= distance:
			return true
	return false


func _npcs(location: Location) -> Array[Npc]:
	var npcs: Array[Npc] = []
	for node: Node in location.find_children("*", "", true, false):
		if node is Npc:
			npcs.append(node as Npc)
	return npcs


func _is_present(npc: Npc) -> bool:
	var condition := npc.get_node_or_null(^"PresenceCondition") as PresenceCondition
	return condition == null or condition.is_present()


func _spawns(location: Location) -> Array[SpawnPoint]:
	var spawns: Array[SpawnPoint] = []
	var parent := location.get_node_or_null(^"SpawnPoints")
	if parent != null:
		for child: Node in parent.get_children():
			if child is SpawnPoint:
				spawns.append(child as SpawnPoint)
	return spawns


func _set_ferryman(present: bool) -> void:
	if present:
		GameState.set_flag(FERRYMAN_FLAG)
	else:
		GameState.clear_flag(FERRYMAN_FLAG)


## PresenceCondition's first check waits for the parent's ready; physics needs a step for new bodies.
func _settle() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
