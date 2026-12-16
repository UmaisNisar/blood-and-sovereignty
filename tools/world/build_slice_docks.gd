extends RefCounted
## M13: the Lowtown quay, loc_slice_docks (docs/quests/quest_slice_factors_books.md, "Art list" and beats 3, 4, 9,
## 10). Built by build_slice.gd with build_demo.gd's building blocks; not run on its own. `[PROPOSED]`.
##
## One canal quay, 70 x 23 tiles (1120 x 368 px, about 1.75 screens), lamplit and inviting: navy night, warm
## lamps and windows, water and moored boats. West to east along the house fronts:
## - the chandler's (Adrian's room is upstairs: the door to the HQ, spawn `from_hq`);
## - the Anchor tavern, the crane at the water, Hanne's lamp by the edge;
## - the seamen's mission: its bench under a wall lantern is the quay's SavePoint (spawn `rest`); a short pier;
## - Draven's watch box (olive and iron; the frame's plant, an NpcHook) before a small boarded house;
## - the Sable warehouse behind its gate yard: an iron fence with an open gate. Two Sable quay guards patrol the yard
##   across the path from the gate to the cargo door (spawn `warehouse_front`), in opposite directions, so a patient
##   player can time a crossing behind both; a cone or a hit alarms both (`alarm_radius` covers the yard).
## - South of the fence the quay runs on to the east end: the tally slip by the gate, the drag marks and the canal
##   hatch above the quay ladder (spawn `warehouse_hatch`).
##
## M14 (plan E11; owner R15, R16, R17), with agent A1's kit (art_source/environment/M14_ATLAS_NOTES.md):
## - **Architecture (R17).** Each building is stacked from the facade kit: its own roof (slate, or the Anchor's
##   pantiles) with ridge, eaves and chimneys, a gable over the Anchor's and the mission's doors, its own wall material
##   (masonry, brick, lime render, boards; the warehouse brick to its parapet, no roof seen), quoins at the corners,
##   sash windows, its plinth, and a framed door with its sign: the chandler's shopfront, the Anchor's lit door and
##   sign, the mission's door and sign, the Sable cargo doorway. Rooflines alternate (a building's `drop`). Overlay
##   tiles go on two extra layers, `Facade` (over Walls) and `RoofDetail` (over Overhead).
## - **Composition (R15).** Three bands: the walk along the fronts (each building's own things against its own wall),
##   the roadway (clear), and the working edge (the crane with its netted load and a pallet, the fish stall at the pier
##   with nets and boxes, mooring posts and bollards opposite the boats). The anchor (R15: "an anchor in the middle of
##   a road") is in the chandler's display; the dray stands at the Anchor's cellar flap; the pump at the boarded
##   house; Sable's pallets by its doorway. The yard's west side is the iron fence, not a tower of crates.
## - **The canal hatch (R16).** A1's iron grating in a granite kerb on the last quay row, right above the quay
##   ladder, with its own lamp, and drag marks (visible, subtle) from the Sable gate to it. Before it is found,
##   looking at it finds it (the drag marks' and Hanne's consequence); then the lid stands open and it is the door
##   down. M13's door was on the coping at the quay's end with nothing drawn there: the prompt came from nowhere.
## - **Pass 2 (lead: "the roadway is a wide, empty band").** The road has structure: a kerb edges the walk (the lamps
##   stand on it); A1's setts road with two wheel ruts and its own kerbs runs along the middle; on the cobbles between
##   walk and road, a roadside horse trough between two posts and a lamp; the lamplighter's ladder at one lamp (he is
##   on his round). The crane's cargo is staged at the road's edge, a handcart and a dropped crate wait by the Sable
##   fence, lamplit puddles shimmer, and a little straw, hay, a rope end and a dropped cap lie where people work. Once the captives are free, two of the freed dockhands
##   stand at the Anchor's door (no dialogue; `[PROPOSED]`). Nothing west of the yard is near the guards' patrol or
##   the crossing.
## - **F5, population (owner, 2026-11-08).** The quay at the end of a winter night has people on it. Townsfolk
##   (Npcs: a line or two each, **no Feedable**, so never fed on): the lamplighter at his ladder, a fishwife packing up
##   her stall at the pier, two dockhands off shift by the crane. No hostile was added here: the yard guards' alarm
##   covers their whole yard (400 px), so a Sable lookout anywhere near the gate would join the tuned gate fight as a
##   third man, and the only quay outside that reach is Adrian's own doorstep. The new hostiles are in the warehouse.

const Builder := preload("res://tools/world/build_demo.gd")
const Slice := preload("res://tools/world/build_slice.gd")
const Texts := preload("res://tools/world/slice_texts.gd")

const SIZE := Vector2i(70, 23)
## Row kinds, top to bottom (build_demo.gd's `_paint` kinds): house fronts y 0-112, the quay y 112-288, the coping
## y 288-304, the canal y 304-368. A building's own front rows come from `front_row` (its roof may come lower).
const ROWS: Array[String] = [
	"roof", "roof", "cornice", "wall", "wall", "wall", "plinth",
	"flag", "flag", "cobble", "cobble", "cobble", "cobble", "cobble", "cobble", "cobble", "cobble", "flag",
	"canal_edge", "water", "water", "water", "water",
]
const PLINTH_ROW := 6
const EDGE_ROW := 18
const FIRST_WATER_ROW := 19
## Wall materials and roofs.
enum Wall { MASONRY, BRICK, RENDER, BOARDS }
enum Roof { SLATE, PANTILE, NONE }
## The buildings, west to east: first and end column, wall, roof, how many rows the roof comes down (0: the cornice on
## row 2; 1: the roof over row 2, the cornice on row 3), the gable's first column (-1: none; stepped on brick, plain
## otherwise), chimney columns.
const BUILDINGS: Array[Dictionary] = [
	{"name": "chandler", "from": 0, "to": 12, "wall": Wall.MASONRY, "roof": Roof.SLATE, "drop": 0, "gable": -1,
		"chimneys": [2, 9]},
	{"name": "anchor", "from": 12, "to": 26, "wall": Wall.BRICK, "roof": Roof.PANTILE, "drop": 1, "gable": 18,
		"chimneys": [14, 23]},
	{"name": "mission", "from": 26, "to": 38, "wall": Wall.RENDER, "roof": Roof.SLATE, "drop": 0, "gable": 31,
		"chimneys": [27, 36]},
	{"name": "house", "from": 38, "to": 45, "wall": Wall.BOARDS, "roof": Roof.SLATE, "drop": 1, "gable": -1,
		"chimneys": [43]},
	{"name": "warehouse", "from": 45, "to": 70, "wall": Wall.BRICK, "roof": Roof.NONE, "drop": 0, "gable": -1,
		"chimneys": []},
]
const WAREHOUSE_FIRST_COLUMN := 45
## Facade windows: [column, top row, kind]. Kinds: "lit", "dark", "shut" (1 x 2 sashes), "small_lit", "small_dark".
const FACADE_WINDOWS: Array[Array] = [
	[7, 3, "small_lit"], [10, 3, "small_lit"],  # the chandler's: Adrian's lamp upstairs
	[15, 4, "lit"], [22, 4, "lit"],  # the Anchor
	[28, 3, "lit"], [36, 3, "lit"],  # the mission, either side of its gable
	[39, 4, "shut"], [42, 4, "small_lit"],  # the boarded house
	[47, 3, "dark"], [49, 3, "dark"], [55, 3, "dark"], [65, 3, "dark"], [67, 3, "dark"],  # the warehouse
	[47, 1, "small_dark"], [49, 1, "small_dark"], [55, 1, "small_dark"], [57, 1, "small_dark"],
	[65, 1, "small_dark"], [67, 1, "small_dark"],
]

