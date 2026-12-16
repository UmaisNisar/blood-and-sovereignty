class_name MapOverlay
extends RefCounted
## The Gravenholm map's knowledge layer (M14 addendum 2, F6; reworked for the illustrated plate, §4E), built from the
## district mask: which district each map pixel is in, how far it is from its district's edge, and the quiet image
## MapCanvas draws over the plate. The plate (geography, streets, landmarks) comes first, so this layer stays faint:
## - **boundaries** between districts: a thin dotted ink line at low alpha, whatever Adrian knows (the town's shape
##   is common knowledge); MapCanvas inks a district's whole edge only while it is selected or hovered;
## - **a known holder** (confirmed or rumoured): a faint band of the house's dark just inside the district's edge,
##   continuous when confirmed, broken into dashes when rumoured; **contested** ground alternates the house's two
##   tones along it. Never a wash, a hatch or a fill: the seal by the name and the info column carry the rest;
## - **unknown:** nothing at all.
## Water is never banded. Built once per mask (the lookups) and once per change of states (the image); whole pixels.

const NIGHT_6 := Color("#5A7096")
const NIGHT_7 := Color("#8397B8")
const INK := Color("#2E1E1A")
## The band's rings, inward from the district's edge (ring 1 is the edge itself, where the boundary dots sit).
const BAND_FROM := 2
const BAND_TO := 3
## Pixels this far from the edge are tracked.
const MAX_RING := 3
const BAND_ALPHA := 0.42
const RUMOURED_BAND_ALPHA := 0.32
## Contested and rumoured bands change every this many pixels along the boundary.
const SEGMENT := 3
const BOUNDARY_ALPHA := 0.5

var size: Vector2i = Vector2i.ZERO
## Per pixel (y * width + x): the district's index in MapData.districts + 1, or 0 (sea, harbour, frame).
var index: PackedByteArray = PackedByteArray()
## Per pixel: 1 on the district's edge (next to anything else), 2..MAX_RING further in, 0 deeper or outside.
var ring: PackedByteArray = PackedByteArray()
## Per pixel: 1 where the plate shows water (never washed).
var water: PackedByteArray = PackedByteArray()
## Pixels between two districts (each pair once): the dashed boundary.
var boundary: PackedVector2Array = PackedVector2Array()


## The lookups for `data`'s mask and plate; null without a mask (the greybox map draws from the polygons).
static func from_data(data: MapData) -> MapOverlay:
	if data == null or data.mask == null:
		return null
	var made := MapOverlay.new()
	made._read(data)
	return made


## The district id at map pixel `at`, or empty.
func district_at(data: MapData, at: Vector2i) -> StringName:
	if at.x < 0 or at.y < 0 or at.x >= size.x or at.y >= size.y:
		return &""
	var i: int = index[at.y * size.x + at.x]
	return data.districts[i - 1].id if i > 0 and i <= data.districts.size() else &""


## District `which`'s pixels on ring `depth` (1 is its edge), for the selection outline.
func ring_pixels(which: int, depth: int) -> PackedVector2Array:
	var found := PackedVector2Array()
	for i: int in index.size():
		if index[i] == which + 1 and ring[i] == depth:
			found.append(Vector2(i % size.x, floori(i / float(size.x))))
	return found


## The knowledge layer: for district i, `states[i]` (MapKnowledge.CONFIRMED, RUMOURED or UNKNOWN), `palettes[i]`
## (the house's [dark, light] colours, unused while unknown) and `contested[i]`.
func image(states: Array[StringName], palettes: Array[Array], contested: Array[bool]) -> Image:
	var made := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for i: int in index.size():
		var which: int = index[i] - 1
		if which < 0 or which >= states.size() or ring[i] < BAND_FROM or ring[i] > BAND_TO or water[i] == 1:
			continue
		var x: int = i % size.x
		var y: int = floori(i / float(size.x))
		var colour: Color = band_colour(states[which], palettes[which], contested[which], x, y)
		if colour.a > 0.0:
			made.set_pixel(x, y, colour)
	for pixel: Vector2 in boundary:
		if is_dotted(pixel):
			made.set_pixelv(Vector2i(pixel), Color(INK, BOUNDARY_ALPHA))
	return made


## Whether boundary pixel `pixel` carries a dot (every other pixel along the line).
static func is_dotted(pixel: Vector2) -> bool:
	return (int(pixel.x) + int(pixel.y)) % 2 == 0


## The band's colour at (x, y) for a district in `state`: transparent while unknown and in a rumoured band's gaps.
static func band_colour(state: StringName, palette: Array, mixed: bool, x: int, y: int) -> Color:
	var segment: bool = floori((x + y) / float(SEGMENT)) % 2 == 0
	match state:
		MapKnowledge.CONFIRMED:
			return Color(palette[0] if segment or not mixed else palette[1], BAND_ALPHA)
		MapKnowledge.RUMOURED:
			return Color(palette[0], RUMOURED_BAND_ALPHA) if segment else Color.TRANSPARENT
	return Color.TRANSPARENT


func _read(data: MapData) -> void:
	var mask: Image = data.mask.get_image()
	size = Vector2i(mask.get_width(), mask.get_height())
	index.resize(size.x * size.y)
	ring.resize(size.x * size.y)
	water.resize(size.x * size.y)
	var by_colour: Dictionary[Color, int] = {}
	for i: int in data.districts.size():
		by_colour[data.districts[i].mask_colour] = i + 1
	for y: int in size.y:
		for x: int in size.x:
			var here: Color = mask.get_pixel(x, y)
			index[y * size.x + x] = by_colour.get(here, 0) if here.a >= 0.5 else 0
	if data.illustration != null:
		var plate: Image = data.illustration.get_image()
		if plate.get_size() == size:
			for y: int in size.y:
				for x: int in size.x:
					var colour: Color = plate.get_pixel(x, y)
					water[y * size.x + x] = 1 if colour.is_equal_approx(NIGHT_7) or colour.is_equal_approx(NIGHT_6) else 0
	_rings()


## Ring 1: a district pixel with a 4-neighbour in another district, outside every district or off the map.
## Then each further ring, up to MAX_RING. Boundary: ring-1 pixels whose right or lower neighbour is another district.
func _rings() -> void:
	var frontier: Array[int] = []
	for i: int in index.size():
		if index[i] == 0:
			continue
		var x: int = i % size.x
		var y: int = floori(i / float(size.x))
		var edge: bool = false
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var at: Vector2i = Vector2i(x, y) + step
			var other: int = 0 if at.x < 0 or at.y < 0 or at.x >= size.x or at.y >= size.y else index[at.y * size.x + at.x]
			if other != index[i]:
				edge = true
				if other != 0 and (step == Vector2i.RIGHT or step == Vector2i.DOWN):
					boundary.append(Vector2(x, y))
		if edge:
			ring[i] = 1
			frontier.append(i)
	for depth: int in range(2, MAX_RING + 1):
		var next: Array[int] = []
		for i: int in frontier:
			for offset: int in [-1, 1, -size.x, size.x]:
				var j: int = i + offset
				if j < 0 or j >= index.size() or (absi(offset) == 1 and floori(j / float(size.x)) != floori(i / float(size.x))):
					continue
				if index[j] == index[i] and ring[j] == 0:
					ring[j] = depth
					next.append(j)
		frontier = next
