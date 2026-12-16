class_name HitSparks
extends Node2D
## A few 1×1 particles where a hit landed (Art Bible §8.3: particles drawn at 1×; M8 plan D15). Each is one
## whole screen pixel of one palette colour: drawn as a 1×1 rectangle at a whole-pixel position, never
## scaled, faded or blended. They fly out from the hit, slow down and vanish one by one; the node frees itself
## when the last one has gone. Unshaded, so the colour reads in a dark room. Game time (they freeze during
## hit-stop, as everything else does).

## Seconds the longest-lived particle lasts; each lives 60–100% of it.
const LIFE := 0.3
const SPEED_MIN := 30.0
const SPEED_MAX := 70.0
## Velocity kept per second (they slow down quickly).
const DRAG := 0.02
## Spread around the hit's direction, in radians (a full circle when the direction is unknown).
const SPREAD := 1.4
## Above the actors, below nothing that matters: the UI is on its own canvas layer.
const Z_INDEX := 100

var color: Color = Color.WHITE
var _positions: PackedVector2Array = PackedVector2Array()
var _velocities: PackedVector2Array = PackedVector2Array()
var _lives: PackedFloat32Array = PackedFloat32Array()
var _age: float = 0.0


## Adds `count` particles of `colour` to `parent` at `at` (global), flying along `direction` (ZERO: all
## around). Returns the new node.
static func spawn(parent: Node, at: Vector2, colour: Color, count: int, direction: Vector2) -> HitSparks:
	var sparks := HitSparks.new()
	sparks.color = colour
	var rng := RandomNumberGenerator.new()
	for i: int in count:
		var angle: float = rng.randf() * TAU
		if direction != Vector2.ZERO:
			angle = direction.angle() + rng.randf_range(-SPREAD * 0.5, SPREAD * 0.5)
		sparks._positions.append(Vector2.ZERO)
		sparks._velocities.append(Vector2.from_angle(angle) * rng.randf_range(SPEED_MIN, SPEED_MAX))
		sparks._lives.append(LIFE * rng.randf_range(0.6, 1.0))
	parent.add_child(sparks)
	sparks.global_position = PixelCamera.px(at)
	return sparks


func _ready() -> void:
	z_index = Z_INDEX
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func _process(delta: float) -> void:
	_age += delta
	var keep: float = pow(DRAG, delta)
	for i: int in _positions.size():
		_positions[i] += _velocities[i] * delta
		_velocities[i] *= keep
	if alive_count() == 0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for i: int in _positions.size():
		if _age < _lives[i]:
			draw_rect(Rect2(PixelCamera.px(_positions[i]), Vector2.ONE), color)


## The particles still showing.
func alive_count() -> int:
	var alive: int = 0
	for life: float in _lives:
		if _age < life:
			alive += 1
	return alive


## Where each live particle is drawn, relative to the node: always whole pixels (tests).
func drawn_positions() -> PackedVector2Array:
	var drawn := PackedVector2Array()
	for i: int in _positions.size():
		if _age < _lives[i]:
			drawn.append(PixelCamera.px(_positions[i]))
	return drawn
