class_name PropAtlas
extends Resource
## An atlas a `Prop` can draw from instead of the approved M3 one (M13: the slice's prop atlases, 32x48 cells in
## 8 columns and 64x64 cells in 4). Cells are bottom-centred like M3's: the prop's feet on the cell's last row.
## Saved by the world builder (`tools/world/build_slice.gd`) next to the prop scene; a prop without one draws
## from `Prop.ATLAS` exactly as before.

@export var texture: Texture2D
## One cell's size in pixels.
@export var cell: Vector2i = Vector2i(32, 48)
## Cells per atlas row.
@export var columns: int = 8
## Indexes whose flames, lit glass or embers (Candle 4-6) glow unshaded, as `Prop.EMISSIVE` for M3.
@export var emissive: Array[int] = []


## The cell of prop `index` in the texture.
func region(index: int) -> Rect2i:
	return Rect2i(Vector2i(index % columns, floori(index / float(columns))) * cell, cell)
