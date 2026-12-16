extends RefCounted
## M13: the Sable warehouse, loc_slice_warehouse (docs/quests/quest_slice_factors_books.md, "Art list" and beats
## 5-8). Built by build_slice.gd with build_demo.gd's building blocks; not run on its own. `[PROPOSED]`.
##
## One interior, 52 x 24 tiles (832 x 384 px), the front wall cut away (Art Bible §6), brick walls over worn
## planks. West to east:
## - the loading bay: the door to the quay on the back wall (spawn `front`), bales, a cart, a lantern post;
## - crate aisles: three runs of racks with aisles between (cover, and the way round);
## - the hold: the timber pen against the back wall with a cage run each side, the six captives and Ida inside
##   (sorted by the pen's front, so the bars draw over them), one shared lantern, and two hold keepers (brawlers)
##   standing in front of the grate: the grate is inside both keepers' aggro range, so every way to it is the
##   slice's main fight. The canal hatch is a trapdoor in the hold's floor (spawn `hatch`), out of their range;
## - behind a partition, the counting room (decoy ledgers, the pay desk with its two drawer hooks) and, through a
##   doorway, the Factor's office (his desk and lamp, the strongbox, a stove, the window on the canal; the
##   aftermath once `flag_slice_factor_dead`).
##
## M14 (plan E6, E7, E11; owner R10, R15, R17):
## - The bay is a loading area by the door (cargo staged in blocks against the walls, the handcart by the door), the
##   aisles are continuous shelving runs, and the office's south wall shows its brick face below its cap, so the
##   office and the counting room read as rooms.
## - The Factor leaves on screen (StoryExit): after the frame lie he walks to the back stair in the office's back wall
##   and fades there; when eliminated, a fade to black, the aftermath behind it, then `factor_aftermath`. On a later
##   load both are simply as the story left them. (M13: a PresenceCondition hid him the moment the flag was set, inside
##   the conversation.)
## - The pay desk's drawer stops offering "Search" once the page is held (there is nothing left in it).
## - Pass 2 (lead: "mostly empty orange floor, partitions as thin black lines"), with A1's pass-2 kit: the partition
##   between the hold and the counting room is a whitewashed brick wall (its cap seen from above, its thick end with
##   face and footing above the doorway); the office's wall is a timber partition (top rail, plank face and base) with
##   an open plank doorframe; the hold is a framed room with a flagstone floor; the loading bay has a flagstone apron
##   inside the door with chalked staging lines and tallies, an oil stain where the cart stands; crate and bale stacks
##   line the west wall and end each aisle (cover), with scuffs, hay and sawdust where the work is; hanging lamps over
##   the bay and the aisles (no posts in the lanes); a lamp over the grate and one at the office doorway lead the eye
##   (the pay desk has its candles).
## - QA B3 (plan F8): the captives and Ida leave the hold on screen (StoryExit WALK), never by a silent vanish: once
##   Bram's conversation closes the six walk out through the pen door one at a time (Bram last) to the canal hatch and
##   fade there, as Bram says ("One at a time, and no noise"); Ida goes the same way after hers.
## - F5 (owner, 2026-11-08): Sable's night crew, human hirelings who know what the warehouse holds (Narrative Bible
##   §3): the tallyman at the tally board, his back to the room (he stands; a takedown from behind), and a loader
##   walking the middle aisle between the bay and the hold. Guards, not brawlers: a sight cone, so they can be passed or
##   taken from behind (the keepers notice all round). Each stays down by its own flag, and each is a fight of its own:
##   its alarm reaches only a man beside it, and neither stands within the keepers' notice (never a third man in the
##   hold fight).

const Builder := preload("res://tools/world/build_demo.gd")
const Slice := preload("res://tools/world/build_slice.gd")
const Texts := preload("res://tools/world/slice_texts.gd")

const SIZE := Vector2i(52, 24)
## The partition between the hold and the counting room (a column of wall, a doorway at rows 14-16), and the one
## between the counting room and the office (a row of wall, a doorway at columns 41-42).
const PARTITION_COLUMN := 34
const PARTITION_GAP_ROWS: Array[int] = [14, 15, 16]
## M14 pass 2: the office's timber wall: its top rail (OFFICE_CAP_ROW), its plank face, its base (OFFICE_ROW).
const OFFICE_ROW := 11
const OFFICE_CAP_ROW := 9
const OFFICE_GAP_COLUMNS: Array[int] = [41, 42]
## The office's floor (boards, warmer than the warehouse planks) and its rug.
const OFFICE := Rect2i(35, 3, 16, 6)
const OFFICE_RUG := Rect2i(38, 5, 6, 3)
## Pass 2: the open doorframe in the office's wall (feet on its base line, over the doorway's two columns).
const OFFICE_DOORFRAME := Vector2(672, 192)
## Pass 2: hanging lamps (their globe's foot point): over the bay, the two aisles, the hold's edge.
## B3's drops trail under Senses: from the pen's front, through the counting-room doorway, to the office doorway.
const DROPS_TRAIL: Array[Vector2] = [Vector2(456, 136), Vector2(500, 200), Vector2(552, 240), Vector2(620, 236),
		Vector2(672, 200)]
