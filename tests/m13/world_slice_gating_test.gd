extends GdUnitTestSuite
## M13 world (plan H3, D7; docs/quests/slice_world_hooks.md): the slice's gating of world nodes, in the tree with
## the real GameState and PresenceCondition.
## - The HQ without `flag_slice_active` is as before: the yard door and its prop, the demo recruit and the bed's
##   Sleep present, none of the slice's pieces (the quay door, the packet, the notebook, Ida).
## - With it (New Game also sets `flag_slice_work_pending`): the yard door and the recruit hidden, the quay door
##   and the desk's packet and notebook present, the bed's Sleep hidden until the work is no longer pending.
## - On the quay the canal hatch opens with `flag_slice_found_hatch`; in the warehouse the grate opens only with
##   both keepers down and before the captives are freed, the captives leave once freed, and the office shows the
##   aftermath instead of the Factor once he is dead.

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const ACTIVE := &"flag_slice_active"
const PENDING := &"flag_slice_work_pending"


func before_test() -> void:
	GameState.reset()


func after_test() -> void:
	GameState.reset()


func test_without_the_slice_flag_the_hq_is_as_before() -> void:
	var hq := await _entered(&"loc_demo_hq")
	_expect(hq, {
		"Exits/DoorToYard": true, "Sorted/YardDoor": true, "Sorted/Recruit": true, "Sorted/Sleep": true,
		"Exits/DoorToQuay": false, "Sorted/QuayDoor": false, "Sorted/ContactPacket": false, "Sorted/Notebook": false,
		"Sorted/EndNote": false, "Sorted/Ida": false,
	})
	_leave(hq)


func test_in_the_slice_the_hq_swaps_its_doors_and_keeps_the_bed_until_the_work_is_done() -> void:
	GameState.set_flag(ACTIVE)
	GameState.set_flag(PENDING)
	var hq := await _entered(&"loc_demo_hq")
	_expect(hq, {
		"Exits/DoorToYard": false, "Sorted/YardDoor": false, "Sorted/Recruit": false, "Sorted/Sleep": false,
		"Exits/DoorToQuay": true, "Sorted/QuayDoor": true, "Sorted/ContactPacket": true, "Sorted/Notebook": true,
		"Sorted/EndNote": false,
	})
	# Freeing the captives (or a dawn) clears the pending work: the bed can be slept in, live.
	GameState.clear_flag(PENDING)
	await get_tree().process_frame
	_expect(hq, {"Sorted/Sleep": true, "Exits/DoorToYard": false, "Exits/DoorToQuay": true})
	# After the slice's dawn: the end note.
	GameState.set_flag(&"flag_slice_dawn_passed")
	await get_tree().process_frame
	_expect(hq, {"Sorted/EndNote": true})
	_leave(hq)


func test_the_canal_hatch_opens_once_found() -> void:
	var docks := await _entered(&"loc_slice_docks")
	_expect(docks, {"Exits/DoorToHatch": false, "Exits/DoorToWarehouse": true, "Exits/DoorToHq": true,
			"Sorted/Bram": false})
	GameState.set_flag(&"flag_slice_found_hatch")
	GameState.set_flag(&"flag_slice_captives_freed")
	await get_tree().process_frame
	_expect(docks, {"Exits/DoorToHatch": true, "Sorted/Bram": true})
	_leave(docks)


func test_the_grate_the_captives_and_the_office_follow_the_story() -> void:
	var warehouse := await _entered(&"loc_slice_warehouse")
	_expect(warehouse, {"Sorted/Grate": false, "Sorted/Captives": true, "Sorted/Factor": true,
			"Sorted/Aftermath": false, "Sorted/DrawerTold": false})
	GameState.set_flag(&"flag_slice_keeper_west_down")
	await get_tree().process_frame
	_expect(warehouse, {"Sorted/Grate": false})
	GameState.set_flag(&"flag_slice_keeper_east_down")
	await get_tree().process_frame
	_expect(warehouse, {"Sorted/Grate": true})
	GameState.set_flag(&"flag_slice_captives_freed")
	GameState.set_flag(&"flag_slice_ida_told")
	GameState.set_flag(&"flag_slice_factor_dead")
	await get_tree().process_frame
	# M14 (R10): set during the visit, the kill is staged (StoryExit: a fade, then the aftermath), so the Factor is
	# still there for a moment, and gone with the aftermath shown once the fade has played (well under 3 s).
	# M14 (QA B3): the captives and Ida walk out to the hatch one at a time (StoryExit WALK), about ten seconds.
	_expect(warehouse, {"Sorted/Factor": true, "Sorted/Aftermath": false, "Sorted/Captives/Bram": true})
	var limit: int = Time.get_ticks_msec() + 15000
	var exits := warehouse.find_children("*", "StoryExit", true, false)
	while Time.get_ticks_msec() < limit and exits.any(func(e: Node) -> bool: return (e as StoryExit).is_playing()):
		await get_tree().process_frame
	_expect(warehouse, {"Sorted/Grate": false, "Sorted/Factor": false, "Sorted/Aftermath": true,
			"Sorted/DrawerTold": true})
	for captive: Node in warehouse.get_node(^"Sorted/Captives").get_children():
		_expect(warehouse, {"Sorted/Captives/%s" % captive.name: false})
	_leave(warehouse)


# --- Helpers --------------------------------------------------------------------------------------------

## Each path's node is present (true) or absent (false): visible, and every Interactable in it enabled, or not.
func _expect(location: Location, expected: Dictionary) -> void:
	for path: String in expected:
		var node := location.get_node_or_null(NodePath(path))
		assert_object(node).override_failure_message("%s: no %s" % [location.location_id, path]).is_not_null()
		if node == null:
			continue
		var want: bool = expected[path]
		assert_bool(_present(node)).override_failure_message("%s: %s should be %s" % [location.location_id, path,
				"present" if want else "absent"]).is_equal(want)


static func _present(node: Node) -> bool:
	var nodes: Array[Node] = [node]
	nodes.append_array(node.find_children("*", "Interactable", true, false))
	for each: Node in nodes:
		if each is Interactable and not (each as Interactable).enabled:
			return false
	return not (node is CanvasItem) or (node as CanvasItem).visible


func _entered(id: StringName) -> Location:
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(id)
	var location := (load(path) as PackedScene).instantiate() as Location
	add_child(location)
	await get_tree().process_frame
	await get_tree().process_frame
	return location


func _leave(location: Location) -> void:
	remove_child(location)
	location.free()
