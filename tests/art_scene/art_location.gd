extends Node2D
## Disposable M3 art test: builds one location (the street or the interior) in code from the layout data
## below. Not game architecture. The node layout follows the TDD §4.2 location template:
## Ground, GroundDetail, Walls, Sorted (y-sorted props and actors), Overhead, Lights, Weather.
## The scene root owns the single CanvasModulate and sets it to [member ambient] on each visit.

const ArtWeather := preload("res://tests/art_scene/art_weather.gd")

const STREET_TILES: Texture2D = preload("res://assets/environment/street_tiles.png")
const INTERIOR_TILES: Texture2D = preload("res://assets/environment/interior_tiles.png")
const PROPS: Texture2D = preload("res://assets/props/props.png")

const TILE := 16
const ATLAS_COLUMNS := 8
const PROP_CELL := Vector2i(32, 48)
const PROP_COLUMNS := 7
const PROP_INDEX: Dictionary[String, int] = {
	"lamp_post": 0, "crate": 1, "barrel": 2, "door": 3, "window_lit": 4, "window_dark": 5,
	"window_rain": 6, "bookshelf": 7, "desk": 8, "candelabra": 9, "chair": 10, "clue_letter": 11,
	"clue_notebook": 12,
}
## Props whose Candle-ramp pixels are drawn again unshaded, so flames, lantern glass and lit panes glow.
const EMISSIVE_PROPS: Array[String] = ["lamp_post", "window_lit", "candelabra"]
const EMISSIVE_COLOURS: Array[String] = ["f0a033", "ffd27a", "fff1c9"]  # Candle 4-6

const NIGHT_1 := Color("#0B0E1A")
const LAMP_LIGHT := Color("#FFB050")
const MOON_LIGHT := Color("#8397B8")

# --- Street layout: 64 x 23 tiles (1024 x 368 px) -----------------------------------------------
const STREET_SIZE := Vector2i(64, 23)
## One entry per tile row, top to bottom.
const STREET_ROWS: Array[String] = [
	"roof", "roof", "cornice", "wall", "wall", "plinth",  # building fronts (rows 0-5)
	"flag", "flag", "flag", "kerb",  # pavement and kerb (rows 6-9)
	"cobble", "cobble", "cobble", "cobble", "cobble", "cobble",  # road (rows 10-15)
	"flag", "flag", "canal_edge", "water", "water", "water", "water",  # quay, canal (rows 16-22)
]
## Building fronts: x = first column, y = end column (exclusive), z = 0 masonry, 1 brick.
const STREET_BUILDINGS: Array[Vector3i] = [
	Vector3i(0, 10, 0), Vector3i(10, 22, 1), Vector3i(22, 34, 0), Vector3i(34, 44, 1),
	Vector3i(44, 54, 0), Vector3i(54, 64, 1),
]
## [prop, origin (bottom centre, px)]. Windows sit on the two wall rows; the door stands on the plinth.
const STREET_PROPS: Array = [
	["window_lit", Vector2(56, 74)], ["window_dark", Vector2(112, 74)], ["window_dark", Vector2(200, 74)],
	["window_lit", Vector2(264, 74)], ["window_dark", Vector2(328, 74)], ["window_dark", Vector2(400, 74)],
	["door", Vector2(456, 96)], ["window_lit", Vector2(512, 74)], ["window_dark", Vector2(584, 74)],
	["window_lit", Vector2(648, 74)], ["window_dark", Vector2(744, 74)], ["window_dark", Vector2(808, 74)],
	["window_lit", Vector2(904, 74)], ["window_dark", Vector2(968, 74)],
	["lamp_post", Vector2(128, 146)], ["lamp_post", Vector2(384, 146)], ["lamp_post", Vector2(656, 146)],
	["lamp_post", Vector2(848, 276)],
	["clue_notebook", Vector2(456, 138)],
	["crate", Vector2(712, 286)], ["crate", Vector2(730, 286)], ["crate", Vector2(721, 272)],
	["barrel", Vector2(752, 284)], ["barrel", Vector2(768, 279)], ["barrel", Vector2(212, 284)],
	["crate", Vector2(232, 286)], ["crate", Vector2(944, 286)], ["barrel", Vector2(962, 284)],
]
const STREET_ROUTE: Array[Vector2] = [Vector2(784, 128), Vector2(784, 216), Vector2(176, 216), Vector2(176, 128)]
const STREET_PAUSES: Array[float] = [1.2, 0.8, 1.2, 0.8]