const HANGING_LAMPS: Array[Vector2] = [Vector2(150, 150), Vector2(280, 196), Vector2(280, 292), Vector2(352, 216)]
## Pass 2: the stone floors: the hold (between the aisles and the partition, the pen's room) and the bay's apron by
## the door.
const HOLD_FLOOR := Rect2i(22, 3, 12, 14)
const BAY_APRON := Rect2i(1, 3, 10, 5)
## The canal hatch from below (M14, R16): agent A1's open hatch (lid up, the ladder in the shaft), its kerb's middle on
## the door's origin, the shaft solid (as on the quay). M13: a trapdoor floor tile, hard to see under the planks' tone.
const HATCH_FEET := Vector2(520, 354)
const HATCH_SHAFT := Rect2i(-12, -18, 24, 16)

const SPAWN_DROP := Vector2(0, 28)
const FRONT_DOOR := Vector2(64, 48)
const HATCH := Vector2(520, 344)

## The pen (64 x 64, feet on its front) and a cage run each side (32 x 48), all sharing the front line.
const PEN := Vector2(432, 111)
const CAGES: Array[Vector2] = [Vector2(384, 111), Vector2(480, 111)]
## The enclosure is solid where its bars are: the front run and the two ends, closed by the back wall. The floor
## inside is free (the people in it stand on floor), and the player can't reach it.
const ENCLOSURE: Array[Rect2] = [Rect2(368, 103, 128, 8), Rect2(368, 48, 4, 63), Rect2(492, 48, 4, 63)]
## Inside: the captives (non-talking, hidden once freed), Bram among them, and Ida in the east front corner (an
## Npc: she can be talked to through the bars).
const CAPTIVES: Array[Array] = [
	[Vector2(382, 84), &"captive_older_man"], [Vector2(410, 80), &"captive_seamstress"],
	[Vector2(452, 80), &"captive_dockhand_a"], [Vector2(394, 98), &"captive_dockhand_b"],
	[Vector2(474, 84), &"captive_sailor"], [Vector2(434, 98), &"bram"],
]
const IDA := Vector2(482, 98)
## The grate's NpcHook in front of the pen door (the padlock side).
const GRATE := Vector2(446, 118)
## The keepers stand in front of the pen, either side of the grate.
const KEEPERS: Array[Array] = [
	[Vector2(392, 172), &"csq_slice_keeper_west_down", "KeeperWest", &"flag_slice_keeper_west_down"],
	[Vector2(500, 172), &"csq_slice_keeper_east_down", "KeeperEast", &"flag_slice_keeper_east_down"],
]
## B2's feeding amount (Health; §4C G3 removed Adrian's Blood).
const KEEPER_FEED_HEALTH := 30
## QA B3: the way out of the pen for the captives and Ida (location coordinates): along the inside of the front bars
## to the pen door (the grate's side), out through it, past the crates' east side to the canal hatch, where they fade.
const PEN_INSIDE_Y := 96.0
const PEN_WAY_OUT: Array[Vector2] = [Vector2(446, 96), Vector2(446, 126), Vector2(500, 210), Vector2(520, 334)]
## The order they leave in (frames keys; Bram last, seeing the others out), the gap between them, their pace.
const CAPTIVE_ORDER: Array[StringName] = [&"captive_seamstress", &"captive_older_man", &"captive_dockhand_b",
		&"captive_dockhand_a", &"captive_sailor", &"bram"]
const CAPTIVE_GAP_SECONDS := 0.7
const CAPTIVE_EXIT_SPEED := 64.0
const IDA_EXIT_SPEED := 52.0
## F5: the crew: [node name, feet, patrol (empty: stands), facing, its consequence (fed and fought alike: no fight
## flag here, the keepers' rule), down flag]. Their feeding amount is the quay guards'.
const CREW: Array[Array] = [
	["Tallyman", Vector2(184, 72), [], Vector2.UP, &"csq_slice_tallyman_down", &"flag_slice_tallyman_down"],
	["Loader", Vector2(216, 204), [Vector2(216, 204), Vector2(272, 204)], Vector2.RIGHT, &"csq_slice_loader_down",
		&"flag_slice_loader_down"],
]
const CREW_FEED_HEALTH := 20
## Their own fights, never reinforcements of the hold's (tuned) one: an alarm that reaches only a man beside them (not
## each other, 140 px apart, nor the keepers), and the loader's beat ends more than 96 px (a keeper's all-round notice)
## plus a melee step from the west keeper. Their frames: the tallyman the grey smock, the loader the brown jacket.
## M14 §4C G8 (agent E): no patrol pair (the loader's beat never brings the tallyman into his cone, so he could not
## expect to see him), and neither can see where the other stands: each finds the other only by what reaches him (a
## fight's noise within its radius, a call), never by sight across the racks. The keepers' fight at their posts is
## beyond the loader's hearing (a hit carries 96 px; his beat ends 124 px from the west keeper), so it stays two men.
const CREW_ALARM_RADIUS := 72.0
const CREW_FRAMES: Dictionary[String, StringName] = {"Tallyman": &"sable_crew", "Loader": &"sable_lookout"}

