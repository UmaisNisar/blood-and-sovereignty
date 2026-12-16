class_name FacilityVisual
extends Node2D
## What a built facility looks like in its HQ slot (GDD §11.1 "changes appearance when built"; M9 plan D10):
## a greybox map table drawn in code, whole-pixel rects in palette colours (Art Bible §3), never art. Shown,
## and solid on `world`, only while `facility_id` is built; follows `Headquarters.changed`. Origin at the
## table's front edge on the floor, so it y-sorts with the actors under Sorted.
##
## M9 has one facility (the Map room), so there is one look. Without the Headquarters autoload (some unit
## tests) it reports once and stays hidden. Tests may set `headquarters` before the node enters the tree.

const HeadquartersScript := preload("res://systems/headquarters/headquarters.gd")
## Physics layer 1, `world` (TDD §4.4), like every wall and prop body.
const WORLD_LAYER := 1
## The part of the table that blocks the feet, relative to the origin: its legs' row, as a prop's footprint.
const FOOTPRINT := Rect2(-20.0, -10.0, 40.0, 10.0)
## Palette colours (art_source/palette/gravenholm.gpl): Night 1 outline, Wood 2 and 3, Bone 1 and 2, Stone 3,
## Crimson 4.
const OUTLINE := Color("#0B0E1A")
const WOOD_DARK := Color("#4A3026")
const WOOD := Color("#6B4636")
const PAPER := Color("#B9AE98")
const PAPER_LIGHT := Color("#E8DCC4")
const INK := Color("#5C606B")
const PIN := Color("#B8293D")
## The table, relative to the origin, drawn in order: outline, top, front apron, two map sheets, the sheets'
## street lines, then three pins.
const SHAPES: Array[Array] = [
	[Rect2(-21, -23, 42, 23), OUTLINE], [Rect2(-20, -22, 40, 16), WOOD], [Rect2(-20, -6, 40, 5), WOOD_DARK],
	[Rect2(-17, -20, 24, 12), PAPER], [Rect2(5, -18, 12, 9), PAPER_LIGHT],
	[Rect2(-15, -15, 20, 1), INK], [Rect2(-8, -19, 1, 10), INK], [Rect2(7, -14, 8, 1), INK],
	[Rect2(-12, -17, 2, 2), PIN], [Rect2(-3, -12, 2, 2), PIN], [Rect2(10, -16, 2, 2), PIN],
]

## The `facility_…` this shows.
@export var facility_id: StringName
## M14 (R14): what stands in the slot until it is built (the build site), hidden once the facility is built.
@export var shown_until_built: Array[NodePath] = []

var headquarters: HeadquartersScript = null

var _shape: CollisionShape2D


func _ready() -> void:
	visible = false
	_add_body()
	if headquarters == null:
		headquarters = get_node_or_null(^"/root/Headquarters") as HeadquartersScript
	if headquarters == null:
		push_warning("FacilityVisual '%s': there is no Headquarters; hidden." % name)
		return
	headquarters.changed.connect(refresh)
	refresh()


## True while the facility is built (and so shown).
func is_built() -> bool:
	return headquarters != null and facility_id != &"" and headquarters.has_facility(facility_id)


## Shows the table and makes it solid while the facility is built; hides it otherwise.
func refresh() -> void:
	var built: bool = is_built()
	visible = built
	for path: NodePath in shown_until_built:
		var shown := get_node_or_null(path) as CanvasItem
		if shown != null:
			shown.visible = not built
	if _shape != null:
		_shape.set_deferred(&"disabled", not built)


func _draw() -> void:
	for shape: Array in SHAPES:
		draw_rect(shape[0] as Rect2, shape[1] as Color)


func _add_body() -> void:
	var rect := RectangleShape2D.new()
	rect.size = FOOTPRINT.size
	_shape = CollisionShape2D.new()
	_shape.shape = rect
	_shape.position = FOOTPRINT.get_center()
	_shape.disabled = true
	var body := StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.add_child(_shape)
	add_child(body)