# --- Interior layout: 25 x 13 tiles (400 x 208 px), centred in darkness, front wall cut away ---------
## Rows 0-2 are the back wall (cap, wallpaper, wainscot), rows 3-11 the floor (y 48-192), row 12 the cut
## front wall's cap; columns 0 and 24 are the side walls. Props are grouped into clusters with open floor
## between them (Art Bible §6).
const ROOM_SIZE := Vector2i(25, 13)
const RUG := Rect2i(13, 8, 6, 3)  # tile columns and rows: in front of the desk
## The desk carries the candelabra (and its light) as a child, so it draws on top of the desk.
const ROOM_PROPS: Array = [
	# reading corner (back left)
	["bookshelf", Vector2(40, 56)], ["bookshelf", Vector2(72, 56)], ["chair", Vector2(100, 82)],
	# the rainy window and the door on the back wall
	["window_rain", Vector2(152, 51)], ["door", Vector2(328, 48)],
	# desk cluster (centre right): desk, candelabra, its chair, the letter on the rug beside it
	["desk", Vector2(232, 112)], ["chair", Vector2(266, 114)], ["clue_letter", Vector2(252, 160)],
	# storage (front right corner)
	["barrel", Vector2(348, 186)], ["crate", Vector2(366, 189)],
]
## Uses all four directions; the first leg heads down (capture mode starts a walk on it).
const ROOM_ROUTE: Array[Vector2] = [
	Vector2(176, 100), Vector2(176, 182), Vector2(316, 182), Vector2(316, 140), Vector2(120, 140), Vector2(120, 100),
]
const ROOM_PAUSES: Array[float] = [0.8, 0.6, 0.8, 0.6, 0.8, 0.6]

var bounds: Rect2  ## camera limits, local px
var ambient: Color  ## CanvasModulate colour for this location
var interactables: Array[Sprite2D] = []
var clues: Array[Sprite2D] = []
var route_points: Array[Vector2] = []
var route_pauses: Array[float] = []
var capture_spot: Vector2  ## a lit, readable spot for Adrian in capture mode (local px)
var sorted: Node2D

var _stepped: bool = false
var _lights: Array[PointLight2D] = []
var _light_base: Array[float] = []
var _light_flicker: Array[float] = []
var _light_phase: Array[float] = []
var _rng := RandomNumberGenerator.new()
var _props_image: Image
var _ground: TileMapLayer
var _ground_detail: TileMapLayer
var _walls: TileMapLayer
var _overhead: TileMapLayer
var _lights_node: Node2D
var _weather: ArtWeather


## Builds the location. `kind` is "street" or "interior"; `stepped` picks banded light falloff.
func build(kind: String, stepped: bool) -> void:
	_stepped = stepped
	_rng.seed = 1888
	_props_image = _rgba(PROPS.get_image())
	var tiles: Texture2D = STREET_TILES if kind == "street" else INTERIOR_TILES
	var tile_set := _make_tile_set(tiles, 17 if kind == "street" else 11, 14 if kind == "street" else -1)
	_ground = _add_layer("Ground", tile_set)
	_ground_detail = _add_layer("GroundDetail", tile_set)
	_walls = _add_layer("Walls", tile_set)
	sorted = Node2D.new()
	sorted.name = "Sorted"
	sorted.y_sort_enabled = true
	add_child(sorted)
	_overhead = _add_layer("Overhead", tile_set)
	_lights_node = Node2D.new()
	_lights_node.name = "Lights"
	add_child(_lights_node)
	_weather = ArtWeather.new()
	_weather.name = "Weather"
	add_child(_weather)
	if kind == "street":
		_build_street()
	else:
		_build_interior()


