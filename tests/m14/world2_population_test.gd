extends GdUnitTestSuite
## M14 world, F5 (owner, 2026-11-08; plan §4B): the slice is populated with believable people, and the new feeding
## opportunities are hostiles whose presence the story explains, never townsfolk.
## - Townsfolk on the quay (the lamplighter, a fishwife, two dockhands off shift) are framed Npcs with a line each, and
##   cannot be fed on: nothing in them is a Feedable or a Hurtbox, and in every slice location every Feedable belongs
##   to an Enemy.
## - Sable's night crew in the warehouse (the tallyman, the loader) are guards (a sight cone: they can be passed or taken
##   from behind), framed, with feeding amounts, and each its own down flag (`absent_when_flag`, unique in the slice):
##   feeding and a combat death record only that flag (Q-59: no choice tag; the keepers' rule); once it is set the enemy
##   is absent on arrival (no farming by reloading).
## - Each is a fight of its own, never a third man in the tuned hold fight: its alarm reaches no other enemy anywhere on
##   either beat, and no point of its beat is within a keeper's all-round notice plus a melee step.
## - No spawn is ever inside one of their cones, anywhere on their beat (arriving is never an instant alarm).
## (No quay hostile was added: the yard guards' alarm covers 400 px, so any lookout near the gate would join the gate
## fight; build_slice_docks.gd says so.)
## The last test breaks a location and expects the checks to report it.

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const DOCKS := &"loc_slice_docks"
const WAREHOUSE := &"loc_slice_warehouse"
const LOCATIONS: Array[StringName] = [&"loc_demo_hq", DOCKS, WAREHOUSE]
const TOWNSFOLK: Array[String] = ["Lamplighter", "Fishwife", "DockhandA", "DockhandB"]
## name: [location, down flag, feed consequence, defeat consequence, extra flags the defeat sets]
## A keeper notices Adrian within its aggro range all round; a fight beside a crewman needs a step more.
const MELEE_STEP := 24.0
const HOSTILES: Dictionary[String, Array] = {
	"Tallyman": [WAREHOUSE, &"flag_slice_tallyman_down", &"csq_slice_tallyman_down", &"csq_slice_tallyman_down", []],
	"Loader": [WAREHOUSE, &"flag_slice_loader_down", &"csq_slice_loader_down", &"csq_slice_loader_down", []],
}


func before_test() -> void:
	GameState.reset()
	GameState.set_flag(&"flag_slice_active")


func after_test() -> void:
	GameState.reset()


func test_townsfolk_are_people_with_a_line_and_can_never_be_fed_on() -> void:
	var docks := _instance(DOCKS)
	var problems := townsfolk_problems(docks)
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()
	docks.free()


func test_only_enemies_can_be_fed_on_anywhere_in_the_slice() -> void:
	var problems := PackedStringArray()
	for id: StringName in LOCATIONS:
		var location := _instance(id)
		problems.append_array(feedable_problems(location))
		location.free()
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_the_new_hostiles_are_explained_guards_that_stay_down() -> void:
	var problems := PackedStringArray()
	for id: StringName in [DOCKS, WAREHOUSE]:
		var location := _instance(id)
		problems.append_array(hostile_problems(location))
		problems.append_array(spawn_problems(location))
		problems.append_array(separation_problems(location))
		location.free()
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_a_downed_hostile_is_absent_when_the_location_is_entered_again() -> void:
	for name: String in HOSTILES:
		var spec: Array = HOSTILES[name]
		GameState.reset()
		GameState.set_flag(&"flag_slice_active")
		var location := await _entered(spec[0] as StringName)
		var enemy := location.find_child(name, true, false) as Enemy
		assert_bool(enemy.is_absent()).override_failure_message("%s absent before" % name).is_false()
		assert_bool(enemy.get_feedable().is_in_group(Feedable.GROUP)).is_true()
		_leave(location)
		assert_bool(GameState.apply_consequence(spec[2] as StringName, &"m14_world2_test")).is_true()
		location = await _entered(spec[0] as StringName)  # an absent enemy frees itself on entering (Enemy)
		assert_object(location.find_child(name, true, false)).override_failure_message(
				"%s back after feeding and re-entering" % name).is_null()
		for feedable: Node in get_tree().get_nodes_in_group(Feedable.GROUP):
			assert_bool(location.is_ancestor_of(feedable) and String(feedable.get_parent().name) == name) \
					.override_failure_message("%s can be fed on again" % name).is_false()
		_leave(location)