## The counting room: the decoy shelves against the office partition, the pay desk and its drawer hooks.
const SHELVES: Array[Vector2] = [Vector2(584, 200), Vector2(616, 200), Vector2(720, 200), Vector2(752, 200)]
const DECOYS := Vector2(600, 206)
const PAY_DESK := Vector2(688, 300)
const PAY_DESK_USE := Vector2(688, 308)
## The office: the Factor's desk, his place beside it, and the aftermath's inspect point.
const FACTOR_DESK := Vector2(688, 120)
const FACTOR := Vector2(724, 142)
const AFTERMATH_USE := Vector2(680, 130)
## M14 (R10): the back stair, a door in the office's back wall, and the Factor's way to it after the frame lie.
const BACK_STAIR := Vector2(712, 48)
const FACTOR_EXIT_PATH: Array[Vector2] = [Vector2(724, 90), Vector2(712, 66), Vector2(712, 56)]
## M14 addendum 4 (agent L; H7): the Factor's entrance scene. Its area covers the office doorway's inside (the gap in
## the timber wall, columns 41-42, and the step in): only coming in through the door crosses it. It opens
## slice_warehouse.dialogue `factor_entrance` (agent N's) once per story state: while ENTRANCE_FLAG is unset (its first
## line applies `csq_slice_factor_met`, which sets it: saved with the story), never after the outcomes that take him
## out of the office.
const ENTRANCE_RECT := Rect2(656, 124, 32, 40)
const ENTRANCE_TITLE := "factor_entrance"
const ENTRANCE_FLAG := &"flag_slice_factor_met"
## M14 (E4): hint zones (agent C's points, docs/quests/slice_world_hooks.md): rects in location coordinates.
const HINT_HOLD: Array[Rect2] = [Rect2(336, 96, 32, 192), Rect2(472, 288, 96, 48)]
const HINT_GRATE := Rect2(416, 120, 64, 40)
const HINT_LEDGER := Rect2(560, 224, 32, 48)
const HINT_FACTOR := Rect2(656, 192, 32, 32)


var _b: Builder
var _s: Slice


func _init(builder: Builder, slice: Slice) -> void:
	_b = builder
	_s = slice


func warehouse() -> Location:
	var room := Rect2i(Vector2i.ZERO, SIZE * Builder.TILE)
	var location: Location = _b._location(Slice.WAREHOUSE, room, "ambient_interior", load(Slice.INTERIOR_TILE_SET))
	_s.void_around(location, room)
	_paint()
	_bay()
	_aisles()
	_hold()
	_counting_room()
	_office()
	_b._prop(Builder.P.DOOR, FRONT_DOOR, "FrontDoor", _b._floor_props)
	_b._door(FRONT_DOOR, Slice.DOCKS, &"warehouse_front", "DoorToQuay")
	_b._spawn("front", FRONT_DOOR + SPAWN_DROP, Vector2i.DOWN)
	_b._door(HATCH, Slice.DOCKS, &"warehouse_hatch", "DoorToHatch")
	_b._exits.get_node(^"DoorToHatch").set(&"verb", Texts.HATCH_UP_VERB)
	_b._spawn("hatch", HATCH - SPAWN_DROP, Vector2i.UP)
	_senses()
	return location


## Pass 2: a hanging lamp on the overhead layer (over everyone), its light just below the globe.
func _hanging_lamp(at: Vector2) -> void:
	var overhead: Node2D = _b._root.get_node_or_null(^"HangingLamps") as Node2D
	if overhead == null:
		overhead = Node2D.new()
		_b._add(_b._root, overhead, "HangingLamps")
		_b._root.move_child(overhead, _b._overhead.get_index() + 1)
	_s.prop(&"pass2", Slice.P2P.HANGING_LAMP, at + Vector2(0, 19), "HangingLamp", Rect2i(), overhead)
	_b._light("lamp_light", at + Vector2(0, 6), "HangingLampLight")


