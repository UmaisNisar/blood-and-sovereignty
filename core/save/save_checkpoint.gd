class_name SaveCheckpoint
extends RefCounted
## Whether a checkpoint (a location and a spawn point) can be reached (M6 plan D3): the same checks
## SceneRouter.go_to() makes before its fade, so a save is never written, offered or loaded with a
## checkpoint the router would refuse. Loads and instances the location's scene (not into the tree), then
## frees it.


## "" when both ids are ids (SaveEnvelope.is_id), `registry` has `location_id`, its scene is a Location
## with a Sorted node, and that scene has the spawn point `spawn_id`. Otherwise the first problem, in words.
static func problem(registry: LocationRegistry, location_id: StringName, spawn_id: StringName) -> String:
	for id: StringName in [location_id, spawn_id]:
		if not SaveEnvelope.is_id(String(id)):
			return "'%s' is not an id (a-z, 0-9 and _)" % id
	if registry == null:
		return "no location registry"
	if not registry.has_location(location_id):
		return "unknown location '%s'" % location_id
	var path := registry.scene_path(location_id)
	var scene: PackedScene = null
	if not path.is_empty() and ResourceLoader.exists(path):
		scene = load(path) as PackedScene
	if scene == null:
		return "location '%s' has no loadable scene" % location_id
	var node := scene.instantiate()
	var location := node as Location
	var found := ""
	if location == null or not location.has_node(^"Sorted"):
		found = "location '%s' is not a Location with a Sorted node" % location_id
	elif location.get_spawn(spawn_id) == null:
		found = "location '%s' has no spawn point '%s'" % [location_id, spawn_id]
	node.free()
	return found
