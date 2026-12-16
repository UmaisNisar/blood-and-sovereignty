extends GdUnitTestSuite
## M13 world (plan H4; design note beat 4): the Lowtown quay's gate yard. Two Sable quay guards (guard.tscn) patrol
## it; a patient player can time a crossing from the gate to the cargo door behind both, and timing matters (some
## moments are seen); a cone or a hit alarms both (the alarm reaches every point of both patrols). The quay guards
## record their own `csq_slice_quay_guard_{a,b}_fought` on a combat death and on feeding only their down flag, no choice
## tag (Q-59; M14: each stays gone once down). No spawn is ever inside
## a cone.
##
## The crossing is simulated with the guards' own rules, not the physics: PatrolRoute (the patrol, the pauses),
## the guard's facing (its walk direction; kept while it pauses) and SightCone.covers' wedge (range and half
## angle widened by BODY_MARGIN), with the player walking at 90 % of his top speed along the gate-to-door path.
## Walls are ignored (the fence and the crates only ever hide more), so a crossing found safe here is safe in the
## game. The last test breaks the patrols and expects each check to report it.

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const PLAYER_SCENE := "res://actors/player/player.tscn"
const GUARD_SCENE := "res://actors/enemies/guard.tscn"
const DOCKS := &"loc_slice_docks"
## M14 (lead; agents B, C): each guard has its own consequences, which also set its down flag (it stays gone).
const DEFEATS: Dictionary[String, StringName] = {"QuayGuard": &"csq_slice_quay_guard_a_fought",
		"QuayGuard2": &"csq_slice_quay_guard_b_fought"}
const FEEDS: Dictionary[String, StringName] = {"QuayGuard": &"csq_slice_quay_guard_a_fed",
		"QuayGuard2": &"csq_slice_quay_guard_b_fed"}
const STEP := 1.0 / 60.0
## The way across: outside the fence at the gate, through it, then to the cargo door's point of use.
const PATH: Array[Vector2] = [Vector2(848, 274), Vector2(848, 232), Vector2(976, 124)]
const WALK_FRACTION := 0.9
## A human needs a window, not an instant: at least this long of consecutive safe start times.
const MIN_WINDOW_SECONDS := 1.0

var _walk_speed: float = 0.0


func before() -> void:
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_walk_speed = player.max_speed * WALK_FRACTION
	player.free()


func test_two_quay_guards_alarm_each_other_and_record_only_a_fight() -> void:
	var docks := _docks()
	var problems := guard_problems(docks)
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()
	docks.free()


func test_a_patient_player_can_time_the_crossing_and_timing_matters() -> void:
	var docks := _docks()
	var result := crossing(_guards(docks), _walk_speed)
	print("WORLD_SLICE stealth: %d of %d start times safe, longest window %.1f s (walk %.1f px/s)"
			% [result["safe"], result["total"], result["window"], _walk_speed])
	var problems := crossing_problems(result)
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()
	docks.free()


func test_no_spawn_is_ever_inside_a_cone() -> void:
	var docks := _docks()
	var problems := spawn_problems(docks)
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()
	docks.free()


func test_the_checks_report_broken_patrols() -> void:
	var found := PackedStringArray()
	# Both guards walking together on one line, facing the crossing all the time: no safe moment.
	var docks := _docks()
	var guards := _guards(docks)
	guards[0].patrol_points = PackedVector2Array([Vector2(976, 150), Vector2(848, 200)])
	guards[1].patrol_points = PackedVector2Array([Vector2(848, 200), Vector2(976, 150)])
	guards[1].alarm_radius = 10.0
	guards[1].defeat_consequence = &""
	found.append_array(crossing_problems(crossing(guards, _walk_speed)))
	found.append_array(guard_problems(docks))
	found.append_array(spawn_problems(docks))
	docks.free()
	# Guards far off in the yard's corners, never near the path: no timing needed.
	docks = _docks()
	guards = _guards(docks)
	guards[0].patrol_points = PackedVector2Array([Vector2(1088, 120), Vector2(1088, 130)])
	guards[1].patrol_points = PackedVector2Array([Vector2(1080, 120), Vector2(1080, 130)])
	found.append_array(crossing_problems(crossing(guards, _walk_speed)))
	docks.free()
	var text := "\n".join(found)
	for expected: String in [
		"no safe window",
		"every start time is safe",
		"QuayGuard2's alarm (10 px) does not reach",
		"QuayGuard2 records '' on defeat",
		"spawn warehouse_front is inside QuayGuard",
	]:
		assert_str(text).contains(expected)