## Small energy-only flicker (Art Bible §8.1: ±5-10%, never a change in size).
func flicker(t: float) -> void:
	for i: int in _lights.size():
		var amount: float = _light_flicker[i]
		var wave: float = 0.65 * sin(t * 7.0 + _light_phase[i]) + 0.35 * sin(t * 12.7 + _light_phase[i] * 2.0)
		_lights[i].energy = _light_base[i] * (1.0 + amount * wave)


# --- Street ----------------------------------------------------------------------------------------

func _build_street() -> void:
	bounds = Rect2(Vector2.ZERO, Vector2(STREET_SIZE * TILE))
	ambient = Color(0.40, 0.47, 0.66)
	for y: int in STREET_SIZE.y:
		for x: int in STREET_SIZE.x:
			_place_street_tile(x, y, STREET_ROWS[y], _building_at(x))
	for entry: Array in STREET_PROPS:
		_add_prop(entry[0], entry[1], sorted)
	# One large, soft moonlight over the docks (always smooth: Art Bible §8.1 "large and soft").
	_add_light(Vector2(720.0, 250.0), MOON_LIGHT, 0.55, 9.0, 0.0, false)
	route_points = STREET_ROUTE.duplicate()
	route_pauses = STREET_PAUSES.duplicate()
	capture_spot = Vector2(416.0, 130.0)
	var canal_top: float = 16.0 * TILE
	_weather.setup_rain(Rect2(0.0, 6.0 * TILE, bounds.size.x, bounds.size.y - 6.0 * TILE))
	_weather.add_fog(bounds, 0.08, 3.0, false, 7)
	_weather.add_fog(Rect2(0.0, canal_top - 2.0 * TILE, bounds.size.x, bounds.size.y - canal_top + 2.0 * TILE),
			0.12, -5.0, true, 11)


func _building_at(x: int) -> int:
	for i: int in STREET_BUILDINGS.size():
		if x >= STREET_BUILDINGS[i].x and x < STREET_BUILDINGS[i].y:
			return i
	return 0


func _place_street_tile(x: int, y: int, row: String, building: int) -> void:
	var cell := Vector2i(x, y)
	var wall_kind: int = STREET_BUILDINGS[building].z
	match row:
		"roof":
			_overhead.set_cell(cell, 0, _atlas(12 + building % 2))
		"cornice":
			_walls.set_cell(cell, 0, _atlas(8))
		"wall":
			_walls.set_cell(cell, 0, _atlas(_pick([10, 11] if wall_kind == 1 else [6, 7], x, y)))
		"plinth":
			_walls.set_cell(cell, 0, _atlas(9))
		"flag":
			_ground.set_cell(cell, 0, _atlas(_pick([3, 4], x, y)))
		"kerb":
			_ground.set_cell(cell, 0, _atlas(5))
		"cobble":
			_ground.set_cell(cell, 0, _atlas(_pick([0, 1, 2], x, y)))
		"canal_edge":
			_ground.set_cell(cell, 0, _atlas(16))
		"water":
			_ground.set_cell(cell, 0, _atlas(14))  # animated: water_a <-> water_b


# --- Interior --------------------------------------------------------------------------------------