## M14 (agent B3, agent C): a faint trail of drops from the hold to the office (the Factor's nightly count), the gold
## key rim on the pay desk's hidden drawer and on the Factor, and the Senses notes from Texts.SENSES_NOTES.
func _senses() -> void:
	_s.senses_trail(_b._floor_props, PackedVector2Array(DROPS_TRAIL), 0, [_s.flag(&"flag_slice_active"),
			_s.flag(&"flag_slice_captives_freed", true)], "SensesDropsTrail")
	_s.key_rim(_b._sorted.get_node(^"PayDeskSenses"))
	_s.key_rim(_b._sorted.get_node(^"Factor"))
	_s.place_senses_notes(_b._root as Location)


# --- Tiles ------------------------------------------------------------------------------------------------

func _paint() -> void:
	var last_row: int = SIZE.y - 1
	var last_col: int = SIZE.x - 1
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var cell := Vector2i(x, y)
			var partition: bool = (x == PARTITION_COLUMN and y >= 3 and y < last_row and not y in PARTITION_GAP_ROWS)
			if partition:
				# Pass 2: the whitewashed brick partition over the planks: its cap seen from above, and, where the
				# run ends toward the viewer above the doorway, its end (cap, face, footing) showing its thickness.
				_s.tile(_b._ground, cell, _b._pick([Slice.IT.PLANKS_A, Slice.IT.PLANKS_B, Slice.IT.PLANKS_C], cell),
						Slice.INTERIOR_COLUMNS)
				var to_gap: int = PARTITION_GAP_ROWS[0] - y
				var piece: int = Slice.P2.BRICK_CAP_V
				if to_gap == 3:
					piece = Slice.P2.BRICK_END_CAP
				elif to_gap == 2:
					piece = Slice.P2.BRICK_END_FACE
				elif to_gap == 1:
					piece = Slice.P2.BRICK_END_BASE
				_s.pass2_tile(_b._walls, cell, piece)
			elif x == 0 or x == last_col:
				var flags: int = TileSetAtlasSource.TRANSFORM_TRANSPOSE
				if x == last_col:
					flags |= TileSetAtlasSource.TRANSFORM_FLIP_H
				_b._walls.set_cell(cell, 0, _b._atlas(Builder.I.WALL_CAP), flags)
			elif y == 0:
				_b._walls.set_cell(cell, 0, _b._atlas(Builder.I.WALL_CAP))
			elif y == 1:
				_b._walls.set_cell(cell, Slice.SRC_BRICK, _b._atlas(_b._pick([Builder.S.BRICK_A, Builder.S.BRICK_B], cell)))
			elif y == 2:  # a stone footing, so the brick wall reads apart from the plank floor
				_b._walls.set_cell(cell, Slice.SRC_BRICK, _b._atlas(Builder.S.MASONRY_BASE))
			elif y >= OFFICE_CAP_ROW and y <= OFFICE_ROW and x > PARTITION_COLUMN and not x in OFFICE_GAP_COLUMNS:
				# Pass 2: the office's timber wall: top rail over the boards, plank face, base.
				if y == OFFICE_CAP_ROW:
					_b._ground.set_cell(cell, 0, _b._atlas(Builder.I.BOARDS_A))
				var plank: int = Slice.P2.PLANK_CAP_H if y == OFFICE_CAP_ROW else (Slice.P2.PLANK_FACE
						if y < OFFICE_ROW else Slice.P2.PLANK_FACE_BASE)
				_s.pass2_tile(_b._walls, cell, plank)
			elif y == last_row:
				_b._walls.set_cell(cell, 0, _b._atlas(Builder.I.WALL_CAP), TileSetAtlasSource.TRANSFORM_FLIP_V)
			elif HOLD_FLOOR.has_point(cell) or BAY_APRON.has_point(cell):
				_b._ground.set_cell(cell, Slice.SRC_BRICK, _b._atlas(_b._pick([Builder.S.FLAG_A, Builder.S.FLAG_B], cell)))
			elif OFFICE.has_point(cell):
				_b._ground.set_cell(cell, 0, _b._atlas(_b._pick([Builder.I.BOARDS_A, Builder.I.BOARDS_A,
						Builder.I.BOARDS_B], cell)))
			else:
				_s.tile(_b._ground, cell, _b._pick([Slice.IT.PLANKS_A, Slice.IT.PLANKS_B, Slice.IT.PLANKS_C], cell),
						Slice.INTERIOR_COLUMNS)
	for y: int in range(OFFICE_RUG.position.y, OFFICE_RUG.end.y):
		for x: int in range(OFFICE_RUG.position.x, OFFICE_RUG.end.x):
			var col: int = 0 if x == OFFICE_RUG.position.x else (2 if x == OFFICE_RUG.end.x - 1 else 1)
			var row: int = 0 if y == OFFICE_RUG.position.y else (2 if y == OFFICE_RUG.end.y - 1 else 1)
			var index: int = [[Slice.IT.RUG_TL, Slice.IT.RUG_T, Slice.IT.RUG_TR], [Slice.IT.RUG_L, Slice.IT.RUG_C,
					Slice.IT.RUG_R], [Slice.IT.RUG_BL, Slice.IT.RUG_B, Slice.IT.RUG_BR]][row][col]
			_s.tile(_b._detail, Vector2i(x, y), index, Slice.INTERIOR_COLUMNS)
	# Pass 2: floor marks. The bay's chalk (a staging line, its corner, tallies with an arrow to the door), the oil
	# under the cart, scuffs along the aisles and from the door, sawdust by the open crate, hay by the bales.
	_s.pass2_tile(_b._detail, Vector2i(2, 7), Slice.P2.CHALK_CORNER)
	for x: int in range(3, 9):
		_s.pass2_tile(_b._detail, Vector2i(x, 7), Slice.P2.CHALK_LINE)
	_s.pass2_tile(_b._detail, Vector2i(9, 4), Slice.P2.CHALK_TALLY)
	_s.pass2_tile(_b._detail, Vector2i(6, 5), Slice.P2.OIL_STAIN)
	for cell: Vector2i in [Vector2i(4, 4), Vector2i(5, 6), Vector2i(13, 11), Vector2i(16, 12), Vector2i(19, 11),
			Vector2i(14, 17), Vector2i(18, 18), Vector2i(26, 18), Vector2i(29, 20)]:
		_s.pass2_tile(_b._detail, cell, _b._pick([Slice.P2.SCUFF_A, Slice.P2.SCUFF_B], cell))
	_s.pass2_tile(_b._detail, Vector2i(5, 14), Slice.P2.SAWDUST)
	for cell: Vector2i in [Vector2i(11, 11), Vector2i(11, 17), Vector2i(3, 19)]:
		_s.pass2_tile(_b._detail, cell, Slice.P2.HAY_LITTER)


