extends GdUnitTestSuite
## M14 addendum 4 (H1, H4; agent L): every authored walk in the built slice locations is clear of the furniture. An
## Npc on a route moves by `position` (it never slides), so a leg through a solid prop would walk through it. Each leg
## is swept with the Npc's own feet capsule against `world`: an NpcRoutine's legs between its stops (round the loop),
## and a PresenceCondition's way out from where it stands and from every stop of its routine, then along the path,
## and its way in. The last test breaks a leg on purpose and expects the sweep to catch it.

const LOCATIONS: Array[String] = ["res://world/locations/demo/hq.tscn", "res://world/locations/slice/docks.tscn",
		"res://world/locations/slice/warehouse.tscn"]
## The Npc's feet (npc.tscn): a capsule of radius 3 and height 10 on its side, centred 3 px above the origin.
const FEET_RADIUS := 3.0
const FEET_HEIGHT := 10.0
const FEET_CENTRE := Vector2(0, -3)


func before_test() -> void:
	GameState.reset()
	GameState.set_flag(&"flag_slice_active")


func after_test() -> void:
	GameState.reset()


func test_every_authored_walk_is_clear_of_the_furniture() -> void:
	var problems := PackedStringArray()
	var walks: int = 0
	for path: String in LOCATIONS:
		var location := (load(path) as PackedScene).instantiate() as Node2D
		add_child(location)
		await get_tree().physics_frame
		await get_tree().physics_frame
		for leg: Array in legs(location):
			walks += 1
			if not clear(location, leg[1] as Vector2, leg[2] as Vector2):
				problems.append("%s: %s from %s to %s is blocked" % [path.get_file(), leg[0], leg[1], leg[2]])
		location.free()
	assert_int(walks).override_failure_message("no walks found: the builders placed none").is_greater(10)
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_the_sweep_catches_a_leg_through_a_wall() -> void:
	var location := (load(LOCATIONS[0]) as PackedScene).instantiate() as Node2D
	add_child(location)
	await get_tree().physics_frame
	await get_tree().physics_frame
	# Through the HQ's fireplace (its blocker), which nobody may walk through.
	assert_bool(clear(location, Vector2(80, 70), Vector2(160, 54))).is_false()
	location.free()


## [label, from, to] in the location's space, for every authored walk in `location`.
static func legs(location: Node2D) -> Array[Array]:
	var found: Array[Array] = []
	for node: Node in location.find_children("*", "Npc", true, false):
		var npc := node as Npc
		var stops := PackedVector2Array()
		for child: Node in npc.get_children():
			if child is NpcRoutine:
				stops = (child as NpcRoutine).stops
				for i: int in stops.size():
					found.append(["%s's routine" % npc.name, stops[i], stops[(i + 1) % stops.size()]])
		for child: Node in npc.get_children():
			var presence := child as PresenceCondition
			if presence == null or presence is StoryExit:
				continue
			var out := presence.leave_path
			if not out.is_empty():
				var starts := PackedVector2Array([npc.position])
				starts.append_array(stops)
				for start: Vector2 in starts:
					found.append(["%s's way out" % npc.name, start, out[0]])
				for i: int in out.size() - 1:
					found.append(["%s's way out" % npc.name, out[i], out[i + 1]])
			var way_in := presence.arrive_path
			for i: int in way_in.size() - 1:
				found.append(["%s's way in" % npc.name, way_in[i], way_in[i + 1]])
	return found


## True when the feet capsule can sweep from `from` to `to` (location coordinates) without touching `world`.
static func clear(location: Node2D, from: Vector2, to: Vector2) -> bool:
	var capsule := CapsuleShape2D.new()
	capsule.radius = FEET_RADIUS
	capsule.height = FEET_HEIGHT
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = capsule
	query.collision_mask = CombatLayers.WORLD
	query.transform = Transform2D(PI / 2.0, location.to_global(from + FEET_CENTRE))
	query.motion = location.to_global(to) - location.to_global(from)
	var space := location.get_world_2d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return false
	var cast: PackedFloat32Array = space.cast_motion(query)
	return cast.size() == 2 and cast[0] >= 1.0