## Doors stand on the plinth line (y 112); a door's spawn is a step below it, out of its reach.
const SPAWN_DROP := Vector2(0, 28)
const HQ_DOOR := Vector2(96, 112)
const TAVERN_DOOR := Vector2(312, 112)
const MISSION_DOOR := Vector2(520, 112)
const HOUSE_DOOR := Vector2(704, 112)
## The cargo doorway (A1's 64-wide arch) and its threshold.
const CARGO_DOOR := Vector2(976, 112)
## The loading hatch (1 x 2 tiles, column 52, rows 3-4) and the hoist above it.
const LOADING_HATCH_COLUMN := 52
## The chandler's: the shopfront west of Adrian's door, the display (the anchor, rope, oars) east of it.
const SHOPFRONT := Vector2(40, 112)
const DISPLAY := Vector2(152, 132)

## The bench (feet) against the mission's front; the SavePoint at its front edge, `rest` a step below.
const BENCH := Vector2(480, 130)
const BENCH_USE := Vector2(480, 134)
const REST := Vector2(480, 164)
## The mission's notice board and its point of use.
const NOTICE_BOARD := Vector2(560, 130)

## The gate yard: x 720-1120, y 112-240. The fence on row 15 (y 240-256) with the gate at columns 52-53.
const FENCE_ROW := 15
const GATE_COLUMNS: Array[int] = [52, 53]
const YARD_WEST := 720.0
## The yard's west side (solid): M14, the iron fence turned north (M13: a wall of crates).
const CRATE_WALL := Rect2(704, 112, 16, 144)
## The guards (Guard scene). Each walks its line and back, opposite to the other, along the yard's middle: more
## than 49 px from the cargo door's spawn and from the hatch's (a cone of 72 px and 35 degrees, widened by the
## feet's 5 px margin, never reaches 48.2 px across its axis, so both are safe to arrive at), and above the fence.
## The first starts west facing east, the second east facing west.
## (Arrays of Vector2, made packed when set: a const collection of packed arrays from literals crashes in 4.7.2.)
const GUARD_PATROLS: Array[Array] = [
	[Vector2(752, 194), Vector2(1088, 194)],
	[Vector2(1088, 216), Vector2(752, 216)],
]
const GUARD_FACING: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]
## M14 (lead; agents B, C): each guard's own feed and defeat consequences and the flag that keeps it gone once down
## (anti-farming), and B2's feeding amount (Health; §4C G3 removed Adrian's Blood). Feeding records only the down flag
## (Q-59: no tag).
const GUARD_WIRING: Array[Array] = [
	[&"csq_slice_quay_guard_a_fed", &"csq_slice_quay_guard_a_fought", &"flag_slice_quay_guard_a_down"],
	[&"csq_slice_quay_guard_b_fed", &"csq_slice_quay_guard_b_fought", &"flag_slice_quay_guard_b_down"],
]
const GUARD_FEED_HEALTH := 20
## M14 §4C G8 (agent E): the two walk a paired beat, crossing in the yard's middle twice a cycle (about every 12.6 s,
## whatever their phase), so each expects to see the other: one that hasn't for 20 s goes to where it last saw him.
## Either finds the other's body if it lies in its cone (the yard is open: no wall hides one), and calls out.
const GUARD_PAIR := &"sable_quay_yard"
## The alarm reaches every point of both patrols from every other (the yard is 336 px across).
const GUARD_ALARM_RADIUS := 400.0
## The tally slip by the gate, outside the fence.
const TALLY_SLIP := Vector2(788, 278)
## M14 (R16): the canal hatch (A1's `canal_hatch_closed`/`_open`, an identical granite kerb) on the last quay row right
## above the quay ladder (column 65), feet on the row's bottom edge. The door's origin is the kerb's middle; the open
## shaft is solid (the kerb's inside). Its spawn beside it, east, facing it (out of reach, within a step of it, and clear
## of the yard guards' cones); its lamp further east.
const LADDER_COLUMN := 65
const HATCH_FEET := Vector2(1048, 288)
const HATCH := Vector2(1048, 278)
const HATCH_SHAFT := Rect2i(-12, -18, 24, 16)
const HATCH_SPAWN := Vector2(1076, 280)
const HATCH_LAMP := Vector2(1100, 272)
## The drag marks: a trail of floor decals (always drawn, subtle) from the gate to the hatch, each a rotated copy of
## the decal (its scuffed start toward the gate); over the last one, the Senses clue (rim and inspect).
const DRAG_TRAIL: Array[Vector2] = [Vector2(926, 276), Vector2(974, 276), Vector2(1022, 276)]
const DRAG_MARKS_FEET := Vector2(1022, 276)
const DRAG_MARKS := Vector2(998, 276)
## M14 (E4): hint zones: a few steps out of the HQ door (before the drag marks), and by the canal hatch.
const HINT_SENSES := Rect2(144, 144, 64, 96)
const HINT_HATCH := Rect2(992, 260, 112, 28)
## The gate yard's edge, outside the fence by the gate (agent C's `hint_grasp`).
const HINT_GRASP := Rect2(800, 258, 96, 28)
## M14 (F8, QA): the bench, the quay's save point: a strip on its approach, in front of the seat, that the `rest` spawn
## (feet at y 164) stays clear of, so a load or a respawn at the bench doesn't fire it on arrival over the arrival hints.
const HINT_BENCH := Rect2(464, 130, 32, 16)
## Hanne's lamp by the water, Hanne beside it, and Bram there once he is home.
const HANNE_LAMP := Vector2(320, 278)
const HANNE := Vector2(300, 274)
const BRAM := Vector2(344, 270)
## Draven's watch box (feet), its lamp and its point of use.
const WATCH_BOX := Vector2(640, 140)
const WATCH_BOX_USE := Vector2(640, 146)
## Gas lamps (M3 lamp posts): a rhythm along the walk's edge (the chandler's, the tavern, the mission) and at the water
## where people work (the pier, the Sable gate's two posts). Hanne's and the hatch's are their own.
const LAMPS: Array[Vector2] = [Vector2(56, 150), Vector2(216, 150), Vector2(424, 150), Vector2(600, 272),
		Vector2(816, 268), Vector2(880, 268)]
