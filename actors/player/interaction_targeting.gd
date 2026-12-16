class_name InteractionTargeting
extends RefCounted
## Pure rule for choosing the player's interaction target (M4 plan D8). No nodes, no physics.
##
## Rule, in order:
## 1. Only candidates whose position is within `reach` of the feet (inclusive).
## 2. Candidates in the facing half-plane win over those behind: `dot(candidate - feet, facing) >= 0`.
##    The dividing line counts as in front, so something directly beside the player is not demoted below
##    something behind him.
## 3. Within the same group, the nearest wins.
## 4. Ties: the smaller y, then the smaller x, then the earlier index. Distinct positions therefore always
##    give the same answer whatever order physics reports them in.

## Default reach in pixels, feet to the interactable's origin: one and a half 16 px tiles. Standing in front
## of a door (origin on its threshold) the feet are a few pixels away; at the side of a two-tile desk (origin
## at its base centre) they are about 16 + half the body width, 20–22 px; diagonally adjacent tiles are
## 22.6 px. Two tiles away (32 px) is out of reach, so the prompt doesn't fire across a room.
const DEFAULT_REACH := 24.0


## Returns the index in `candidates` of the chosen target, or -1 when none is in reach.
static func pick(feet: Vector2, facing: Vector2i, candidates: PackedVector2Array,
		reach: float = DEFAULT_REACH) -> int:
	var best := -1
	var best_front := false
	var best_distance := INF
	var reach_squared: float = reach * reach
	var forward := Vector2(facing)
	for i: int in candidates.size():
		var offset: Vector2 = candidates[i] - feet
		var distance: float = offset.length_squared()
		if distance > reach_squared:
			continue
		var front: bool = offset.dot(forward) >= 0.0
		if best == -1 or _is_better(front, distance, candidates[i], best_front, best_distance,
				candidates[best]):
			best = i
			best_front = front
			best_distance = distance
	return best


static func _is_better(front: bool, distance: float, position: Vector2, best_front: bool,
		best_distance: float, best_position: Vector2) -> bool:
	if front != best_front:
		return front
	if distance != best_distance:
		return distance < best_distance
	if position.y != best_position.y:
		return position.y < best_position.y
	# Equal x as well: keep the earlier index.
	return position.x < best_position.x