# --- Places -----------------------------------------------------------------------------------------------

## The loading bay: cargo staged where it is handled. By the door the handcart and the day's sacks; against the west
## wall a block of crates and an opened one being counted; barrels together in the south-west corner; the tally board
## and the sack rack on the back wall; a lantern post over the floor where the work is done.
func _bay() -> void:
	_s.prop(&"warehouse", Slice.WP.RACK_SACKS, Vector2(128, 54), "Rack", Rect2i(-14, -6, 28, 6))
	_s.prop(&"warehouse", Slice.WP.TALLY_BOARD, Vector2(184, 52), "TallyBoard", Rect2i(), _b._floor_props)
	_s.prop(&"docks", Slice.DP.HANDCART, Vector2(104, 84), "Handcart", Rect2i(-13, -8, 29, 8))
	_s.prop(&"docks", Slice.DP.SACKS, Vector2(30, 84), "Sacks", Rect2i(-13, -8, 28, 8))
	_s.prop(&"docks", Slice.DP.SACKS, Vector2(30, 108), "Sacks", Rect2i(-13, -8, 28, 8))
	# Pass 2: the west wall's stock: a lashed stack of crates, then bales.
	_s.prop(&"pass2_large", Slice.P2L.CRATE_STACK_L, Vector2(40, 192), "Crates", Rect2i(-27, -10, 54, 10))
	_s.prop(&"pass2_large", Slice.P2L.BALE_STACK_L, Vector2(40, 300), "Bales", Rect2i(-30, -10, 60, 10))
	_s.prop(&"warehouse", Slice.WP.CRATE_OPEN, Vector2(72, 230), "OpenCrate", Rect2i(-12, -7, 25, 7))
	_s.prop(&"docks", Slice.DP.ROPE_COIL, Vector2(98, 244), "RopeCoil", Rect2i(), _b._floor_props)
	_b._prop(Builder.P.BARREL, Vector2(28, 340), "Barrel")
	_b._prop(Builder.P.BARREL, Vector2(44, 346), "Barrel")
	_b._prop(Builder.P.BARREL, Vector2(28, 356), "Barrel")
	_s.prop(&"docks", Slice.DP.CRATE_STACK, Vector2(72, 356), "Crates", Rect2i(-15, -10, 30, 10))
	# Pass 2: hanging lamps over the bay and over each aisle, on the overhead layer (no posts in the lanes).
	for lamp: Vector2 in HANGING_LAMPS:
		_hanging_lamp(lamp)
	_b._prop(Builder.P.WINDOW_DARK, Vector2(256, 51), "Window", _b._floor_props)
	_b._light("window_moonlight", Vector2(256, 66), "BayMoonlight")


