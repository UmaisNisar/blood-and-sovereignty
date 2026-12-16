extends GdUnitTestSuite
## M14 world (plan E11; owner R7, R14): the HQ as built.
## - R14, "the black mat": the Map room slot's flat Stone 1 rectangle (M9's `SlotMark`) is gone: no flat polygon lies
##   on the floor any more (only the Void around the room), and the slot shows the build site until the Map room is
##   built, then the map table instead.
## - R7: the fireplace is live: its fire node sorts in the room (`Sorted/FireplaceFire`, of class FireplaceFire for the
##   fire sound), plays its sheet's frames in step with its glow, and its light's energy follows the frames within
##   the Art Bible's 8 % and changes as they play; the fireplace's base is solid.

const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const HQ := &"loc_demo_hq"


## Headquarters with the Map room built.
class BuiltHeadquarters extends "res://systems/headquarters/headquarters.gd":
	func has_facility(id: StringName) -> bool:
		return id == &"facility_map_room"


func before_test() -> void:
	GameState.reset()
	GameState.set_flag(&"flag_slice_active")


func after_test() -> void:
	GameState.reset()


func test_no_flat_mat_lies_on_the_floor_and_the_slot_shows_a_build_site_until_built() -> void:
	var hq := _fresh()
	var polygons: Array[String] = []
	for node: Node in hq.find_children("*", "Polygon2D", true, false):
		if node.name != &"Void":
			polygons.append(String(hq.get_path_to(node)))
	assert_array(polygons).override_failure_message("flat polygons in the room: %s" % [polygons]).is_empty()
	var site := hq.get_node_or_null(^"Sorted/BuildSite") as Prop
	assert_object(site).is_not_null()
	var visual := hq.get_node(^"Sorted/MapTable") as FacilityVisual
	add_child(hq)
	await get_tree().process_frame
	visual.refresh()
	assert_bool(site.visible).is_true()
	assert_bool(visual.visible).is_false()
	var built := BuiltHeadquarters.new()
	visual.headquarters = built
	visual.refresh()
	assert_bool(visual.visible).is_true()
	assert_bool(site.visible).is_false()
	remove_child(hq)
	hq.free()
	built.free()


func test_the_fireplace_burns_and_its_light_follows_the_flames() -> void:
	var hq := _fresh()
	add_child(hq)
	var fire := hq.get_node_or_null(^"Sorted/FireplaceFire") as FireplaceFire
	assert_object(fire).is_not_null()
	await get_tree().process_frame
	var sprites := fire.find_children("*", "AnimatedSprite2D", false, false)
	assert_int(sprites.size()).is_equal(2)
	assert_bool((sprites[0] as AnimatedSprite2D).is_playing()).is_true()
	var light := fire.get_node(^"FireLight") as PointLight2D
	var energies: Dictionary[float, bool] = {}
	var frames: Dictionary[int, bool] = {}
	var deadline: int = Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline and frames.size() < 6:
		await get_tree().process_frame
		frames[fire.get_frame()] = true
		energies[snappedf(light.energy, 0.0001)] = true
		assert_int((sprites[1] as AnimatedSprite2D).frame).is_equal((sprites[0] as AnimatedSprite2D).frame)
		assert_float(absf(light.energy / fire.energy - 1.0)).is_less_equal(fire.amount + 0.0001)
	assert_int(frames.size()).is_equal(6)
	assert_int(energies.size()).is_greater(2)
	assert_float(fire.amount).is_less_equal(0.08)
	# Solid at its base: the floor right in front of the firebox is blocked.
	var space := hq.get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = fire.global_position + Vector2(0, -6)
	query.collision_mask = 1
	assert_bool(space.intersect_point(query, 1).is_empty()).is_false()
	remove_child(hq)
	hq.free()


func _fresh() -> Location:
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(HQ)
	return (load(path) as PackedScene).instantiate() as Location
