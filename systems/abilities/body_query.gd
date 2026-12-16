class_name BodyQuery
extends RefCounted
## Physics questions about a body's collision shape somewhere else than where it stands (M8; since M14 Blood
## Veil's). Uses the direct space state, so the answer is immediate and the body itself never moves.

## Whether `shape_node` (a CollisionShape2D of `body`), moved by `offset` (global pixels), overlaps anything
## on `mask`. The body itself is never counted.
static func overlaps(body: CollisionObject2D, shape_node: CollisionShape2D, offset: Vector2, mask: int) -> bool:
	var query := _query(body, shape_node, offset, mask)
	return not body.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## How far (pixels) `shape_node` can travel along `motion` before touching something on `mask`: the whole
## length when nothing is in the way.
static func free_distance(body: CollisionObject2D, shape_node: CollisionShape2D, motion: Vector2,
		mask: int) -> float:
	var query := _query(body, shape_node, Vector2.ZERO, mask)
	query.motion = motion
	var fractions: PackedFloat32Array = body.get_world_2d().direct_space_state.cast_motion(query)
	if fractions.is_empty():
		return 0.0
	return motion.length() * fractions[0]


static func _query(body: CollisionObject2D, shape_node: CollisionShape2D, offset: Vector2,
		mask: int) -> PhysicsShapeQueryParameters2D:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape_node.shape
	query.transform = shape_node.global_transform.translated(offset)
	query.collision_mask = mask
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [body.get_rid()]
	return query