## Wall lanterns (docks prop 7, wall-mounted: feet below the bracket) and their lights: the mission's, beside its
## door over the bench, and either side of the Sable doorway.
const WALL_LANTERNS: Array[Vector2] = [Vector2(488, 104), Vector2(936, 104), Vector2(1016, 104)]
## Pass 2: the road west of the yard (columns before the yard's fence): the kerb row, the two wheel-track rows, and the
## traffic island (its lamp, trough and posts).
const ROAD_END_COLUMN := 44
const KERB_ROW := 9
## A1's setts road, top to bottom (rows 11-15): its north kerb, a rut, setts, a rut 32 px from the first, its south kerb.
const ROAD_ROWS: Array[int] = [11, 12, 13, 14, 15]
## The roadside (row 10, on the cobbles between the walk and the road): the trough between two posts, a lamp.
const ISLAND_LAMP := Vector2(624, 176)
const ISLAND_TROUGH := Vector2(360, 174)
const ISLAND_POSTS: Array[Vector2] = [Vector2(330, 174), Vector2(390, 174)]
## The lamplighter's ladder against the tavern's kerb lamp (one ladder, one lamp).
const LADDER_LAMP := Vector2(216, 150)
## Lamplit puddles (2-frame shimmer) under or by the lamps, on their own glowing layer, and the litter (cells).
const PUDDLES: Array[Vector2i] = [Vector2i(3, 10), Vector2i(13, 10), Vector2i(26, 10), Vector2i(27, 11), Vector2i(19, 16),
		Vector2i(37, 16)]
const LITTER: Array[Array] = [
	[Vector2i(22, 9), "hay"], [Vector2i(24, 9), "straw"], [Vector2i(14, 16), "rope"], [Vector2i(17, 8), "cap"],
	[Vector2i(30, 8), "leaves"], [Vector2i(33, 16), "straw"], [Vector2i(41, 16), "hay"],
]
## B3's drag trail under Senses, from the gate to the hatch (location coordinates, walking order).
const SENSES_DRAG_TRAIL: Array[Vector2] = [Vector2(866, 266), Vector2(930, 270), Vector2(990, 274), Vector2(1034, 278)]
## F5: the townsfolk: [character, dialogue title, frames key, feet, facing, node name].
const TOWNSFOLK: Array[Array] = [
	[&"char_slice_lamplighter", "lamplighter", &"lamplighter", Vector2(236, 156), Vector2.LEFT, "Lamplighter"],
	[&"char_slice_fishwife", "fishwife", &"fishwife", Vector2(548, 266), Vector2.DOWN, "Fishwife"],
	[&"char_slice_dockhand", "dockhand_a", &"shift_dockhand_a", Vector2(152, 230), Vector2.RIGHT, "DockhandA"],
	[&"char_slice_dockhand", "dockhand_b", &"shift_dockhand_b", Vector2(176, 226), Vector2.LEFT, "DockhandB"],
]
## M14 addendum 4 (agent L; H4): the townsfolk's light routines, by node name: [stops (the first where they stand),
## seconds at each, facing at each, the stops where they gesture]. The lamplighter checks the next lamp along the walk
## and goes back to his ladder; the fishwife works between her boxes and the stall; the dockhands talk by the crane, B
## stepping over to the handcart now and then. Every leg is clear of the furniture (tests/m14/living_routes_test.gd).
const ROUTINES: Dictionary[String, Array] = {
	"Lamplighter": [[Vector2(236, 156), Vector2(404, 158)], [7.0, 5.0], [Vector2.LEFT, Vector2.RIGHT], [0, 1]],
	"Fishwife": [[Vector2(548, 266), Vector2(512, 268)], [6.0, 5.0], [Vector2.DOWN, Vector2.DOWN], [0, 1]],
	"DockhandA": [[Vector2(152, 230)], [5.0], [Vector2.RIGHT], [0]],
	"DockhandB": [[Vector2(176, 226), Vector2(176, 252)], [6.5, 3.0], [Vector2.LEFT, Vector2.DOWN], [0, 1]],
}
## Pass 2: the freed dockhands at the Anchor's door (frames key, feet), present once the captives are free.
const TAVERN_FOLK: Array[Array] = [[&"captive_dockhand_a", Vector2(250, 140)], [&"captive_dockhand_b", Vector2(264, 146)]]

var _b: Builder
var _s: Slice
## M14: the overlay layers (A1's kit): over the walls, and over the roofs.
var _facade: TileMapLayer
var _roof_detail: TileMapLayer


func _init(builder: Builder, slice: Slice) -> void:
	_b = builder
	_s = slice


func docks() -> Location:
	var bounds := Rect2i(Vector2i.ZERO, SIZE * Builder.TILE)
	var location: Location = _b._location(Slice.DOCKS, bounds, "ambient_street", load(Slice.DOCKS_TILE_SET))
	_facade = _overlay_layer(location, _b._walls, "Facade")
	_roof_detail = _overlay_layer(location, _b._overhead, "RoofDetail")
	_paint()
	_b._edge_blockers([Rect2(-16.0, 0.0, 16.0, bounds.size.y), Rect2(bounds.size.x, 0.0, 16.0, bounds.size.y)])
	_fronts()
	_walk_props()
	_edge_props()
	_road()
	_water()
	_lights()
	_hq_door()
	_bench()
	_watch_box()
	_people()
	_gate_yard()
	_hatch_side()
	_senses()
	return location


## M14 (agent B3, agent C): Senses-only pieces: the drag trail to the hatch, the gold key rim on the hatch and the
## watch box (the quest's objects), and the Senses notes from Texts.SENSES_NOTES.
func _senses() -> void:
	_s.senses_trail(_b._floor_props, PackedVector2Array(SENSES_DRAG_TRAIL), 1, [_s.flag(&"flag_slice_active")],
			"SensesDragTrail")
	_s.key_rim(_b._floor_props.get_node(^"CanalHatch"))
	_s.key_rim(_b._sorted.get_node(^"CanalHatchOpen"))
	_s.key_rim(_b._sorted.get_node(^"WatchBox"))
	_s.place_senses_notes(_b._root as Location)


## A TileMapLayer on the docks' TileSet right after `below` in the location.
func _overlay_layer(location: Location, below: TileMapLayer, node_name: String) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.tile_set = below.tile_set
	_b._add(location, layer, node_name)
	location.move_child(layer, below.get_index() + 1)
	return layer


# --- Tiles ------------------------------------------------------------------------------------------------