# --- Checks ---------------------------------------------------------------------------------------------

## Two guards; each records DEFEAT on a combat death and nothing when fed on; each one's alarm reaches the other
## from anywhere on both patrols.
static func guard_problems(docks: Location) -> PackedStringArray:
	var problems := PackedStringArray()
	var guards := _guards(docks)
	if guards.size() != 2:
		problems.append("%s: %d quay guards; expected two" % [docks.location_id, guards.size()])
		return problems
	for guard: Guard in guards:
		if guard.scene_file_path != GUARD_SCENE:
			problems.append("%s is not a guard.tscn" % guard.name)
		var defeat: StringName = DEFEATS.get(String(guard.name), &"")
		if guard.defeat_consequence != defeat:
			problems.append("%s records '%s' on defeat, not %s" % [guard.name, guard.defeat_consequence, defeat])
		var feed: StringName = FEEDS.get(String(guard.name), &"")
		if guard.feed_consequence != feed:
			problems.append("%s records '%s' when fed on, not %s" % [guard.name, guard.feed_consequence, feed])
		# Q-59: feeding on a hostile human records no moral choice tag (M14: only the guard's down flag).
		var fed: ConsequenceData = (load(ConsequenceRegistry.PATH) as ConsequenceRegistry).find(guard.feed_consequence)
		if fed == null:
			problems.append("%s's feeding consequence %s is not registered" % [guard.name, guard.feed_consequence])
		else:
			for effect: StoryEffectData in fed.story_effects:
				if effect.type == StoryEffectData.Type.RECORD_CHOICE:
					problems.append("%s's feeding records the choice tag %s (Q-59: none)" % [guard.name, effect.subject])
		if guard.patrol_points.size() < 2:
			problems.append("%s has no patrol" % guard.name)
		var other: Guard = guards[1] if guard == guards[0] else guards[0]
		var farthest: float = 0.0
		for a: Vector2 in guard.patrol_points:
			for b: Vector2 in other.patrol_points:
				farthest = maxf(farthest, a.distance_to(b))
		if farthest > guard.alarm_radius:
			problems.append("%s's alarm (%d px) does not reach %s (%d px away)" % [guard.name, int(guard.alarm_radius),
					other.name, roundi(farthest)])
	return problems


## No spawn, and not the place to wait by the gate, is inside any guard's cone at any moment of its patrol.
func spawn_problems(docks: Location) -> PackedStringArray:
	var problems := PackedStringArray()
	var tracks := _tracks(_guards(docks, true), 1)
	var places: Dictionary[String, Vector2] = {"the place to wait by the gate": PATH[0]}
	for spawn: Node in docks.get_node(^"SpawnPoints").get_children():
		places["spawn %s" % spawn.name] = (spawn as Node2D).position
	for place: String in places:
		for track: Dictionary in tracks:
			for frame: int in (track["positions"] as PackedVector2Array).size():
				if _covers(track, frame, places[place]):
					problems.append("%s is inside %s's cone" % [place, track["name"]])
					break
	return problems


## Tries the walk from every start time (every 0.1 s) over one full patrol cycle: how many are never seen, and the
## longest run of consecutive safe start times, in seconds.
func crossing(guards: Array[Guard], speed: float) -> Dictionary:
	var walk := PackedVector2Array()  # the walker's feet per frame
	var at: Vector2 = PATH[0]
	walk.append(at)
	for i: int in range(1, PATH.size()):
		while at.distance_to(PATH[i]) > 0.0:
			at = at.move_toward(PATH[i], speed * STEP)
			walk.append(at)
	var period: int = _period_frames(guards)
	var tracks := _tracks(guards, 2 + ceili(float(walk.size()) / period))
	var safe: int = 0
	var total: int = 0
	var run: int = 0
	var best: int = 0
	for start: int in range(0, period, 6):
		total += 1
		var seen: bool = false
		for f: int in walk.size():
			for track: Dictionary in tracks:
				if _covers(track, start + f, walk[f]):
					seen = true
					break
			if seen:
				break
		if seen:
			run = 0
		else:
			safe += 1
			run += 1
			best = maxi(best, run)
	return {"safe": safe, "total": total, "window": best * 6 * STEP}


