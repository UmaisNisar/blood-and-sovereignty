class_name SightCone
extends Area2D
## A guard's sight cone (M8 plan D3, D12; TDD §9): an Area2D on layer `sight` that monitors `player` bodies,
## shaped as a wedge `range_px` long and `half_angle_degrees` to each side of +x. The guard rotates it to its
## facing. Seeing also needs a clear ray against `world`, which the guard casts: the cone only says "inside".
##
## It draws itself as a greybox (D15): a translucent wedge in a palette colour that follows the alert state,
## with 1 px edges, behind the guard. The alert glyph above the head carries the same information without
## colour (Art Bible §9). M14 (plan E10): while suspicious, the wedge also fills from the guard outward as its
## suspicion grows (SUSPICION_ALPHA), so how close it is to the alarm can be read at a glance.

## Night 7 (unaware), Candle 4 (suspicious), Crimson 4 (alarmed); M14 G8: Candle 3 (investigating), deeper than
## suspicious and short of the alarm. A cautious guard keeps Night 7; its wedge is wider (Guard).
const COLOURS: Dictionary[GuardAlert.Alert, Color] = {
	GuardAlert.Alert.UNAWARE: Color("#8397B8"),
	GuardAlert.Alert.SUSPICIOUS: Color("#F0A033"),
	GuardAlert.Alert.ALARMED: Color("#B8293D"),
	GuardAlert.Alert.INVESTIGATING: Color("#C9741F"),
}
const FILL_ALPHA := 0.18
const EDGE_ALPHA := 0.55
const SUSPICION_ALPHA := 0.32
## Arc segments of the wedge.
const SEGMENTS := 8
## How far a body's feet capsule reaches past its origin (the player's 10×6 capsule), for covers().
const BODY_MARGIN := 5.0

@export var range_px: float = 72.0:
	set(value):
		range_px = value
		_rebuild()
@export var half_angle_degrees: float = 35.0:
	set(value):
		half_angle_degrees = value
		_rebuild()

var _alert: GuardAlert.Alert = GuardAlert.Alert.UNAWARE
var _suspicion: float = 0.0
var _shape: CollisionPolygon2D = null


func _ready() -> void:
	collision_layer = CombatLayers.SIGHT
	collision_mask = CombatLayers.PLAYER
	monitoring = true
	monitorable = false
	show_behind_parent = true
	_shape = get_node_or_null(^"ConeShape") as CollisionPolygon2D
	if _shape == null:
		_shape = CollisionPolygon2D.new()
		_shape.name = "ConeShape"
		add_child(_shape)
	_rebuild()


## The wedge in this node's coordinates: the apex at the origin, then the arc from -half to +half angle.
func wedge() -> PackedVector2Array:
	var points := PackedVector2Array([Vector2.ZERO])
	var half := deg_to_rad(half_angle_degrees)
	for i: int in SEGMENTS + 1:
		points.append(Vector2.RIGHT.rotated(lerpf(-half, half, float(i) / SEGMENTS)) * range_px)
	return points


## Faces the cone along `direction` (unit or not; ZERO keeps the last facing).
func face(direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		rotation = direction.angle()


func set_alert(alert: GuardAlert.Alert) -> void:
	_alert = alert
	queue_redraw()


## 0 to 1: how far the guard's suspicion has filled (drawn only while suspicious).
func set_suspicion(value: float) -> void:
	var clamped: float = clampf(value, 0.0, 1.0)
	if absf(clamped - _suspicion) > 0.001:
		_suspicion = clamped
		queue_redraw()


func get_suspicion() -> float:
	return _suspicion


func get_colour() -> Color:
	return COLOURS[_alert]


## True when `body` (the player) is inside the cone: it overlaps the area **and** its feet are inside the wedge
## now. The overlap list is from the last physics step, so on its own it would still hold a body that has just
## left it fast (Blood Veil); the wedge check, widened by BODY_MARGIN for the feet capsule, is current.
func contains(body: Node2D) -> bool:
	var physics_body := body as PhysicsBody2D
	if physics_body == null or not monitoring or not overlaps_body(physics_body):
		return false
	return covers(body.global_position + Enemy.FEET_CENTRE)


## True when global `point` lies inside the wedge widened by BODY_MARGIN px.
func covers(point: Vector2) -> bool:
	var local := to_local(point)
	var distance := local.length()
	if distance <= BODY_MARGIN:
		return true
	if distance > range_px + BODY_MARGIN:
		return false
	var widen := asin(minf(1.0, BODY_MARGIN / distance))
	return absf(local.angle()) <= deg_to_rad(half_angle_degrees) + widen


## Turns the cone off for good (a defeated guard).
func shut() -> void:
	set_deferred(&"monitoring", false)
	visible = false


func _draw() -> void:
	var colour := get_colour()
	var points := wedge()
	draw_colored_polygon(points, Color(colour, FILL_ALPHA))
	if _alert == GuardAlert.Alert.SUSPICIOUS and _suspicion > 0.0:
		var inner := PackedVector2Array([Vector2.ZERO])
		for i: int in range(1, points.size()):
			inner.append(points[i] * _suspicion)
		draw_colored_polygon(inner, Color(colour, SUSPICION_ALPHA))
	var edge := Color(colour, EDGE_ALPHA)
	draw_line(points[0], points[1], edge, -1.0)
	draw_line(points[0], points[points.size() - 1], edge, -1.0)


func _rebuild() -> void:
	if _shape != null:
		_shape.polygon = wedge()
	queue_redraw()