func _paint() -> void:
	for y: int in ROWS.size():
		for x: int in SIZE.x:
			var cell := Vector2i(x, y)
			if y > PLINTH_ROW:
				_b._paint(cell, ROWS[y], 0, 0)
			else:
				_front_cell(cell, building_at(x))
	_overlays()
	# The loading hatch (1 x 2) in the warehouse front.
	_s.tile(_b._walls, Vector2i(LOADING_HATCH_COLUMN, 3), Slice.DT.HATCH_TOP)
	_s.tile(_b._walls, Vector2i(LOADING_HATCH_COLUMN, 4), Slice.DT.HATCH_BOTTOM)
	# The gate yard's fence: the iron railing, solid, with the open gate.
	for x: int in range(WAREHOUSE_FIRST_COLUMN, SIZE.x):
		if not x in GATE_COLUMNS:
			_s.tile(_b._walls, Vector2i(x, FENCE_ROW), Slice.DT.RAILING)
	# The quay's rail along the coping where nobody needs the water: the west end and along the yard.
	for x: int in range(0, 4) + range(46, 64):
		_s.tile(_b._overhead, Vector2i(x, EDGE_ROW), Slice.DT.RAILING)
	# The ladder down the coping under the canal hatch, and steps down to the water by the crane.
	_s.tile(_b._ground, Vector2i(LADDER_COLUMN, EDGE_ROW), Slice.DT.LADDER)
	_s.tile(_b._ground, Vector2i(16, EDGE_ROW), Slice.DT.STEPS)
	# A short pier at columns 34-36, rows 18-20 deck, row 21 its end.
	for y: int in range(EDGE_ROW, EDGE_ROW + 3):
		_s.tile(_b._ground, Vector2i(34, y), Slice.DT.PIER_EDGE_L)
		_s.tile(_b._ground, Vector2i(35, y), Slice.DT.PIER_DECK)
		_s.tile(_b._ground, Vector2i(36, y), Slice.DT.PIER_EDGE_R)
	_s.tile(_b._ground, Vector2i(34, EDGE_ROW + 3), Slice.DT.PIER_END_L)
	_s.tile(_b._ground, Vector2i(35, EDGE_ROW + 3), Slice.DT.PIER_END)
	_s.tile(_b._ground, Vector2i(36, EDGE_ROW + 3), Slice.DT.PIER_END_R)
	# The doorsteps (A1's step tiles on the first quay row) under the framed doors, and the Anchor's cellar flap.
	for door: Vector2 in [HQ_DOOR, TAVERN_DOOR, MISSION_DOOR]:
		var col: int = floori(door.x / Builder.TILE)
		_facade_tile(_b._ground, Vector2i(col - 1, 7), Slice.FT.STEP_L)
		_facade_tile(_b._ground, Vector2i(col, 7), Slice.FT.STEP_R)
	_facade_tile(_b._ground, Vector2i(22, 7), Slice.FT.CELLAR_FLAP)
	_facade_tile(_b._ground, Vector2i(40, 7), Slice.FT.COAL_PLATE)
	# Pass 2: the kerb along the walk, and A1's setts road (kerbs, ruts, setts) along the middle.
	var road: Array[int] = [Slice.P2.SETTS_KERB_N, Slice.P2.SETTS_RUT, -1, Slice.P2.SETTS_RUT, Slice.P2.SETTS_KERB_S]
	for x: int in range(0, ROAD_END_COLUMN):
		_b._ground.set_cell(Vector2i(x, KERB_ROW), 0, _b._atlas(Builder.S.KERB))
		for i: int in ROAD_ROWS.size():
			var cell := Vector2i(x, ROAD_ROWS[i])
			var index: int = road[i] if road[i] >= 0 else _b._pick([Slice.P2.SETTS_A, Slice.P2.SETTS_B], cell)
			_s.pass2_tile(_b._ground, cell, index)
	# Lamplit puddles on a layer that keeps their reflection bright under the night tint, and the litter.
	var glow := _overlay_layer(_b._root as Location, _b._detail, "PuddleGlow")
	var material := ShaderMaterial.new()
	material.shader = load("res://world/props/prop_glow.gdshader") as Shader
	glow.material = material
	for cell: Vector2i in PUDDLES:
		_s.pass2_tile(_b._detail, cell, Slice.P2.PUDDLE_LAMP_A)
		_s.pass2_tile(glow, cell, Slice.P2.PUDDLE_LAMP_A)
	var litter: Dictionary[String, int] = {"hay": Slice.P2.HAY_LITTER, "straw": Slice.P2.STRAW,
			"rope": Slice.P2.ROPE_END, "cap": Slice.P2.DROPPED_CAP, "leaves": Slice.P2.LEAVES}
	for entry: Array in LITTER:
		_s.pass2_tile(_b._detail, entry[0] as Vector2i, litter[entry[1] as String])
	# The yard's puddles (M13's warm tile, under the gate lamps).
	for cell: Vector2i in [Vector2i(51, 16), Vector2i(55, 16), Vector2i(68, 16)]:
		_s.tile(_b._detail, cell, Slice.DT.PUDDLE_WARM)
	for cell: Vector2i in [Vector2i(9, 10), Vector2i(41, 16)]:
		_s.tile(_b._detail, cell, Slice.DT.PUDDLE)
	for cell: Vector2i in [Vector2i(20, 8), Vector2i(41, 8)]:
		_s.tile(_b._detail, cell, Slice.DT.DRAIN)
	for x: int in range(26, 38):
		_s.tile(_b._detail, Vector2i(x, 8), Slice.DT.GUTTER)
	# The lamps' reflections in the water below the edge.
	for x: int in [20, 37, 51, 55, 68]:
		_s.tile(_b._ground, Vector2i(x, FIRST_WATER_ROW), Slice.DT.WATER_LAMP_A)


## The building whose front covers column `x`.
static func building_at(x: int) -> Dictionary:
	for building: Dictionary in BUILDINGS:
		if x >= int(building["from"]) and x < int(building["to"]):
			return building
	return BUILDINGS[BUILDINGS.size() - 1]


## The row kind of a front's row `y` when its roof comes down `drop` rows (M14, R17): more roof above, a shorter wall.
static func front_row(y: int, drop: int) -> String:
	var kind: String = ROWS[y]
	if drop <= 0 or y >= PLINTH_ROW:
		return kind
	if y <= 1 + drop:
		return "roof"
	if y == 2 + drop:
		return "cornice"
	return kind


## Whether column `x` is under `building`'s gable (3 columns).
static func under_gable(building: Dictionary, x: int) -> bool:
	var first: int = building["gable"]
	return first >= 0 and x >= first and x < first + 3