func _build_interior() -> void:
	var room := Rect2(Vector2.ZERO, Vector2(ROOM_SIZE * TILE))
	bounds = room.grow(16.0)
	ambient = Color(0.36, 0.32, 0.36)
	# The space around the room: Night 1, excluded from every light (light_mask 0) so nothing spills.
	var void_rect := Polygon2D.new()
	var outer := room.grow(480.0)
	void_rect.polygon = PackedVector2Array([outer.position, Vector2(outer.end.x, outer.position.y), outer.end,
			Vector2(outer.position.x, outer.end.y)])
	void_rect.color = NIGHT_1
	void_rect.light_mask = 0
	add_child(void_rect)
	move_child(void_rect, 0)
	var last_row: int = ROOM_SIZE.y - 1
	var last_col: int = ROOM_SIZE.x - 1
	for y: int in ROOM_SIZE.y:
		for x: int in ROOM_SIZE.x:
			var cell := Vector2i(x, y)
			if x == 0 or x == last_col:  # side walls seen from above: the cap tile turned on its side
				var flags: int = TileSetAtlasSource.TRANSFORM_TRANSPOSE
				if x == last_col:
					flags |= TileSetAtlasSource.TRANSFORM_FLIP_H
				_walls.set_cell(cell, 0, _atlas(4), flags)
			elif y == 0:
				_walls.set_cell(cell, 0, _atlas(4))
			elif y == 1:
				_walls.set_cell(cell, 0, _atlas(2))
			elif y == 2:
				_walls.set_cell(cell, 0, _atlas(3))
			elif y == last_row:  # the cut-away front wall: just its cap, edge facing the room
				_walls.set_cell(cell, 0, _atlas(4), TileSetAtlasSource.TRANSFORM_FLIP_V)
			else:
				_ground.set_cell(cell, 0, _atlas(_pick([0, 0, 1], x, y)))
	_place_rug()
	for entry: Array in ROOM_PROPS:
		var prop: Sprite2D = _add_prop(entry[0], entry[1], sorted)
		if prop.name == "desk":
			# Candelabra base on the desk top (the desk's top surface is about 19 px above its feet).
			var candelabra: Sprite2D = _add_prop("candelabra", Vector2(-6.0, -16.0), prop)
			# The room's one strong warm light, at the flames (cell rows 31-32 => 16 px above its origin).
			# Radius about 128 px: a pool around the desk that falls off to darker corners.
			_add_light(prop.position + candelabra.position + Vector2(0.0, -16.0), LAMP_LIGHT, 1.5, 2.0, 0.08,
					_stepped)
	# A weak cool fill from the rainy window (not a second warm source).
	_add_light(Vector2(152.0, 66.0), MOON_LIGHT, 0.3, 0.9, 0.0, _stepped)
	route_points = ROOM_ROUTE.duplicate()
	route_pauses = ROOM_PAUSES.duplicate()
	capture_spot = Vector2(200.0, 124.0)


func _place_rug() -> void:
	for y: int in range(RUG.position.y, RUG.end.y):
		for x: int in range(RUG.position.x, RUG.end.x):
			var col: int = 0 if x == RUG.position.x else (2 if x == RUG.end.x - 1 else 1)
			var bottom: bool = y == RUG.end.y - 1
			var index: int
			if y == RUG.position.y or bottom:
				index = [5, 6, 9][col]  # top row; the bottom edge reuses it flipped
			else:
				index = [8, 7, 10][col]
			_ground_detail.set_cell(Vector2i(x, y), 0, _atlas(index),
					TileSetAtlasSource.TRANSFORM_FLIP_V if bottom else 0)


# --- Shared building blocks ------------------------------------------------------------------------

func _make_tile_set(texture: Texture2D, count: int, animated_index: int) -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(TILE, TILE)
	for i: int in count:
		if animated_index >= 0 and i == animated_index + 1:
			continue  # the second frame of the animated tile
		source.create_tile(_atlas(i))
		if i == animated_index:
			source.set_tile_animation_frames_count(_atlas(i), 2)
			source.set_tile_animation_frame_duration(_atlas(i), 0, 0.7)
			source.set_tile_animation_frame_duration(_atlas(i), 1, 0.7)
	tile_set.add_source(source, 0)
	return tile_set


func _add_layer(layer_name: String, tile_set: TileSet) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = layer_name
	layer.tile_set = tile_set
	add_child(layer)
	return layer


func _atlas(index: int) -> Vector2i:
	return Vector2i(index % ATLAS_COLUMNS, floori(index / float(ATLAS_COLUMNS)))


