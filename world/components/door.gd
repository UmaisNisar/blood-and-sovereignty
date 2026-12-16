class_name Door
extends Interactable
## Using the door sends the player to `target_spawn` in `target_location` through SceneRouter
## (TDD §4.2). The prompt verb defaults to "Open".
##
## M14 addendum 4 (H1): a door opens and closes for the people who use it. A character walking out (or in) through it
## calls `open_for_npc()` on reaching it and `close_for_npc()` once through: `visual` (the door's prop) then shows
## the open doorway, the dark of the room or street beyond with the leaf swung back, drawn over the leaf's pixels
## (`leaf`, relative to the prop's feet), until the last one through closes it. No door art has an open frame yet,
## so the opening is drawn here in palette colours; `npc_opened` and `npc_closed` are there for a sound. A door prop
## with no Door (a back stair) is opened the same way through the static `set_open`.

signal npc_opened
signal npc_closed

## The leaf of the M3 door (props.png index 3), relative to its feet: 14 x 29 px inside the frame.
const M3_LEAF := Rect2(-7, -31, 14, 29)
## Night 1 (Art Bible §5): the dark beyond an open door. Stone 2: the edge of the leaf swung back against the frame.
const BEYOND := Color("#0B0E1A")
const LEAF_EDGE := Color("#3F424C")
const LEAF_EDGE_PIXELS := 2.0
const OPENING := &"OpenDoorway"

@export var target_location: StringName
@export var target_spawn: StringName
## H1: the door's prop, which shows it open. Empty: nothing shows (the door still counts who is through).
@export var visual: NodePath
@export var leaf: Rect2 = M3_LEAF

var _npcs_through: int = 0


func _init() -> void:
	verb = "Open"


## A door can't be used while a transition is already running.
func can_interact() -> bool:
	return super() and not SceneRouter.is_transitioning()


func _on_interacted(_actor: Node2D) -> void:
	SceneRouter.go_to(target_location, target_spawn)


## A character reaches the door: it stands open until every one who opened it has closed it.
func open_for_npc() -> void:
	_npcs_through += 1
	if _npcs_through == 1:
		set_open(get_node_or_null(visual) as Node2D, true, leaf)
		npc_opened.emit()


func close_for_npc() -> void:
	if _npcs_through <= 0:
		return
	_npcs_through -= 1
	if _npcs_through == 0:
		set_open(get_node_or_null(visual) as Node2D, false, leaf)
		npc_closed.emit()


func is_open_for_npc() -> bool:
	return _npcs_through > 0


## Shows `prop` (a door's prop, feet at its origin) open or shut: a child drawn over its leaf rect.
static func set_open(prop: Node2D, open: bool, leaf_rect: Rect2 = M3_LEAF) -> void:
	if prop == null:
		return
	var shown := prop.get_node_or_null(NodePath(String(OPENING))) as Node2D
	if not open:
		if shown != null:
			prop.remove_child(shown)
			shown.queue_free()
		return
	if shown != null:
		return
	var opening := Node2D.new()
	opening.name = String(OPENING)
	opening.add_child(_rect(leaf_rect, BEYOND))
	opening.add_child(_rect(Rect2(leaf_rect.position, Vector2(LEAF_EDGE_PIXELS, leaf_rect.size.y)), LEAF_EDGE))
	prop.add_child(opening)


static func is_shown_open(prop: Node2D) -> bool:
	return prop != null and prop.get_node_or_null(NodePath(String(OPENING))) != null


static func _rect(rect: Rect2, colour: Color) -> Polygon2D:
	var made := Polygon2D.new()
	made.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	made.color = colour
	return made