## One cell of a building's front (rows 0 to the plinth), in its own materials.
func _front_cell(cell: Vector2i, building: Dictionary) -> void:
	var wall: int = building["wall"]
	var roof: int = building["roof"]
	var row: String = front_row(cell.y, building["drop"])
	if roof == Roof.NONE and row == "roof":  # the warehouse: brick to its parapet
		row = "cornice" if cell.y == 0 else "wall"
	if row == "cornice" and under_gable(building, cell.x):
		row = "wall"  # the wall rises straight into the gable
	match row:
		"roof":
			var tiles: Array = [Slice.FT.SLATE_A, Slice.FT.SLATE_B] if roof == Roof.SLATE else [Slice.FT.PANTILE_A,
					Slice.FT.PANTILE_B]
			_facade_tile(_b._overhead, cell, _b._pick(tiles, cell))
		"cornice":
			match wall:
				Wall.BRICK:
					_s.tile(_b._walls, cell, Slice.DT.BRICK_CORNICE)
				Wall.MASONRY:
					_b._paint(cell, "cornice", 0, 0)
				_:
					_wall_tile(cell, wall)
					_facade_tile(_facade, cell, Slice.FT.CORNICE_STONE if wall == Wall.RENDER else Slice.FT.EAVES_SHADOW)
		"wall":
			_wall_tile(cell, wall)
		"plinth":
			match wall:
				Wall.BRICK:
					_s.tile(_b._walls, cell, Slice.DT.BRICK_PLINTH)
				Wall.MASONRY:
					_b._paint(cell, "plinth", 0, 0)
				Wall.RENDER:
					_facade_tile(_b._walls, cell, Slice.FT.RENDER_PLINTH)
				Wall.BOARDS:
					_facade_tile(_b._walls, cell, Slice.FT.BOARDS_PLINTH)


func _wall_tile(cell: Vector2i, wall: int) -> void:
	match wall:
		Wall.MASONRY:
			_b._paint(cell, "wall", 0, 0)
		Wall.BRICK:
			_b._paint(cell, "wall", 1, 0)
		Wall.RENDER:
			# Mostly plain render: render_b's patch of bare brick, everywhere, read as stains (capture review).
			_facade_tile(_b._walls, cell, _b._pick([Slice.FT.RENDER_A, Slice.FT.RENDER_A, Slice.FT.RENDER_A,
					Slice.FT.RENDER_B], cell))
		Wall.BOARDS:
			_facade_tile(_b._walls, cell, _b._pick([Slice.FT.BOARDS_A, Slice.FT.BOARDS_B], cell))


## The overlays: ridges, eaves and chimneys on the roofs; the gables; quoins and bands; the windows.
func _overlays() -> void:
	for building: Dictionary in BUILDINGS:
		var from: int = building["from"]
		var to: int = building["to"]
		var drop: int = building["drop"]
		if int(building["roof"]) != Roof.NONE:
			for x: int in range(from, to):
				if under_gable(building, x):
					continue
				_facade_tile(_roof_detail, Vector2i(x, 0), Slice.FT.ROOF_RIDGE)
				_facade_tile(_roof_detail, Vector2i(x, 1 + drop), Slice.FT.ROOF_EAVES)
			for x: int in building["chimneys"]:
				_facade_tile(_roof_detail, Vector2i(x, 0), Slice.FT.CHIMNEY_TOP)
		var gable: int = building["gable"]
		if gable >= 0:
			var stepped: bool = int(building["wall"]) == Wall.BRICK
			var top: Array[int] = [Slice.FT.GABLE_PLAIN_TL, Slice.FT.GABLE_PLAIN_TM, Slice.FT.GABLE_PLAIN_TR]
			var bottom: Array[int] = [Slice.FT.GABLE_PLAIN_BL, Slice.FT.GABLE_PLAIN_BM, Slice.FT.GABLE_PLAIN_BR]
			if stepped:
				top = [Slice.FT.GABLE_STEP_TL, Slice.FT.GABLE_STEP_TM, Slice.FT.GABLE_STEP_TR]
				bottom = [Slice.FT.GABLE_STEP_BL, Slice.FT.GABLE_STEP_BM, Slice.FT.GABLE_STEP_BR]
			for i: int in 3:
				_facade_tile(_roof_detail, Vector2i(gable + i, drop), top[i])
				_facade_tile(_roof_detail, Vector2i(gable + i, drop + 1), bottom[i])
		# Quoins up the corners where a building meets its neighbour (not the warehouse's west, the fence's side).
		var first_wall: int = 2 + drop + 1
		for y: int in range(first_wall, PLINTH_ROW):
			if from > 0:
				_facade_tile(_facade, Vector2i(from, y), Slice.FT.QUOIN_L)
			if to < SIZE.x and to != WAREHOUSE_FIRST_COLUMN:
				_facade_tile(_facade, Vector2i(to - 1, y), Slice.FT.QUOIN_R)
	# The warehouse: a brick band between its storeys, a drainpipe at its west corner.
	for x: int in range(WAREHOUSE_FIRST_COLUMN, SIZE.x):
		if x != LOADING_HATCH_COLUMN:
			_facade_tile(_facade, Vector2i(x, 2), Slice.FT.BRICK_BAND)
	_facade_tile(_facade, Vector2i(WAREHOUSE_FIRST_COLUMN, 1), Slice.FT.DRAINPIPE_HEAD)
	for y: int in range(2, PLINTH_ROW - 1):
		_facade_tile(_facade, Vector2i(WAREHOUSE_FIRST_COLUMN, y), Slice.FT.DRAINPIPE)
	_facade_tile(_facade, Vector2i(WAREHOUSE_FIRST_COLUMN, PLINTH_ROW - 1), Slice.FT.DRAINPIPE_SHOE)
	_facade_tile(_facade, Vector2i(33, PLINTH_ROW), Slice.FT.DAMP_MOSS)
	_facade_tile(_facade, Vector2i(3, PLINTH_ROW), Slice.FT.DAMP_MOSS)
	for w: Array in FACADE_WINDOWS:
		var cell := Vector2i(w[0] as int, w[1] as int)
		match w[2] as String:
			"lit":
				_facade_tile(_facade, cell, Slice.FT.WINDOW_LIT_T)
				_facade_tile(_facade, cell + Vector2i.DOWN, Slice.FT.WINDOW_LIT_B)
			"dark":
				_facade_tile(_facade, cell, Slice.FT.WINDOW_DARK_T)
				_facade_tile(_facade, cell + Vector2i.DOWN, Slice.FT.WINDOW_DARK_B)
			"shut":
				_facade_tile(_facade, cell, Slice.FT.WINDOW_SHUT_T)
				_facade_tile(_facade, cell + Vector2i.DOWN, Slice.FT.WINDOW_SHUT_B)
			"small_lit":
				_facade_tile(_facade, cell, Slice.FT.WINDOW_SMALL_LIT)
			"small_dark":
				_facade_tile(_facade, cell, Slice.FT.WINDOW_SMALL_DARK)


