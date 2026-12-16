@tool
class_name Prop
extends Node2D
## A prop from the approved M3 atlas `assets/props/props.png` (13 props in 32×48 cells, 7 columns,
## bottom-centred). The node's origin is the prop's feet, so a y-sorted parent sorts it correctly.
## `footprint` (relative to the feet) becomes a StaticBody2D on the `world` layer at runtime; an empty
## footprint means no collision. Lamps, lit windows and candelabra flames also draw their Candle-ramp
## pixels unshaded, so they stay bright under the night tint (Art Bible §8.1).
## M13: with `atlas` set (a PropAtlas: texture, cell size, columns, glowing indexes) it draws from that atlas
## instead; unset, everything is as in M3 (the M4 scenes don't store it, so they keep their bytes).

const ATLAS: Texture2D = preload("res://assets/props/props.png")
const GLOW_SHADER: Shader = preload("res://world/props/prop_glow.gdshader")
const CELL := Vector2i(32, 48)
const COLUMNS := 7
## Physics layer 1, `world` (TDD §4.4).
const WORLD_LAYER_BIT := 1
## Indexes whose flames, lantern glass or lit panes glow: lamp_post, window_lit, candelabra.
const EMISSIVE: Array[int] = [0, 4, 9]
## Collision base per index, relative to the feet: what each prop blocks when placed with defaults.
const DEFAULT_FOOTPRINTS: Dictionary[int, Rect2i] = {
	0: Rect2i(-3, -4, 6, 4),  # lamp_post: the base
	1: Rect2i(-8, -8, 16, 8),  # crate
	2: Rect2i(-7, -7, 14, 7),  # barrel
	7: Rect2i(-13, -8, 26, 8),  # bookshelf: reaches back to the wall it stands against
	8: Rect2i(-15, -10, 30, 10),  # desk
	10: Rect2i(-7, -6, 14, 6),  # chair
}

## Which prop. In the editor, changing it also resets `footprint` to that prop's default.
@export_enum("lamp_post", "crate", "barrel", "door", "window_lit", "window_dark", "window_rain",
		"bookshelf", "desk", "candelabra", "chair", "clue_letter", "clue_notebook")
var index: int = 1:
	set(value):
		index = value
		if Engine.is_editor_hint() and is_node_ready():
			footprint = default_footprint(value)
		queue_redraw()

## Collision rectangle in pixels relative to the feet. Empty (zero size) means the prop does not block.
@export var footprint: Rect2i = Rect2i(-8, -8, 16, 8):
	set(value):
		footprint = value
		queue_redraw()

## M13: another atlas to draw `index` from. Null: the M3 atlas (`ATLAS`, `CELL`, `COLUMNS`, `EMISSIVE`).
@export var atlas: PropAtlas = null:
	set(value):
		atlas = value
		queue_redraw()


static func default_footprint(prop_index: int) -> Rect2i:
	return DEFAULT_FOOTPRINTS.get(prop_index, Rect2i())


## The prop's 32×48 cell in the atlas.
static func region(prop_index: int) -> Rect2i:
	return Rect2i(Vector2i(prop_index % COLUMNS, floori(prop_index / float(COLUMNS))) * CELL, CELL)


## The texture this prop draws from.
func texture() -> Texture2D:
	return atlas.texture if atlas != null else ATLAS


## This prop's cell in `texture()`.
func cell_region() -> Rect2i:
	return atlas.region(index) if atlas != null else region(index)


## Where the cell is drawn, relative to the feet: bottom-centred.
func draw_rect_local() -> Rect2:
	var size: Vector2i = atlas.cell if atlas != null else CELL
	return Rect2(Vector2(-size.x / 2.0, -size.y), Vector2(size))


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if footprint.has_area():
		_add_body()
	if index in (atlas.emissive if atlas != null else EMISSIVE):
		_add_glow()


func _draw() -> void:
	if texture() == null:
		return
	draw_texture_rect_region(texture(), draw_rect_local(), Rect2(cell_region()))
	if Engine.is_editor_hint() and footprint.has_area():
		draw_rect(Rect2(footprint), Color(0.9, 0.3, 0.3, 0.8), false, 1.0)


func _add_body() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(footprint.size)
	var shape := CollisionShape2D.new()
	shape.shape = rect
	shape.position = Vector2(footprint.position) + Vector2(footprint.size) / 2.0
	var body := StaticBody2D.new()
	body.name = "Footprint"
	body.collision_layer = WORLD_LAYER_BIT
	body.collision_mask = 0
	body.add_child(shape)
	add_child(body)


## A child that redraws the same cell through the glow shader, which keeps only the Candle 4–6 pixels.
func _add_glow() -> void:
	var glow := Node2D.new()
	glow.name = "Glow"
	var material_glow := ShaderMaterial.new()
	material_glow.shader = GLOW_SHADER
	glow.material = material_glow
	glow.draw.connect(func() -> void: glow.draw_texture_rect_region(texture(), draw_rect_local(),
			Rect2(cell_region())))
	add_child(glow)
