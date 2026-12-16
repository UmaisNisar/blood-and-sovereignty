class_name PlayerAim
extends RefCounted
## Pure aim rule for Adrian's attacks and abilities (M8 plan D5): the held movement direction snapped to
## 8 ways, otherwise the facing. No nodes and no Input, so it is tested headless.

## The 8 aim directions, by octant (0 = right, counting clockwise in screen space, y down).
const OCTANTS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
]


## The unit aim for movement `direction` (any length; ZERO when nothing is held) and the current `facing`
## (Vector2i.DOWN, UP, LEFT or RIGHT). Exact components: cardinals are whole, diagonals are 1/sqrt(2).
static func aim_for(direction: Vector2, facing: Vector2i) -> Vector2:
	if direction == Vector2.ZERO:
		return Vector2(facing).normalized() if facing != Vector2i.ZERO else Vector2.DOWN
	var octant: int = posmod(roundi(direction.angle() / (PI / 4.0)), 8)
	return Vector2(OCTANTS[octant]).normalized()