func test_the_checks_report_a_broken_population() -> void:
	var docks := _instance(DOCKS)
	var stray := Feedable.new()
	stray.name = "StrayFeedable"
	docks.find_child("Fishwife", true, false).add_child(stray)
	var warehouse := _instance(WAREHOUSE)
	var loader := warehouse.find_child("Loader", true, false) as Guard
	loader.absent_when_flag = &"flag_slice_tallyman_down"
	loader.feed_health_gain = 0
	loader.alarm_radius = 160.0
	loader.patrol_points = PackedVector2Array([Vector2(64, 100), Vector2(330, 204)])
	var problems := "\n".join(townsfolk_problems(docks) + feedable_problems(docks) + hostile_problems(warehouse)
			+ spawn_problems(warehouse) + separation_problems(warehouse))
	for expected: String in [
		"Fishwife has a Feedable",
		"StrayFeedable is a Feedable outside an enemy",
		"Loader shares its down flag flag_slice_tallyman_down with Tallyman",
		"Loader restores no Health",
		"spawn front is in Loader's cone",
		"Loader's alarm reaches KeeperWest",
		"Loader's beat comes within KeeperWest's notice",
	]:
		assert_str(problems).contains(expected)
	docks.free()
	warehouse.free()


# --- Checks ---------------------------------------------------------------------------------------------

static func townsfolk_problems(docks: Location) -> PackedStringArray:
	var problems := PackedStringArray()
	for name: String in TOWNSFOLK:
		var npc := docks.find_child(name, true, false) as Npc
		if npc == null:
			problems.append("%s is not on the quay as an Npc" % name)
			continue
		if npc.frames == null:
			problems.append("%s has no frames" % name)
		if npc.character == null or npc.dialogue == null or npc.dialogue_start.is_empty():
			problems.append("%s has nothing to say" % name)
		for node: Node in npc.find_children("*", "", true, false):
			if node is Feedable:
				problems.append("%s has a Feedable" % name)
			if node is Hurtbox:
				problems.append("%s has a Hurtbox" % name)
	return problems


static func feedable_problems(location: Location) -> PackedStringArray:
	var problems := PackedStringArray()
	for node: Node in location.find_children("*", "", true, false):
		if not node is Feedable:
			continue
		var owner_node: Node = node.get_parent()
		while owner_node != null and owner_node != location and not owner_node is Enemy:
			owner_node = owner_node.get_parent()
		if not owner_node is Enemy:
			problems.append("%s: %s is a Feedable outside an enemy" % [location.location_id, node.name])
	return problems


static func hostile_problems(location: Location) -> PackedStringArray:
	var problems := PackedStringArray()
	var flags: Dictionary[StringName, String] = {}
	var enemies: Array[Enemy] = []
	for node: Node in location.find_children("*", "", true, false):
		if node is Enemy:
			enemies.append(node as Enemy)
	for enemy: Enemy in enemies:
		if enemy.absent_when_flag != &"" and flags.has(enemy.absent_when_flag):
			problems.append("%s shares its down flag %s with %s" % [enemy.name, enemy.absent_when_flag,
					flags[enemy.absent_when_flag]])
		flags[enemy.absent_when_flag] = String(enemy.name)
	for name: String in HOSTILES:
		var spec: Array = HOSTILES[name]
		if spec[0] != location.location_id:
			continue
		var enemy := location.find_child(name, true, false) as Enemy
		if not enemy is Guard:
			problems.append("%s is not a guard in %s" % [name, location.location_id])
			continue
		if enemy.frames == null:
			problems.append("%s has no frames" % name)
		if enemy.feed_health_gain <= 0:
			problems.append("%s restores no Health" % name)
		if enemy.absent_when_flag != spec[1]:
			problems.append("%s stays down by %s, not %s" % [name, enemy.absent_when_flag, spec[1]])
		if (enemy as Guard).patrol_points.size() == 1:
			problems.append("%s has a one-point patrol" % name)
		problems.append_array(_consequence_problems(name, enemy.feed_consequence, spec[2], [spec[1]]))
		var defeat_flags: Array = [spec[1]]
		defeat_flags.append_array(spec[4] as Array)
		problems.append_array(_consequence_problems(name, enemy.defeat_consequence, spec[3], defeat_flags))
	return problems


