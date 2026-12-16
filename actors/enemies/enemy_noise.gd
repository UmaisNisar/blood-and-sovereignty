class_name EnemyNoise
extends RefCounted
## Sounds the guards can hear (M14 plan §4C G8): a combat hit, a body falling in a fight, a cancelled feed's cry, and a
## guard's call to its comrades. A sound reaches a listener within its radius; a wall (`world`) between them halves
## the reach. Never omniscient: nothing else carries news. Brawlers (the hold keepers) hold their posts and don't
## listen; only nodes in `Enemy.GROUP` with `hear(point, radius, cause)` (a Guard) do.

## A wall between the sound and the listener: it carries this share of its radius.
const WALL_MUFFLE := 0.5


## True when a sound of `radius` px at global `point` (feet) reaches `listener` (feet): in range, and either within
## the muffled range or with a clear ray against `world`.
static func reaches(listener: Node2D, point: Vector2, radius: float) -> bool:
	if listener == null or not listener.is_inside_tree() or radius <= 0.0:
		return false
	var distance: float = listener.global_position.distance_to(point)
	if distance > radius:
		return false
	return distance <= radius * WALL_MUFFLE or clear_between(listener, listener.global_position, point)


## A clear ray between two global feet positions (through the feet's centre), against `world` only.
static func clear_between(node: Node2D, from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from + Enemy.FEET_CENTRE, to + Enemy.FEET_CENTRE,
			CombatLayers.WORLD)
	return node.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Makes a sound of `radius` px at `point` for `cause` (a GuardAlert.Cause): every other listener it reaches takes it.
## Returns how many took it.
static func broadcast(source: Node2D, point: Vector2, radius: float, cause: int) -> int:
	if source == null or not source.is_inside_tree() or radius <= 0.0:
		return 0
	var taken: int = 0
	for node: Node in source.get_tree().get_nodes_in_group(Enemy.GROUP):
		if node != source and node.has_method(&"hear") and bool(node.call(&"hear", point, radius, cause)):
			taken += 1
	return taken
