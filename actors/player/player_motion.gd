class_name PlayerMotion
extends RefCounted
## Pure movement rules for the player: stick dead zone, 8-direction velocity and 4-direction facing.
## No nodes and no Input, so it is tested headless (TDD §1 principle 3). Implements M4 plan D6 and
## TDD §9 "Player"; the player node copies its exported tuning into these fields every physics frame.

## Tolerance for the exact 45-degree keyboard diagonal, whose dot products land a rounding error
## either side of cos(45°).
const ANGLE_EPSILON: float = 0.0001
const MOVE_LEFT: StringName = &"move_left"
const MOVE_RIGHT: StringName = &"move_right"
const MOVE_UP: StringName = &"move_up"
const MOVE_DOWN: StringName = &"move_down"

## Top speed in px/s. Player sets this from its exports; the default matches Player.max_speed.
var max_speed: float = 56.0
## Speed gained per second while there is input, in px/s².
var acceleration: float = 750.0
## Speed lost per second once input stops, in px/s².
var deceleration: float = 1120.0
## Radial stick dead zone, 0 to 1 of full tilt. Shorter input is ignored; longer input is rescaled so
## movement starts at zero just outside it instead of jumping to the dead zone's length.
var dead_zone: float = 0.25
## Extra degrees, beyond the 45° half-way line, that input may turn away from the current facing before
## the facing changes. Kept below 45 so the kept facing is always a component of the input.
var facing_hysteresis_degrees: float = 15.0


## Turns raw input (each axis -1 to 1, keys and stick mixed) into a movement direction of length 0 to 1:
## the radial dead zone applied and rescaled, and anything longer than 1 (a keyboard diagonal) normalised,
## so all 8 directions have the same top speed.
func direction_from(raw: Vector2) -> Vector2:
	var zone: float = clampf(dead_zone, 0.0, 0.95)
	var length: float = raw.length()
	if length <= zone:
		return Vector2.ZERO
	if length >= 1.0:
		return raw / length
	return raw * (inverse_lerp(zone, 1.0, length) / length)


## One velocity step towards `direction * max_speed`: accelerates while there is input, decelerates to
## a stop without it. Frame-rate independent.
func step_velocity(current: Vector2, direction: Vector2, delta: float) -> Vector2:
	var target: Vector2 = direction * max_speed
	var rate: float = deceleration if direction == Vector2.ZERO else acceleration
	return current.move_toward(target, rate * delta)


## The facing for `direction` (Vector2i.DOWN, UP, LEFT or RIGHT), given the `current` one. No input keeps
## the current facing. The current facing is also kept while the input stays within 45° plus the
## hysteresis of it, so a diagonal keeps whichever of its two components the player already faces and
## the sprite doesn't flicker. Otherwise the nearest axis wins; an exact tie picks the horizontal one,
## whose side view shows the walking direction.
func facing_for(direction: Vector2, current: Vector2i) -> Vector2i:
	if direction == Vector2.ZERO:
		return current
	var unit: Vector2 = direction.normalized()
	var hysteresis: float = clampf(facing_hysteresis_degrees, 0.0, 44.0)
	var keep_limit: float = cos(deg_to_rad(45.0 + hysteresis))
	if current != Vector2i.ZERO and unit.dot(Vector2(current)) >= keep_limit - ANGLE_EPSILON:
		return current
	if absf(unit.x) >= absf(unit.y) - ANGLE_EPSILON:
		return Vector2i.RIGHT if unit.x > 0.0 else Vector2i.LEFT
	return Vector2i.DOWN if unit.y > 0.0 else Vector2i.UP


## The move actions' raw strengths (moved here from Player in M8), so the radial dead zone above is the only
## one applied to movement.
static func read_raw_input() -> Vector2:
	return Vector2(
		Input.get_action_raw_strength(MOVE_RIGHT) - Input.get_action_raw_strength(MOVE_LEFT),
		Input.get_action_raw_strength(MOVE_DOWN) - Input.get_action_raw_strength(MOVE_UP))


## The movement dead zone from the input map (Project Settings > Input Map), as the average of the four
## move actions' dead zones, the same rule Input.get_vector uses.
static func input_map_dead_zone() -> float:
	var total: float = 0.0
	for action: StringName in [MOVE_LEFT, MOVE_RIGHT, MOVE_UP, MOVE_DOWN]:
		total += InputMap.action_get_deadzone(action) if InputMap.has_action(action) else 0.5
	return total / 4.0