## The crate aisles: three runs of racks, east-west, with walkable aisles between them.
func _aisles() -> void:
	for y: int in [136, 232, 328]:
		for i: int in 4:
			var index: int = Slice.WP.RACK_CRATES if (i + floori(y / 96.0)) % 2 == 0 else Slice.WP.RACK_SACKS
			_s.prop(&"warehouse", index, Vector2(230 + i * 28, y), "Rack", Rect2i(-14, -6, 28, 6))
	# Pass 2: the aisles end in cover: bales at the west ends, crate stacks at the east ends (the hold's edge).
	for y: int in [188, 284]:
		_s.prop(&"pass2", Slice.P2P.BALE_STACK_M, Vector2(204, y), "Bales", Rect2i(-14, -8, 30, 8))
		_s.prop(&"pass2", Slice.P2P.CRATE_STACK_M, Vector2(330, y), "Crates", Rect2i(-14, -8, 30, 8))


## The hold: the enclosure and its captives, the grate, the keepers, the lantern.
func _hold() -> void:
	_s.blocker(ENCLOSURE, "Enclosure")
	_s.prop(&"large", Slice.LP.HOLDING_PEN, PEN, "Pen")
	for feet: Vector2 in CAGES:
		_s.prop(&"warehouse", Slice.WP.CAGE_PANEL, feet, "Cage")
	for feet: Vector2 in [Vector2(412, 98), Vector2(458, 100)]:
		_s.prop(&"warehouse", Slice.WP.STRAW, feet, "Straw", Rect2i(), _b._floor_props)
	_s.prop(&"warehouse", Slice.WP.WATER_BUCKET, Vector2(470, 66), "WaterBucket")
	_s.prop(&"warehouse", Slice.WP.LANTERN_FLOOR, Vector2(424, 66), "SharedLantern")
	_b._light("candle_light", Vector2(424, 56), "SharedLanternLight")
	var captives := Node2D.new()
	_b._add(_b._sorted, captives, "Captives")
	captives.y_sort_enabled = true
	for entry: Array in CAPTIVES:
		var feet: Vector2 = entry[0]
		var key: StringName = entry[1]
		var figure := _s.figure(feet, key, String(key).to_pascal_case(), captives)
		var out := _s.story_exit(figure, &"flag_slice_captives_freed", 0, _way_out(feet), "LeavesByHatch")
		out.set(&"start_delay", CAPTIVE_ORDER.find(key) * CAPTIVE_GAP_SECONDS)
		out.set(&"walk_speed", CAPTIVE_EXIT_SPEED)
		if key == &"bram":  # M14 addendum 4 (H4): his line at the grate knows whether he heard or saw the hold fight
			_s.witness(figure, [_b._walls.get_node(^"Enclosure")]).set(&"character_id", &"char_slice_bram")
	var ida := _s.npc(&"char_slice_ida", Slice.DIALOGUE_WAREHOUSE, "ida", IDA, &"ida", Vector2.DOWN, "Ida")
	var ida_out := _s.story_exit(ida, &"flag_slice_ida_left", 0, _way_out(IDA), "LeavesByHatch")
	_s.witness(ida, [_b._walls.get_node(^"Enclosure")])  # M14 addendum 4 (H4): she sees the hold fight through the bars
	var ida_present: Array[ConditionData] = [_s.recruit_in([&"unknown", &"met"]), _s.flag(&"flag_slice_ida_left", true)]
	ida_out.set(&"conditions", ida_present)
	ida_out.set(&"walk_speed", IDA_EXIT_SPEED)
	var grate := _s.hook(GRATE, &"char_slice_bram", Slice.DIALOGUE_WAREHOUSE, "hold", Texts.GRATE_VERB, "Grate")
	grate.set(&"counts_as_talk", true)  # M14 addendum 4 (H3): the talk at the grate is a talk with Bram
	_s.presence(grate, [_s.flag(&"flag_slice_keeper_west_down"), _s.flag(&"flag_slice_keeper_east_down"),
			_s.flag(&"flag_slice_captives_freed", true)])
	for keeper: Array in KEEPERS:
		var consequence: StringName = keeper[1]
		var made := _s.enemy(Slice.BRAWLER_SCENE, keeper[0] as Vector2, keeper[2] as String, consequence, consequence,
				&"hold_keeper")
		if made == null:
			continue
		# M14 (lead; agents B, C): gone for good once down (its own flag), and B2's feeding amount.
		_s.set_checked(made, &"absent_when_flag", keeper[3] as StringName)
		_s.set_checked(made, &"feed_health_gain", KEEPER_FEED_HEALTH)
	_crew()
	# The fight's light, and a few crates in the open hold for cover.

	_b._prop(Builder.P.CRATE, Vector2(456, 268), "Crate")
	_b._prop(Builder.P.CRATE, Vector2(472, 268), "Crate")
	_b._prop(Builder.P.CRATE, Vector2(464, 256), "Crate")
	# Pass 2: a lamp over the grate, the thing to reach in the hold.
	_b._light("window_glow", GRATE + Vector2(0, 18), "GrateLight")
	# A lantern left by the trapdoor, so the way out by the canal can be found.
	_s.prop(&"quay", Slice.QP.CANAL_HATCH_OPEN, HATCH_FEET, "CanalHatch", HATCH_SHAFT)
	_s.prop(&"warehouse", Slice.WP.LANTERN_FLOOR, HATCH + Vector2(22, -6), "HatchLantern")
	_b._light("window_glow", HATCH + Vector2(22, -16), "HatchLanternLight")


