class_name SensesTrail
extends Node2D
## A trail only Enhanced Senses shows (M14 plan E12, agent B3): blood drops or drag marks along a path, for the
## world builder to place (the drag marks to the canal hatch, a trail from the hold). Off, nothing is drawn; on,
## the marks fade in with Senses, in Crimson 4 with a darker Crimson 3 pixel here and there, on the Senses rim
## layer above the dimmed world (in the world they'd be dimmed and desaturated toward blue like everything else).
##
## - `points` is the path in this node's space, in walking order; marks are laid every `spacing` px along it, in
##   a fixed pattern (no randomness, so every run and capture is the same).
## - The M7 occlusion rule holds: a mark under a character's body (EnhancedSenses.character_rects) isn't drawn,
##   so a trail is never painted over a person.
## - Story gating: hide this node and it shows nothing (a PresenceCondition child does that).
## - The marks are drawn by EnhancedSenses' rim layer; without an EnhancedSenses node nothing is drawn.
## - **Reach (M14 §4G F1, QA S4):** only the marks within `reach` px of Adrian's feet are drawn (else EnhancedSenses'
##   `clue_reach`, 128), so a trail shows from its near end and unrolls as he follows it; it never draws a path to a
##   place he hasn't come near. 0: no limit; with no Adrian in the tree, no limit.

enum Style { DROPS, DRAG }

const CRIMSON_3 := Color("#8C1A2B")
const CRIMSON_4 := Color("#B8293D")
## Every PATTERN_DARK-th mark is the darker red.
const PATTERN_DARK := 3
## Sideways jitter of drops, in px, by mark index (a fixed pattern).
const DROP_SIDE: Array[int] = [0, 1, -1, 0, 2, -1, 1]
## Drag marks: two parallel streaks this many px either side of the path.
const DRAG_HALF_WIDTH := 2.0

## The path, in this node's space, in walking order (at least two points).
@export var points: PackedVector2Array = PackedVector2Array():
	set(value):
		points = value
		_marks.clear()
## px between marks along the path.
@export_range(1.0, 64.0, 1.0) var spacing: float = 6.0:
	set(value):
		spacing = value
		_marks.clear()
@export var style: Style = Style.DROPS:
	set(value):
		style = value
		_marks.clear()
## px from Adrian's feet within which a mark is drawn. -1: EnhancedSenses' `clue_reach`; 0: no limit (§4G F1).
@export_range(-1.0, 400.0, 1.0) var reach: float = -1.0

var _senses: EnhancedSenses = null
var _drawer: Node2D = null
## The marks in this node's space: [Rect2 pixel, Color] pairs, built once from the path.
var _marks: Array[Array] = []


func _exit_tree() -> void:
	if is_instance_valid(_drawer):
		_drawer.queue_free()
	_drawer = null


func _process(_delta: float) -> void:
	if not is_instance_valid(_senses):
		_senses = EnhancedSenses.find(get_tree())
	var strength: float = _senses.get_strength() if _senses != null else 0.0
	var shown: bool = strength > SensesRim.VISIBLE_STRENGTH and is_visible_in_tree()
	if shown and not is_instance_valid(_drawer):
		_drawer = Node2D.new()
		_drawer.name = "%sMarks" % name
		_drawer.draw.connect(_draw_marks)
		_senses.get_rim_layer().add_child(_drawer)
	if not is_instance_valid(_drawer):
		return
	_drawer.visible = shown
	if shown:
		_drawer.global_transform = get_global_transform()
		_drawer.modulate = Color(1.0, 1.0, 1.0, strength)
		_drawer.queue_redraw()


## Whether the marks are on screen now (Senses on and this node visible).
func is_shown() -> bool:
	return is_instance_valid(_drawer) and _drawer.visible


## §4G F1: the reach in px (0: no limit): `reach`, else EnhancedSenses' `clue_reach`, else 128.
func reach_limit() -> float:
	if reach >= 0.0:
		return reach
	return _senses.clue_reach if is_instance_valid(_senses) else 128.0


## The marks within reach of `feet` (global), in this node's space (tests).
func marks_near(feet: Vector2) -> Array[Array]:
	var limit: float = reach_limit()
	var to_world: Transform2D = get_global_transform()
	return marks().filter(func(mark: Array) -> bool:
			return limit <= 0.0 or feet.distance_to(to_world * (mark[0] as Rect2).get_center()) <= limit)


## The marks, in this node's space: each an [Rect2, Color] pair (tests).
func marks() -> Array[Array]:
	if _marks.is_empty():
		_marks = build_marks(points, spacing, style)
	return _marks


## The marks along `path` every `step` px in `kind`'s pattern: [Rect2 (whole pixels), Color] pairs.
static func build_marks(path: PackedVector2Array, step: float, kind: Style) -> Array[Array]:
	var made: Array[Array] = []
	if path.size() < 2 or step <= 0.0:
		return made
	var index: int = 0
	var carried: float = 0.0  # distance along the path since the last mark
	for i: int in path.size() - 1:
		var from: Vector2 = path[i]
		var to: Vector2 = path[i + 1]
		var length: float = from.distance_to(to)
		if length <= 0.0:
			continue
		var direction: Vector2 = (to - from) / length
		var side := Vector2(-direction.y, direction.x)
		var at: float = 0.0 if i == 0 else step - carried
		while at <= length:
			var point: Vector2 = from + direction * at
			var colour: Color = CRIMSON_3 if index % PATTERN_DARK == PATTERN_DARK - 1 else CRIMSON_4
			if kind == Style.DROPS:
				var size := Vector2(2, 1) if index % 2 == 0 else Vector2(1, 1)
				made.append([Rect2(_pixel(point + side * DROP_SIDE[index % DROP_SIDE.size()]), size), colour])
			else:
				for offset: float in [-DRAG_HALF_WIDTH, DRAG_HALF_WIDTH]:
					made.append([Rect2(_pixel(point + side * offset), Vector2.ONE), colour])
					made.append([Rect2(_pixel(point + side * offset + direction), Vector2.ONE), colour])
			index += 1
			at += step
		carried = length - (at - step)
	return made


func _draw_marks() -> void:
	var covering: Array[Rect2] = _senses.character_rects() if is_instance_valid(_senses) else [] as Array[Rect2]
	var to_world: Transform2D = get_global_transform()
	var limit: float = reach_limit()
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	for mark: Array in marks():
		var rect: Rect2 = mark[0]
		var at: Vector2 = to_world * rect.get_center()
		if _covered(at, covering):
			continue
		if limit > 0.0 and player != null and player.global_position.distance_to(at) > limit:
			continue
		_drawer.draw_rect(rect, mark[1] as Color)


static func _covered(point: Vector2, bodies: Array[Rect2]) -> bool:
	for body: Rect2 in bodies:
		if body.has_point(point):
			return true
	return false


static func _pixel(point: Vector2) -> Vector2:
	return Vector2(floorf(point.x + 0.5), floorf(point.y + 0.5))