## The consequence `actual` is `expected`, and sets exactly `flags`: no choice tag, nothing else.
static func _consequence_problems(name: String, actual: StringName, expected: StringName, flags: Array
		) -> PackedStringArray:
	var problems := PackedStringArray()
	if actual != expected:
		problems.append("%s records %s, not %s" % [name, actual, expected])
		return problems
	var consequence := (load(ConsequenceRegistry.PATH) as ConsequenceRegistry).find(actual)
	if consequence == null:
		problems.append("%s: %s is not registered" % [name, actual])
		return problems
	var set_flags: Array = []
	for effect: StoryEffectData in consequence.story_effects:
		if effect.type != StoryEffectData.Type.SET_FLAG:
			problems.append("%s: %s does more than set flags (a choice tag?)" % [name, actual])
		set_flags.append(effect.subject)
	set_flags.sort()
	var want := flags.duplicate()
	want.sort()
	if set_flags != want:
		problems.append("%s: %s sets %s, expected %s" % [name, actual, set_flags, want])
	return problems


## Each new hostile fights alone: its alarm (from anywhere on its beat) reaches no other enemy (anywhere on theirs), and
## no point of its beat is within a keeper's (a brawler's) all-round notice plus a melee step.
static func separation_problems(location: Location) -> PackedStringArray:
	var problems := PackedStringArray()
	var enemies: Array[Enemy] = []
	for node: Node in location.find_children("*", "", true, false):
		if node is Enemy:
			enemies.append(node as Enemy)
	for name: String in HOSTILES:
		if HOSTILES[name][0] != location.location_id:
			continue
		var guard := location.find_child(name, true, false) as Guard
		if guard == null:
			continue
		var beat := _beat(guard)
		for other: Enemy in enemies:
			if other == guard:
				continue
			var gap: float = _closest(beat, _beat(other))
			if gap <= guard.alarm_radius:
				problems.append("%s's alarm reaches %s (%d px)" % [name, other.name, roundi(gap)])
			if not other is Guard and gap <= other.aggro_range + MELEE_STEP:
				problems.append("%s's beat comes within %s's notice (%d px)" % [name, other.name, roundi(gap)])
	return problems


## Where an enemy walks: its patrol, or the point where it stands.
static func _beat(enemy: Enemy) -> PackedVector2Array:
	var guard := enemy as Guard
	if guard != null and not guard.patrol_points.is_empty():
		return guard.patrol_points
	return PackedVector2Array([enemy.position])


## The least distance between two beats (as segments; a single point is a beat of its own).
static func _closest(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best: float = INF
	for i: int in a.size():
		var a1: Vector2 = a[i]
		var a2: Vector2 = a[(i + 1) % a.size()]
		for j: int in b.size():
			var b1: Vector2 = b[j]
			var b2: Vector2 = b[(j + 1) % b.size()]
			for pair: Array in [[a1, b1, b2], [a2, b1, b2], [b1, a1, a2], [b2, a1, a2]]:
				var point: Vector2 = pair[0]
				best = minf(best, point.distance_to(Geometry2D.get_closest_point_to_segment(point, pair[1], pair[2])))
	return best


## Every spawn stays out of each new hostile's cone (its range plus a step) everywhere on its beat, facing either way.
static func spawn_problems(location: Location) -> PackedStringArray:
	var problems := PackedStringArray()
	for name: String in HOSTILES:
		if HOSTILES[name][0] != location.location_id:
			continue
		var guard := location.find_child(name, true, false) as Guard
		if guard == null:
			continue
		var reach: float = guard.get_node(^"SightCone").get(&"range_px") + 12.0
		var beat := guard.patrol_points if not guard.patrol_points.is_empty() else PackedVector2Array([guard.position])
		for spawn: Node in location.find_children("*", "SpawnPoint", true, false):
			var at: Vector2 = (spawn as Node2D).position
			for i: int in beat.size():
				var a: Vector2 = beat[i]
				var b: Vector2 = beat[(i + 1) % beat.size()]
				if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) <= reach:
					problems.append("spawn %s is in %s's cone" % [spawn.name, name])
					break
	return problems


# --- Helpers --------------------------------------------------------------------------------------------

func _instance(id: StringName) -> Location:
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(id)
	return (load(path) as PackedScene).instantiate() as Location


func _entered(id: StringName) -> Location:
	var location := _instance(id)
	add_child(location)
	await get_tree().process_frame
	await get_tree().process_frame
	return location


func _leave(location: Location) -> void:
	remove_child(location)
	location.free()