func _facade_tile(layer: TileMapLayer, cell: Vector2i, index: int) -> void:
	_s.tile(layer, cell, index, Builder.ATLAS_COLUMNS, Slice.SRC_FACADE)


# --- The fronts and the walk ------------------------------------------------------------------------------

## The framed entrances, signs and lit windows' glow; the hoist and the wall lanterns.
func _fronts() -> void:
	for w: Array in FACADE_WINDOWS:
		if (w[2] as String).ends_with("lit"):
			var tall: bool = w[2] == "lit"
			var centre := Vector2(int(w[0]) * Builder.TILE + 8, int(w[1]) * Builder.TILE + (32 if tall else 16))
			_b._light("window_glow", centre + Vector2(0, 16), "WindowGlow")
	# The chandler's shopfront (lit), west of Adrian's door.
	_s.prop(&"quay_large", Slice.QL.SHOPFRONT_CHANDLER, SHOPFRONT, "Shopfront", Rect2i(), _b._floor_props)
	_b._light("window_glow", SHOPFRONT + Vector2(0, 4), "ShopGlow")
	# The Anchor: its lit door under the stepped gable, its sign.
	_s.prop(&"facade", Slice.FP.DOOR_TAVERN, TAVERN_DOOR, "TavernDoor", Rect2i(), _b._floor_props)
	_b._light("window_glow", TAVERN_DOOR + Vector2(0, 6), "TavernDoorGlow")
	_s.prop(&"facade", Slice.FP.SIGN_ANCHOR, TAVERN_DOOR + Vector2(32, -8), "AnchorSign", Rect2i(), _b._floor_props)
	_s.inspect(TAVERN_DOOR + Vector2(0, 14), Vector2(20, 10), "InspectTavern", PackedStringArray(Texts.TAVERN_LINES),
			Texts.TAVERN_VERB)
	# The mission: its door under the gable and its sign over it, window boxes under its lit windows.
	_s.prop(&"facade", Slice.FP.DOOR_MISSION, MISSION_DOOR, "MissionDoor", Rect2i(), _b._floor_props)
	_s.prop(&"facade", Slice.FP.SIGN_MISSION, MISSION_DOOR + Vector2(0, -27), "MissionSign", Rect2i(),
			_b._floor_props)
	for x: int in [456, 584]:
		_s.prop(&"facade", Slice.FP.WINDOW_BOX, Vector2(x, 100), "WindowBox", Rect2i(), _b._floor_props)
	# The boarded house: its door, the public pump under its lit window.
	_s.prop(&"facade", Slice.FP.DOOR_PLAIN, HOUSE_DOOR, "HouseDoor", Rect2i(), _b._floor_props)
	_s.prop(&"quay", Slice.QP.PUMP, Vector2(678, 126), "Pump", Rect2i(-6, -5, 14, 5))
	# The Sable warehouse: its arched cargo doorway (the door in), the hoist over the loading hatch.
	_s.prop(&"quay_large", Slice.QL.CARGO_DOORWAY_SABLE, CARGO_DOOR, "CargoDoorway", Rect2i(), _b._floor_props)
	_s.prop(&"docks", Slice.DP.HOIST, Vector2(LOADING_HATCH_COLUMN * Builder.TILE + 8, 56), "Hoist", Rect2i(),
			_b._floor_props)
	for lantern: Vector2 in WALL_LANTERNS:
		_s.prop(&"docks", Slice.DP.WALL_LANTERN, lantern, "WallLantern", Rect2i(), _b._floor_props)
		_b._light("lamp_light", lantern + Vector2(0, -22), "WallLanternLight")


## Each building's own things against its own front, out of the roadway: the chandler's display (where the anchor
## belongs), the Anchor's ale barrels and the dray at its cellar flap.
func _walk_props() -> void:
	_s.prop(&"quay_large", Slice.QL.CHANDLER_DISPLAY, DISPLAY, "ChandlersDisplay", Rect2i(-28, -6, 58, 6))
	_b._prop(Builder.P.BARREL, Vector2(276, 128), "Barrel")
	_b._prop(Builder.P.BARREL, Vector2(288, 134), "Barrel")
	_s.prop(&"quay_large", Slice.QL.DRAY_CART, Vector2(384, 142), "Dray", Rect2i(-26, -10, 56, 10))


## The working edge by the water: the crane with its netted load and a pallet, the fish stall at the pier with its
## nets and boxes, mooring posts and bollards opposite the boats.
func _edge_props() -> void:
	# The moored boat west: its post and rope, nets drying, the night's catch boxed.
	_s.prop(&"docks", Slice.DP.NET_RACK, Vector2(36, 276), "NetRack", Rect2i(-14, -4, 28, 4))
	_s.prop(&"docks", Slice.DP.NET_PILE, Vector2(70, 284), "NetPile", Rect2i(), _b._floor_props)
	_s.prop(&"docks", Slice.DP.FISH_BOXES, Vector2(100, 280), "FishBoxes", Rect2i(-13, -8, 26, 7))
	_s.prop(&"quay", Slice.QP.MOORING_POST_ROPE, Vector2(132, 288), "MooringPost", Rect2i(-5, -4, 10, 4))
	# The crane at the steps: the netted load under its hook, a pallet waiting, the handcart to take it.
	_s.prop(&"docks", Slice.DP.HANDCART, Vector2(168, 270), "Handcart", Rect2i(-13, -8, 29, 8))
	_s.prop(&"large", Slice.LP.CRANE, Vector2(208, 287), "Crane", Rect2i(-19, -8, 22, 7))
	_s.prop(&"quay", Slice.QP.CARGO_SLING, Vector2(237, 284), "CargoSling", Rect2i(-14, -6, 29, 6))
	_s.prop(&"quay", Slice.QP.PALLET_CRATES, Vector2(268, 282), "Pallet", Rect2i(-14, -6, 29, 6))
	# Hanne's nets beyond her lamp; a bollard where the rowing boat ties up.
	_s.prop(&"docks", Slice.DP.NET_RACK, Vector2(388, 274), "NetRack", Rect2i(-14, -4, 28, 4))
	_s.prop(&"docks", Slice.DP.BOLLARD_ROPE, Vector2(456, 286), "Bollard", Rect2i(-7, -5, 14, 5))
	# The fish stall by the pier, facing the quay, its boxes and a coil beside it.
	_s.prop(&"quay_large", Slice.QL.FISH_STALL, Vector2(512, 284), "FishStall", Rect2i(-28, -8, 58, 8))
	_b._light("window_glow", Vector2(500, 256), "FishStallLantern")
	_s.prop(&"docks", Slice.DP.FISH_BOXES, Vector2(560, 282), "FishBoxes", Rect2i(-13, -8, 26, 7))
	_s.prop(&"docks", Slice.DP.ROPE_COIL, Vector2(620, 282), "RopeCoil", Rect2i(), _b._floor_props)
	_s.prop(&"docks", Slice.DP.BOLLARD, Vector2(648, 286), "Bollard", Rect2i(-7, -5, 14, 5))
	_s.prop(&"quay", Slice.QP.MOORING_POST_ROPE, Vector2(688, 288), "MooringPost", Rect2i(-5, -4, 10, 4))