## The counting room: fair copies on the shelves, the pay desk and its two drawer hooks (Senses, or Ida's tip).
func _counting_room() -> void:
	for feet: Vector2 in SHELVES:
		_b._prop(Builder.P.BOOKSHELF, feet, "Shelf")
	_s.inspect(DECOYS, Vector2(52, 8), "InspectLedgers", PackedStringArray(Texts.LEDGERS_LINES),
			Texts.LEDGERS_VERB)
	_s.prop(&"warehouse", Slice.WP.CABINET, Vector2(800, 216), "Cabinet", Rect2i(-12, -6, 24, 6))
	_s.prop(&"warehouse", Slice.WP.STOOL, Vector2(700, 284), "Stool", Rect2i(-6, -4, 12, 4))
	var desk: Prop = _b._prop(Builder.P.DESK, PAY_DESK, "PayDesk")
	_b._prop(Builder.P.CANDELABRA, Vector2(-8, -16), "Candelabra", desk)
	_s.prop(&"warehouse", Slice.WP.LEDGER, Vector2(6, -13), "Ledger", Rect2i(), desk)
	_b._light("candle_light", PAY_DESK + Vector2(-6, -32), "DeskCandles")
	# Pass 2: the office doorway lit from inside, so the way to the Factor reads from the counting room.
	_b._light("window_glow", Vector2(672, 196), "OfficeDoorGlow")
	_s.prop(&"pass2", Slice.P2P.DOORFRAME_PLANK_OPEN, OFFICE_DOORFRAME, "OfficeDoorframe", Rect2i(), _b._floor_props)
	_s.prop(&"pass2", Slice.P2P.PAPERS_BOXES, Vector2(796, 300), "PapersBoxes", Rect2i(-13, -6, 26, 6))
	var senses := Node2D.new()
	senses.position = PAY_DESK_USE
	_b._add(_b._sorted, senses, "PayDeskSenses")
	_s.hook(Vector2.ZERO, &"char_adrian", Slice.DIALOGUE_WAREHOUSE, "pay_desk", Texts.DRAWER_VERB, "Drawer",
			senses)
	_s.presence(senses, [_s.held(&"item_slice_casebook_page", true)])
	_b._senses_component(Builder.SENSES_REVEAL_SCRIPT, senses, "SensesReveal")
	var told := _s.hook(PAY_DESK_USE, &"char_adrian", Slice.DIALOGUE_WAREHOUSE, "pay_desk", Texts.DRAWER_VERB,
			"DrawerTold")
	_s.presence(told, [_s.flag(&"flag_slice_ida_told"), _s.held(&"item_slice_casebook_page", true)])