## A stable pseudo-random variant per cell, so the layout is identical on every run.
func _pick(options: Array, x: int, y: int) -> int:
	var h: int = absi((x * 73856093) ^ (y * 19349663))
	return options[h % options.size()]


func _prop_region(prop: String) -> Rect2i:
	var index: int = PROP_INDEX[prop]
	return Rect2i(Vector2i(index % PROP_COLUMNS, floori(index / float(PROP_COLUMNS))) * PROP_CELL, PROP_CELL)


## A prop sprite with its origin at the bottom centre of its 32x48 cell.
func _add_prop(prop: String, origin: Vector2, parent: Node) -> Sprite2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = PROPS
	atlas.region = Rect2(_prop_region(prop))
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.centered = false
	sprite.offset = Vector2(-PROP_CELL.x / 2.0, -PROP_CELL.y)
	sprite.position = origin
	var count: int = parent.get_children().filter(func(n: Node) -> bool: return str(n.name).begins_with(prop)).size()
	var interactable: bool = prop == "door" or prop.begins_with("clue_")
	sprite.name = prop if count == 0 and (interactable or prop == "desk") else "%s_%d" % [prop, count]
	parent.add_child(sprite)
	if prop in EMISSIVE_PROPS:
		_add_emissive_overlay(sprite, prop)
	if interactable:
		interactables.append(sprite)
		if prop.begins_with("clue_"):
			clues.append(sprite)
	if prop == "lamp_post":
		# The light sits a little below the lantern so the pool lands on the pavement around the post.
		_add_light(origin + Vector2(0.0, -30.0), LAMP_LIGHT, 1.0, 1.35, 0.06, _stepped)
	return sprite


## Draws the prop's Candle-ramp pixels again with an unshaded material, so they stay bright under the
## night tint while the rest of the prop is lit normally.
func _add_emissive_overlay(sprite: Sprite2D, prop: String) -> void:
	var frame: Image = _props_image.get_region(_prop_region(prop))
	var glow := Image.create_empty(frame.get_width(), frame.get_height(), false, Image.FORMAT_RGBA8)
	for y: int in frame.get_height():
		for x: int in frame.get_width():
			var c: Color = frame.get_pixel(x, y)
			if c.a > 0.0 and c.to_html(false) in EMISSIVE_COLOURS:
				glow.set_pixel(x, y, c)
	var overlay := Sprite2D.new()
	overlay.name = "Glow"
	overlay.texture = ImageTexture.create_from_image(glow)
	overlay.centered = false
	overlay.offset = sprite.offset
	overlay.material = unshaded_material()
	sprite.add_child(overlay)


func _add_light(pos: Vector2, color: Color, energy: float, scale_factor: float, flicker_amount: float,
		stepped: bool) -> void:
	var light := PointLight2D.new()
	light.position = pos
	light.color = color
	light.energy = energy
	light.texture = light_texture(stepped)
	light.texture_scale = scale_factor
	_lights_node.add_child(light)
	_lights.append(light)
	_light_base.append(energy)
	_light_flicker.append(flicker_amount)
	_light_phase.append(_rng.randf() * TAU)


## The M2 trial's radial light: 3 hard bands when stepped, the same stops interpolated when smooth.
static func light_texture(stepped: bool) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 1.0])
	gradient.colors = PackedColorArray([
		Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0.0),
	])
	if stepped:
		gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


static func unshaded_material() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return mat


## An uncompressed RGBA8 copy, so get_pixel and get_region behave the same for every import setting.
static func _rgba(image: Image) -> Image:
	var copy: Image = image.duplicate()
	if copy.is_compressed():
		copy.decompress()
	copy.convert(Image.FORMAT_RGBA8)
	return copy


## The current frame of a Sprite2D whose texture is an AtlasTexture, as an Image (flip_h applied).
static func frame_image(texture: Texture2D, flip_h: bool) -> Image:
	var atlas := texture as AtlasTexture
	var img: Image = _rgba(atlas.atlas.get_image()).get_region(Rect2i(atlas.region))
	if flip_h:
		img.flip_x()
	return img