## Boats on the canal (flat on the water: under every actor), each by its post or bollard.
func _water() -> void:
	_s.prop(&"large", Slice.LP.BOAT_MOORED, Vector2(116, 352), "MooredBoat", Rect2i(), _b._floor_props)
	_s.prop(&"large", Slice.LP.BOAT_ROWING, Vector2(472, 346), "RowingBoat", Rect2i(), _b._floor_props)
	_s.prop(&"large", Slice.LP.BOAT_ROWING, Vector2(680, 352), "RowingBoat", Rect2i(), _b._floor_props)
	_s.prop(&"large", Slice.LP.BOAT_MOORED, Vector2(900, 354), "MooredBoat", Rect2i(), _b._floor_props)


## Pass 2: the road's furniture: the traffic island, the crane's cargo staged at the road's edge, a handcart and a
## dropped crate by the Sable fence.
func _road() -> void:
	_s.prop(&"quay", Slice.QP.TROUGH, ISLAND_TROUGH, "Trough", Rect2i(-13, -5, 26, 5))
	for post: Vector2 in ISLAND_POSTS:
		_s.prop(&"quay", Slice.QP.MOORING_POST, post, "Post", Rect2i(-4, -4, 8, 4))
	_s.prop(&"pass2", Slice.P2P.LAMPLIGHTER_LADDER, LADDER_LAMP + Vector2(0, 1), "LamplightersLadder",
			Rect2i(-6, -4, 14, 4))
	_s.prop(&"quay", Slice.QP.PALLET_SACKS, Vector2(200, 252), "Pallet", Rect2i(-14, -6, 29, 6))
	_s.prop(&"docks", Slice.DP.CRATE_STACK, Vector2(234, 248), "Crates", Rect2i(-15, -10, 30, 10))
	_b._prop(Builder.P.BARREL, Vector2(258, 252), "Barrel")
	_s.prop(&"docks", Slice.DP.HANDCART, Vector2(652, 240), "Handcart", Rect2i(-13, -8, 29, 8))
	_b._prop(Builder.P.CRATE, Vector2(684, 262), "DroppedCrate")


func _lights() -> void:
	for lamp: Vector2 in LAMPS + [HANNE_LAMP, HATCH_LAMP, ISLAND_LAMP]:
		_b._prop(Builder.P.LAMP_POST, lamp, "LampPost")
		_b._light("lamp_light", lamp + Vector2(0, -30), "Lamp")
	for boat: Vector2 in [Vector2(128, 318), Vector2(912, 320)]:
		_b._light("window_glow", boat, "BoatLantern")
	_b._light("moon_light", Vector2(560, 340), "Moon")


# --- People and places ------------------------------------------------------------------------------------

## Adrian's door: the plain door beside the chandler's shop, up to his rooms.
func _hq_door() -> void:
	_s.prop(&"facade", Slice.FP.DOOR_PLAIN, HQ_DOOR, "ChandlersDoor", Rect2i(), _b._floor_props)
	_b._door(HQ_DOOR, Slice.HQ, &"from_quay", "DoorToHq")
	_b._spawn("from_hq", HQ_DOOR + SPAWN_DROP, Vector2i.DOWN)


## The seamen's mission bench: the quay's checkpoint (the design note's "Saving and checkpoints").
func _bench() -> void:
	_s.prop(&"docks", Slice.DP.BENCH, BENCH, "MissionBench", Rect2i(-14, -6, 28, 6))
	_b._save_point(BENCH_USE, Vector2(24, 10), "SavePoint", &"rest")
	_b._spawn("rest", REST, Vector2i.UP)
	_s.hint_zone(HINT_BENCH, &"hint_bench", "HintBench")
	_s.prop(&"docks", Slice.DP.NOTICE_BOARD, NOTICE_BOARD, "NoticeBoard", Rect2i(-12, -4, 24, 4))
	_s.inspect(NOTICE_BOARD + Vector2(0, 6), Vector2(20, 8), "InspectNotices", PackedStringArray(Texts.NOTICES_LINES),
			Texts.NOTICES_VERB)


## Draven's watch box (its lamp glows), solid at its base; the NpcHook at its front.
func _watch_box() -> void:
	var box: Prop = _s.prop(&"large", Slice.LP.WATCH_BOX, WATCH_BOX, "WatchBox")
	var body := StaticBody2D.new()
	body.collision_layer = Builder.WORLD_LAYER
	body.collision_mask = 0
	_b._add(box, body, "Body")
	_b._shape(body, Rect2(-18, -8, 36, 8))
	_b._light("window_glow", WATCH_BOX + Vector2(0, -20), "WatchBoxLamp")
	_s.hook(WATCH_BOX_USE, &"char_adrian", Slice.DIALOGUE_DOCKS, "watch_box", Texts.WATCH_BOX_VERB,
			"WatchBoxHook")


func _people() -> void:
	_s.prop(&"docks", Slice.DP.NET_PILE, HANNE + Vector2(-16, 8), "NetPile", Rect2i(), _b._floor_props)
	var hanne := _s.npc(&"char_slice_hanne", Slice.DIALOGUE_DOCKS, "hanne", HANNE, &"hanne", Vector2.RIGHT, "Hanne")
	_s.witness(hanne)  # M14 addendum 4 (H4): she sees what happens on her quay
	var bram := _s.npc(&"char_slice_bram", Slice.DIALOGUE_DOCKS, "reunion", BRAM, &"bram", Vector2.LEFT, "Bram")
	# H1 audit: Bram is home only once the captives are freed, which happens in the warehouse, so his presence only
	# ever changes on entering the quay: instant is right (he is at Hanne's lamp when Adrian arrives).
	_s.presence(bram, [_s.flag(&"flag_slice_captives_freed")])
	_s.witness(bram)
	# Pass 2: the freed dockhands at the Anchor's door (figures: no hook, nothing to say).
	var folk := Node2D.new()
	_b._add(_b._sorted, folk, "TavernFolk")
	folk.y_sort_enabled = true
	for entry: Array in TAVERN_FOLK:
		_s.figure(entry[1] as Vector2, entry[0] as StringName, String(entry[0]).to_pascal_case(), folk)
	_s.presence(folk, [_s.flag(&"flag_slice_captives_freed")])
	# F5: the townsfolk (Npcs with a line each; no Feedable, no feed prompt).
	for entry: Array in TOWNSFOLK:
		var person := _s.npc(entry[0] as StringName, Slice.DIALOGUE_DOCKS, entry[1] as String, entry[3] as Vector2,
				entry[2] as StringName, entry[4] as Vector2, entry[5] as String)
		var plan: Array = ROUTINES[entry[5] as String]
		var stops: Array[Vector2] = []
		stops.assign(plan[0])
		var waits: Array[float] = []
		waits.assign(plan[1])
		var facings: Array[Vector2] = []
		facings.assign(plan[2])
		var gestures: Array[int] = []
		gestures.assign(plan[3])
		_s.routine(person, stops, waits, facings, gestures)
		_s.witness(person)