## The Factor's office: his desk and lamp, the strongbox, a stove and the canal window; the Factor; the aftermath.
func _office() -> void:
	_b._prop(Builder.P.WINDOW_RAIN, Vector2(760, 51), "CanalWindow", _b._floor_props)
	_b._light("window_moonlight", Vector2(760, 66), "WindowMoon")
	_s.prop(&"warehouse", Slice.WP.STOVE, Vector2(600, 62), "Stove", Rect2i(-8, -6, 16, 6))
	_b._light("window_glow", Vector2(600, 50), "StoveGlow")
	_s.prop(&"warehouse", Slice.WP.CABINET, Vector2(800, 62), "Cabinet", Rect2i(-12, -6, 24, 6))
	_s.prop(&"warehouse", Slice.WP.CLERK_DESK, FACTOR_DESK, "FactorDesk", Rect2i(-12, -6, 24, 6))
	_b._light("candle_light", FACTOR_DESK + Vector2(-8, -28), "DeskLamp")
	_s.prop(&"warehouse", Slice.WP.STRONGBOX, Vector2(744, 112), "Strongbox", Rect2i(-9, -5, 18, 5))
	var chair: Prop = _b._prop(Builder.P.CHAIR, FACTOR_DESK + Vector2(0, -14), "DeskChair")
	_b._prop(Builder.P.DOOR, BACK_STAIR, "BackStairDoor", _b._floor_props)
	var factor := _s.npc(&"char_slice_factor", Slice.DIALOGUE_WAREHOUSE, "factor", FACTOR, &"factor", Vector2.LEFT,
			"Factor")
	# The aftermath (eliminate, Q-37: shown, not seen): the chair on its side by the desk, ink across a closed book.
	var aftermath := Node2D.new()
	aftermath.position = FACTOR_DESK + Vector2(0, 1)
	_b._add(_b._sorted, aftermath, "Aftermath")
	var fallen: Prop = _b._prop(Builder.P.CHAIR, Vector2(-28, 10), "FallenChair", aftermath)
	fallen.rotation = -PI / 2.0
	fallen.footprint = Rect2i()
	_s.prop(&"warehouse", Slice.WP.SPILLED_INK, Vector2(-2, -26), "SpilledInk", Rect2i(), aftermath)
	_s.inspect(AFTERMATH_USE - aftermath.position, Vector2(16, 8), "InspectAftermath",
			PackedStringArray(Texts.AFTERMATH_LINES), Texts.AFTERMATH_VERB, &"", aftermath)
	# M14 (R10): his exits, staged when they happen during the visit (StoryExit); the aftermath and his chair follow
	# the kill. The aftermath has no PresenceCondition of its own: the kill's StoryExit owns it.
	# M14 addendum 4 (H1 audit): his walk to the back stair stays StoryExit's (tests/m14/qa_characters_test.gd reads it as
	# one); the stair door does not open for him yet (StoryExit has no door; see the M14 plan's record).
	_s.story_exit(factor, &"flag_slice_factor_deceived", 0, PackedVector2Array(FACTOR_EXIT_PATH), "LeavesByBackStair")
	# H4: at his desk he works the ledger between visitors (a gesture now and then, in place).
	_s.routine(factor, [FACTOR], [6.0], [Vector2.LEFT], [0])
	var cut := _s.story_exit(factor, &"flag_slice_factor_dead", 1, PackedVector2Array(), "KilledInOffice")
	var reveal: Array[NodePath] = [factor.get_path_to(aftermath)]
	var conceal: Array[NodePath] = [factor.get_path_to(chair)]
	cut.set(&"reveal", _from_parent(reveal))
	cut.set(&"conceal", _from_parent(conceal))
	cut.set(&"after_dialogue", _s.dialogue_resource(Slice.DIALOGUE_WAREHOUSE))
	cut.set(&"after_title", "factor_aftermath")
	# M14 (E4): the hint zones.
	for rect: Rect2 in HINT_HOLD:
		_s.hint_zone(rect, &"hint_hold", "HintHold")
	_s.hint_zone(HINT_GRATE, &"hint_grate", "HintGrate")
	_s.hint_zone(HINT_LEDGER, &"hint_ledger", "HintLedger")
	_s.hint_zone(HINT_FACTOR, &"hint_factor", "HintFactor")
	# M14 addendum 4 (H7): his entrance scene, never once he is dead or gone, nor once the night's dealing with him
	# is settled (review: a frame or blackmail made before Adrian walks in must not reopen the offer).
	var settled := ConditionData.new()
	settled.type = ConditionData.Type.QUEST_OUTCOME_IN
	settled.subject = &"quest_slice_factors_books"
	settled.values = [&"blackmail", &"frame", &"eliminate"]
	settled.negate = true
	var still_here: Array[ConditionData] = [_s.flag(&"flag_slice_factor_dead", true),
			_s.flag(&"flag_slice_factor_deceived", true), settled]
	_s.entrance(factor, ENTRANCE_RECT, Slice.DIALOGUE_WAREHOUSE, ENTRANCE_TITLE, ENTRANCE_FLAG, still_here,
			"FactorEntrance")


## QA B3: from `feet` inside the pen, along the inside of the bars to the door, then out to the hatch.
static func _way_out(feet: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array([Vector2(feet.x, PEN_INSIDE_Y)])
	path.append_array(PackedVector2Array(PEN_WAY_OUT))
	return path


## F5: Sable's night crew (Guards), each gone for good once down, with the quay guards' feeding amount.
func _crew() -> void:
	for entry: Array in CREW:
		var consequence: StringName = entry[4]
		var made := _s.enemy(Slice.GUARD_SCENE, entry[1] as Vector2, entry[0] as String, consequence, consequence,
				CREW_FRAMES[entry[0] as String])
		if made == null:
			continue
		_s.set_checked(made, &"absent_when_flag", entry[5] as StringName)
		_s.set_checked(made, &"feed_health_gain", CREW_FEED_HEALTH)
		_s.set_checked(made, &"patrol_points", PackedVector2Array(entry[2] as Array))
		_s.set_checked(made, &"start_facing", entry[3] as Vector2)
		_s.set_checked(made, &"alarm_radius", CREW_ALARM_RADIUS)


## Paths from the Factor to a node, made relative to a StoryExit (his child): one more step up.
static func _from_parent(paths: Array[NodePath]) -> Array[NodePath]:
	var made: Array[NodePath] = []
	for path: NodePath in paths:
		made.append(NodePath("../" + String(path)))
	return made
