class_name FeedTargeting
extends RefCounted
## Pure rule for picking whom Adrian feeds on (M8 plan D7): the nearest candidate within `reach` of his
## feet (inclusive). Ties: the smaller y, then the smaller x, then the earlier index, so the answer never
## depends on the order the group lists them in.

## Reach from Adrian's feet to a Feedable's origin (the target's feet), in pixels.
const DEFAULT_REACH := 20.0


## The index in `candidates` of the chosen target, or -1 when none is in reach.
static func pick(feet: Vector2, candidates: PackedVector2Array, reach: float = DEFAULT_REACH) -> int:
	var best := -1
	var best_distance := INF
	for i: int in candidates.size():
		var distance: float = feet.distance_squared_to(candidates[i])
		if distance > reach * reach:
			continue
		if best == -1 or _is_better(distance, candidates[i], best_distance, candidates[best]):
			best = i
			best_distance = distance
	return best


static func _is_better(distance: float, position: Vector2, best_distance: float, best_position: Vector2) -> bool:
	if distance != best_distance:
		return distance < best_distance
	if position.y != best_position.y:
		return position.y < best_position.y
	return position.x < best_position.x