static func crossing_problems(result: Dictionary) -> PackedStringArray:
	var problems := PackedStringArray()
	if float(result["window"]) < MIN_WINDOW_SECONDS:
		problems.append("no safe window of %.1f s to cross (longest %.1f s)" % [MIN_WINDOW_SECONDS, result["window"]])
	if int(result["safe"]) == int(result["total"]):
		problems.append("every start time is safe: the guards never watch the crossing")
	return problems


# --- Simulation -----------------------------------------------------------------------------------------

## Per guard: its position and facing each frame over `cycles` patrol periods, and its cone.
func _tracks(guards: Array[Guard], cycles: int) -> Array[Dictionary]:
	var frames: int = _period_frames(guards) * cycles
	var tracks: Array[Dictionary] = []
	for guard: Guard in guards:
		var route := PatrolRoute.new()
		route.points = guard.patrol_points  # the docks is at the origin: location coordinates are global
		route.pause_seconds = guard.patrol_pause
		var position: Vector2 = guard.patrol_points[0] if not guard.patrol_points.is_empty() else guard.position
		var facing: Vector2 = guard.start_facing.normalized()
		var positions := PackedVector2Array()
		var facings := PackedVector2Array()
		for _f: int in frames:
			positions.append(position)
			facings.append(facing)
			var velocity := route.step(position, STEP, guard.patrol_speed)
			if velocity != Vector2.ZERO:
				facing = velocity.normalized()
			position += velocity * STEP
		var cone := guard.get_node(^"SightCone") as SightCone
		tracks.append({"name": guard.name, "positions": positions, "facings": facings, "range": cone.range_px,
				"half": cone.half_angle_degrees})
	return tracks


## SightCone.covers' wedge for the player's feet at `feet`, with the guard as it is at `frame`.
static func _covers(track: Dictionary, frame: int, feet: Vector2) -> bool:
	var positions: PackedVector2Array = track["positions"]
	var facings: PackedVector2Array = track["facings"]
	var i: int = mini(frame, positions.size() - 1)
	var local: Vector2 = (feet - positions[i]).rotated(-facings[i].angle())  # cone and feet both offset by FEET_CENTRE
	var distance: float = local.length()
	if distance <= SightCone.BODY_MARGIN:
		return true
	if distance > float(track["range"]) + SightCone.BODY_MARGIN:
		return false
	var widen: float = asin(minf(1.0, SightCone.BODY_MARGIN / distance))
	return absf(local.angle()) <= deg_to_rad(float(track["half"])) + widen


## The longest patrol cycle, in frames: the walk around every point and the pause at each.
static func _period_frames(guards: Array[Guard]) -> int:
	var longest: float = 1.0
	for guard: Guard in guards:
		var points := guard.patrol_points
		var seconds: float = 0.0
		for i: int in points.size():
			seconds += points[i].distance_to(points[(i + 1) % points.size()]) / guard.patrol_speed + guard.patrol_pause
		longest = maxf(longest, seconds)
	return ceili(longest / STEP)


## The gate yard's two quay guards (`QuayGuard…`); `every`: every guard on the quay (the spawn check covers every cone,
## whatever M14 F5 or later adds).
static func _guards(docks: Location, every: bool = false) -> Array[Guard]:
	var guards: Array[Guard] = []
	for node: Node in docks.find_children("*", "", true, false):
		if node is Guard and (every or String(node.name).begins_with("QuayGuard")):
			guards.append(node as Guard)
	return guards


func _docks() -> Location:
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(DOCKS)
	return (load(path) as PackedScene).instantiate() as Location