## The gate yard: the fence on its west side, Sable's pallets by the doorway, the guards and the tally slip by the
## gate.
func _gate_yard() -> void:
	# The yard's west side is the iron fence turned north (the railing tile on its side, as the rooms' side walls are
	# drawn); its blocker stays the yard's solid edge.
	_s.blocker([CRATE_WALL], "YardWestFence")
	for y: int in range(floori(CRATE_WALL.position.y / Builder.TILE), FENCE_ROW + 1):
		_s.tile(_b._walls, Vector2i(floori(CRATE_WALL.position.x / Builder.TILE), y), Slice.DT.RAILING,
				Builder.ATLAS_COLUMNS, Slice.SRC_SLICE, TileSetAtlasSource.TRANSFORM_TRANSPOSE)
	# Cargo waiting at the warehouse's front, either side of the doorway, against the wall (clear of the way from the
	# gate to the door).
	_b._prop(Builder.P.BARREL, Vector2(744, 126), "Barrel")
	_s.prop(&"quay", Slice.QP.PALLET_CRATES, Vector2(912, 128), "Pallet", Rect2i(-14, -6, 29, 6))
	_s.prop(&"quay", Slice.QP.PALLET_SACKS, Vector2(1040, 128), "Pallet", Rect2i(-14, -6, 29, 6))
	_s.prop(&"docks", Slice.DP.HANDCART, Vector2(1084, 136), "GreyCart", Rect2i(-13, -8, 29, 8))
	_b._door(CARGO_DOOR, Slice.WAREHOUSE, &"front", "DoorToWarehouse")
	_b._spawn("warehouse_front", CARGO_DOOR + SPAWN_DROP, Vector2i.DOWN)
	for i: int in GUARD_PATROLS.size():
		var patrol := PackedVector2Array(GUARD_PATROLS[i])
		var wiring: Array = GUARD_WIRING[i]
		var guard := _s.enemy(Slice.GUARD_SCENE, patrol[0], "QuayGuard", wiring[0] as StringName,
				wiring[1] as StringName, &"quay_guard")
		if guard == null:
			continue
		_s.set_checked(guard, &"absent_when_flag", wiring[2] as StringName)
		_s.set_checked(guard, &"feed_health_gain", GUARD_FEED_HEALTH)
		_s.set_checked(guard, &"patrol_points", patrol)
		_s.set_checked(guard, &"start_facing", GUARD_FACING[i])
		_s.set_checked(guard, &"alarm_radius", GUARD_ALARM_RADIUS)
		_s.set_checked(guard, &"patrol_pair", GUARD_PAIR)
	var slip := _b._prop(Builder.P.CLUE_LETTER, TALLY_SLIP, "TallySlip")
	_b._senses_component(Builder.SENSES_HIGHLIGHT_SCRIPT, slip, "SensesHighlight")
	_s.inspect(Vector2.ZERO, Vector2(14, 10), "InspectTallySlip", PackedStringArray(Texts.TALLY_SLIP_LINES),
			Texts.TALLY_SLIP_VERB, &"csq_slice_tally_slip", slip)
	_s.presence(slip, [_s.held(&"item_slice_tally_slip", true)])


## East of the yard, by the water (M14, R16): the drag marks from the gate to the canal hatch, the hatch (closed and
## looked at until found; then open, the door down), its lamp, the ladder below it.
func _hatch_side() -> void:
	# The trail, always drawn: rotated decals, their scuffed start toward the gate.
	var trail := Node2D.new()
	_b._add(_b._floor_props, trail, "DragTrail")
	for feet: Vector2 in DRAG_TRAIL:
		var mark: Prop = _s.prop(&"docks", Slice.DP.DRAG_MARKS, feet, "Marks", Rect2i(), trail)
		mark.rotation = -PI / 2.0
	# The last stretch, by the hatch: the Senses clue (its rim, and looking at it).
	var marks := Node2D.new()
	_b._add(_b._floor_props, marks, "DragMarks")
	var last: Prop = _s.prop(&"docks", Slice.DP.DRAG_MARKS, DRAG_MARKS_FEET, "Marks", Rect2i(), marks)
	last.rotation = -PI / 2.0
	_s.inspect(DRAG_MARKS, Vector2(16, 10), "InspectDragMarks", PackedStringArray(Texts.DRAG_MARKS_LINES),
			Texts.DRAG_MARKS_VERB, &"csq_slice_found_hatch", marks)
	_b._senses_component(Builder.SENSES_REVEAL_SCRIPT, marks, "SensesReveal")
	# The hatch: closed (flat, under Adrian) and looked at until found; then open (its lid upright, its shaft solid).
	var closed: Prop = _s.prop(&"quay", Slice.QP.CANAL_HATCH_CLOSED, HATCH_FEET, "CanalHatch", Rect2i(),
			_b._floor_props)
	_s.presence(closed, [_s.flag(&"flag_slice_found_hatch", true)])
	var open: Prop = _s.prop(&"quay", Slice.QP.CANAL_HATCH_OPEN, HATCH_FEET, "CanalHatchOpen", HATCH_SHAFT)
	_s.presence(open, [_s.flag(&"flag_slice_found_hatch")])
	var look := _s.inspect(HATCH, Vector2(28, 14), "InspectHatch", PackedStringArray(Texts.HATCH_LINES),
			Texts.HATCH_LOOK_VERB, &"csq_slice_found_hatch")
	_s.presence(look, [_s.flag(&"flag_slice_found_hatch", true)])
	_b._door(HATCH, Slice.WAREHOUSE, &"hatch", "DoorToHatch")
	var door := _b._exits.get_node(^"DoorToHatch")
	door.set(&"verb", Texts.HATCH_DOWN_VERB)
	_s.presence(door, [_s.flag(&"flag_slice_found_hatch")])
	_b._spawn("warehouse_hatch", HATCH_SPAWN, Vector2i.LEFT)
	_s.hint_zone(HINT_SENSES, &"hint_senses", "HintSenses")
	_s.hint_zone(HINT_HATCH, &"hint_hatch", "HintHatch")
	_s.hint_zone(HINT_GRASP, &"hint_grasp", "HintGrasp")
