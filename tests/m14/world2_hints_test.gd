extends GdUnitTestSuite
## M14 world, F8 (QA: nothing taught these): the bench save, first light, the roster, Build and the family reports have
## contextual hints. Each zone hint's HintZone covers the point of use of the thing it explains (so the card shows as
## Adrian steps up to it): the quay bench's SavePoint, the roster desk, the facility slot, the chart table. First light
## is an event hint (GuidanceDirector's `first_light`). All need `flag_slice_active` (never in the demo); the roster's
## waits until there is someone to write in (Ida a candidate or more).

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const HINTS_PATH := "res://content/hints/hint_registry.tres"
## hint id: [location, the Interactable it is about (a node name)]
const ZONES: Dictionary[StringName, Array] = {
	&"hint_bench": [&"loc_slice_docks", "SavePoint"],
	&"hint_roster": [&"loc_demo_hq", "RosterStation"],
	&"hint_build": [&"loc_demo_hq", "FacilitySlot"],
	&"hint_reports": [&"loc_demo_hq", "MapTableStation"],
}


func test_each_new_zone_hint_stands_on_its_station() -> void:
	var problems := PackedStringArray()
	for hint_id: StringName in ZONES:
		var location := _instance(ZONES[hint_id][0] as StringName)
		problems.append_array(zone_problems(location, hint_id, ZONES[hint_id][1] as String))
		location.free()
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func test_the_new_hints_are_slice_only_and_first_light_is_an_event() -> void:
	var hints := load(HINTS_PATH) as HintRegistry
	for id: StringName in [&"hint_bench", &"hint_roster", &"hint_build", &"hint_reports", &"hint_first_light"]:
		var hint: HintData = hints.find(id)
		assert_object(hint).override_failure_message("%s is not registered" % id).is_not_null()
		var gated: bool = hint.conditions.any(func(c: ConditionData) -> bool:
				return c.type == ConditionData.Type.FLAG_SET and c.subject == &"flag_slice_active" and not c.negate)
		assert_bool(gated).override_failure_message("%s shows in the demo" % id).is_true()
	var light: HintData = hints.find(&"hint_first_light")
	assert_int(light.trigger).is_equal(HintData.Trigger.EVENT)
	assert_str(String(light.event)).is_equal("first_light")
	assert_bool(&"first_light" in GuidanceDirector.EVENTS).is_true()
	var roster: HintData = hints.find(&"hint_roster")
	assert_bool(roster.conditions.any(func(c: ConditionData) -> bool:
			return c.type == ConditionData.Type.RECRUIT_STATE_IN and &"candidate" in c.values)).is_true()


func test_no_new_zone_fires_on_arrival_at_a_spawn() -> void:
	var problems := PackedStringArray()
	for id: StringName in [&"loc_slice_docks", &"loc_demo_hq"]:
		var location := _instance(id)
		for hint_id: StringName in ZONES:
			if ZONES[hint_id][0] == id:
				problems.append_array(spawn_problems(location, hint_id))
		location.free()
	assert_array(Array(problems)).override_failure_message("
".join(problems)).is_empty()


func test_the_check_reports_a_zone_away_from_its_station() -> void:
	var hq := _instance(&"loc_demo_hq")
	var zone := hq.find_child("HintBuild", true, false) as Node2D
	zone.position += Vector2(200, 0)
	assert_str("\n".join(zone_problems(hq, &"hint_build", "FacilitySlot"))) \
			.contains("hint_build's zone doesn't cover FacilitySlot")
	hq.free()


## The HintZone for `hint_id` covers the origin (the point of use) of the Interactable named `station`.
static func zone_problems(location: Location, hint_id: StringName, station: String) -> PackedStringArray:
	var problems := PackedStringArray()
	var target := location.find_child(station, true, false) as Node2D
	if target == null:
		problems.append("%s: no %s" % [location.location_id, station])
		return problems
	var covered: bool = false
	for node: Node in location.find_children("*", "HintZone", true, false):
		var zone := node as HintZone
		if zone.hint_id != hint_id:
			continue
		for child: Node in zone.get_children():
			var shape := child as CollisionShape2D
			if shape == null or not shape.shape is RectangleShape2D:
				continue
			var size: Vector2 = (shape.shape as RectangleShape2D).size
			var rect := Rect2(zone.position + shape.position - size / 2.0, size)
			covered = covered or rect.has_point(_in_location(location, target))
	if not covered:
		problems.append("%s: %s's zone doesn't cover %s" % [location.location_id, hint_id, station])
	return problems


## No spawn's feet (the player's feet shape, about 10 x 6 px above the origin, plus a step) inside `hint_id`'s zone: it
## would fire on arrival (a load at the bench), competing with the arrival hints.
static func spawn_problems(location: Location, hint_id: StringName) -> PackedStringArray:
	var problems := PackedStringArray()
	for node: Node in location.find_children("*", "HintZone", true, false):
		var zone := node as HintZone
		if zone.hint_id != hint_id:
			continue
		for child: Node in zone.get_children():
			var shape := child as CollisionShape2D
			if shape == null or not shape.shape is RectangleShape2D:
				continue
			var size: Vector2 = (shape.shape as RectangleShape2D).size
			var rect := Rect2(zone.position + shape.position - size / 2.0, size).grow(4.0)
			for spawn: Node in location.find_children("*", "SpawnPoint", true, false):
				var at := _in_location(location, spawn as Node2D)
				if rect.intersects(Rect2(at + Vector2(-5, -8), Vector2(10, 8))):
					problems.append("%s: %s's zone fires on arrival at %s" % [location.location_id, hint_id, spawn.name])
	return problems


## `node`'s position in the location's coordinates (summed through its parents; the scene isn't in the tree).
static func _in_location(location: Location, node: Node2D) -> Vector2:
	var at: Vector2 = Vector2.ZERO
	var each: Node = node
	while each != null and each != location:
		if each is Node2D:
			at += (each as Node2D).position
		each = each.get_parent()
	return at


func _instance(id: StringName) -> Location:
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(id)
	return (load(path) as PackedScene).instantiate() as Location
