class_name HitboxOverlay
extends Node2D
## Hit detection, made visible (TDD §11; M8 plan D15): debug builds only, off by default, toggled from the
## debug menu's Combat page. While shown, it redraws every frame the shapes of every **active** `Hitbox`
## (Crimson 5, half see-through) and, with `show_hurtboxes`, every monitoring `Hurtbox` (Night 7), found
## under `scan_root` (Main, so the whole world). Drawn above the actors and unshaded. A release build frees it
## in `_ready`, so it can't be shown there. A developer tool, not presentation.

const GROUP := &"hitbox_overlay"
const HITBOX_COLOR := Color("#E04A5A", 0.55)
const HURTBOX_COLOR := Color("#8397B8", 0.45)
const Z_INDEX := 200

## Where the areas are looked for.
@export var scan_root: NodePath = ^".."
@export var show_hurtboxes: bool = true

## Injected by tests. Unset: `OS.is_debug_build`. Must return a bool.
var debug_build_check: Callable = Callable()

## Off by default.
var shown: bool = false:
	set(value):
		shown = value
		set_process(value)
		queue_redraw()


func _ready() -> void:
	if not (bool(debug_build_check.call()) if debug_build_check.is_valid() else OS.is_debug_build()):
		shown = false
		queue_free()
		return
	add_to_group(GROUP)
	z_index = Z_INDEX
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	set_process(shown)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not shown:
		return
	var to_local: Transform2D = get_global_transform().affine_inverse()
	for area: Area2D in drawn_areas():
		var color: Color = HITBOX_COLOR if area is Hitbox else HURTBOX_COLOR
		for child: Node in area.get_children():
			var shape_node := child as CollisionShape2D
			if shape_node == null or shape_node.disabled or shape_node.shape == null:
				continue
			draw_set_transform_matrix(to_local * shape_node.get_global_transform())
			shape_node.shape.draw(get_canvas_item(), color)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## The areas drawn now: active hitboxes and (with show_hurtboxes) monitoring hurtboxes. Empty while hidden.
func drawn_areas() -> Array[Area2D]:
	var found: Array[Area2D] = []
	var root: Node = get_node_or_null(scan_root)
	if shown and root != null:
		_collect(root, found)
	return found


func _collect(node: Node, found: Array[Area2D]) -> void:
	for child: Node in node.get_children():
		if child is Hitbox and (child as Hitbox).is_active():
			found.append(child as Area2D)
		elif show_hurtboxes and child is Hurtbox and (child as Hurtbox).monitoring:
			found.append(child as Area2D)
		_collect(child, found)
