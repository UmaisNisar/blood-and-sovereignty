extends RefCounted
## M9 (plan D14): the demo HQ, loc_demo_hq, and the yard's door to it, built with build_demo.gd's building
## blocks. Called from build_demo.gd; not run on its own. Layouts are data here, as there. Greybox and
## non-canon: the HQ has no building identity (GDD §11.1 leaves it open), no names and no lore.
##
## One room on the interior tiles, smaller than the view like the study, holding:
## - the door back to the yard, with the spawn `from_yard` in front of it;
## - the save point at a chair, with its spawn `rest` (the dawn autosave's checkpoint, NightCycle.HQ_SPAWN);
## - the operations board on the back wall (OperationsBoardStation);
## - the facility slot (FacilitySlot) for the Map room, a flat floor mark, and the map table that shows
##   once it is built (FacilityVisual);
## - the bed (HqBed) against the back wall, solid.
## The board and the bed are greybox polygons in palette colours, never art.
##
## M10 (plan E12): the demo recruit (char_demo_recruit, a greybox NPC talking through
## content/dialogue/demo_recruit.dialogue), always present; and the roster desk, the study's desk prop with the
## RosterStation in front of it (world/components/roster_station.gd, agent D3's). The recruit's character
## and conversation are required content. A missing station script is only a warning, as the M8 enemies are:
## the desk is placed without its station, and the builder says to run again once the script exists.
##
## M11 (plan F10): the politics table in the room's south-east corner, clear of the bed and the Map room's
## slot: a greybox table of letters and reports, solid, with the MapTable station (world/components/map_table.gd,
## verb "Study") at its front; using it opens the politics screen. Not the Map room's map table, which appears
## in its slot once built. The station's script is required.
##
## M13 (plan H3): re-skinned as the slice's refuge, an upper room above a chandler's, with the M13 atlases
## (build_slice.gd's tables): warm wallpaper and a rug, the iron stove and kettle, the rain window, the reading
## chair (the save point), the bed (an `HqBed` like before), the Lowtown chart (the politics table), the writing
## desk (the roster station), a clock and a few homely things. Every station keeps its place and node name, so the
## M9-M12 tests and drivers are unchanged. The slice's own pieces (the quay door, Adrian's desk and its hooks,
## Ida) come from build_slice.gd's `add_hq_pieces`. Gating (docs/quests/slice_world_hooks.md, plan D7):
## - the yard door and its prop, and the demo recruit: present only while `flag_slice_active` is unset;
## - the bed's Sleep: present only while `flag_slice_work_pending` is unset. The demo never sets it, so the bed is
##   as before; the slice's New Game sets it, and Hanne's scene or freeing the captives clears it, so a new
##   player can't sleep the slice away. (HqBed already refuses at dusk: it works only in the night phase; the
##   gate covers the night before the work is done.) The bed itself stays.
## Without `flag_slice_active` (and `flag_slice_work_pending`) the HQ behaves exactly as before.
##
## M14 (plan E11; owner R7, R14): the room reads as Adrian's home.
## - The "black mat" (R14) was the Map room slot's floor mark, a flat 40 x 14 Stone 1 rectangle (`SlotMark`) in the
##   middle of the boards: unlit, unframed and meaningless before the Map room is built. It is gone; the slot shows
##   agent A1's `build_site` (a chalked outline, planks, folded trestles, a rolled chart: "something will be set up
##   here"), which the FacilityVisual hides once the map table stands there.
## - The iron stove gives way to A1's animated fireplace on the back wall (`FireplaceFire`, `Sorted/FireplaceFire`,
##   its light `FireLight` pulsing with the flames), a log basket and a footstool; a painting beside the desk. Every
##   station keeps its place and name.
## - Pass 2 (lead, after the first captures: "a big bare floor with the furniture pushed to the edges"): the room is
##   zoned like a lived-in upper room. West, the hearth corner: the fireplace with the armchair (the save point) at
##   its side, the rug, a footstool and the tea table, the bookcase and a log basket. Middle, the work corner: Adrian's
##   desk, the board, and the Lowtown chart table brought beside them (M11's table and its station moved from the
##   south-east corner; tests/m11/qa_driver_m11.gd follows it), the shelves of books over the desk, archive boxes by
##   it. By the quay door, Adrian's coat on its rack and A1's stove nook (range, kettle, shelf, pans; Ida waits by the
##   stove, as her line says). East, the bed in A1's curtained alcove, a steamer trunk at its side. West, a window seat
##   (slice only: in the demo the yard door stands there). Along the front, the roster desk with its boxes, a settee,
##   books and the clock.

const Builder := preload("res://tools/world/build_demo.gd")
const Slice := preload("res://tools/world/build_slice.gd")

const HQ := &"loc_demo_hq"
const YARD := &"loc_demo_yard"
## NightCycle.HQ_SPAWN, written out: a `-s` script can't preload the autoload's script (it uses autoloads).
const REST := &"rest"
const MAP_ROOM := &"facility_map_room"
const BOARD_SCRIPT := "res://world/components/operations_board_station.gd"
const SLOT_SCRIPT := "res://world/components/facility_slot.gd"
const VISUAL_SCRIPT := "res://world/components/facility_visual.gd"
const BED_SCRIPT := "res://world/components/hq_bed.gd"
## M10: the roster station (D3's component) and the demo recruit's NPC.
const ROSTER_STATION_SCRIPT := "res://world/components/roster_station.gd"
const RECRUIT_CHARACTER := &"char_demo_recruit"
const RECRUIT_DIALOGUE := "res://content/dialogue/demo_recruit.dialogue"
const RECRUIT_START := "recruit"
## M11: the map table station (the politics screen).
const MAP_TABLE_SCRIPT := "res://world/components/map_table.gd"

## A door's spawn is a step below its threshold, just out of its reach, as in build_demo_combat.gd.
const SPAWN_DROP := Vector2(0, 28)
## The yard's back wall, between its windows at x 168 and 264, and west of the M8 doors (x 312, 408); clear of
## the M4 route (y 200 and the quay), of the crates (x 120-138) and of the Lamplighter (256, 170).
const YARD_HQ_DOOR := Vector2(216, 112)

# --- The room: 32 x 14 tiles (512 x 224 px), front wall cut away -------------------------------------
## Rows 0-2 the back wall, 13 the front wall's cap, columns 0 and 31 the side walls: floor y 48-208.
const ROOM_SIZE := Vector2i(32, 14)
const DOOR := Vector2(64, 48)
## The save point at a chair, as the study's: its origin the chair's front, `rest` a step below facing it.
const CHAIR := Vector2(160, 82)
const SAVE_POINT := Vector2(160, 86)
const REST_FEET := Vector2(160, 116)
## The board hangs on the wallpaper; its point of use is the floor at its foot.
const BOARD_RECT := Rect2(248, 12, 48, 26)
const BOARD_USE := Vector2(272, 54)
## The map table's front edge (FacilityVisual's origin); the slot's point of use just in front of it.
const SLOT_FEET := Vector2(368, 136)
const SLOT_USE := Vector2(368, 140)
## The bed, its head against the back wall; its point of use at its foot.
const BED_RECT := Rect2(444, 48, 24, 38)
const BED_USE := Vector2(456, 90)
## M10: the roster desk (feet) on the west side, below the door's spawn, and its point of use a step in front
## of it; the recruit stands in the open floor between the chair and the map table, clear of every path.
const ROSTER_DESK := Vector2(96, 160)
const ROSTER_USE := Vector2(96, 170)
const RECRUIT_FEET := Vector2(240, 168)
## M11: the politics table's front edge (its origin, y-sorted under Sorted) in the south-east corner, below the
## bed and east of the Map room's slot; its point of use a step in front of it.
## M14 pass 2: in the work corner, beside the board and Adrian's desk.
const POLITICS_TABLE := Vector2(288, 130)
const POLITICS_USE := Vector2(288, 140)
## Its footprint (solid, as FacilityVisual's), relative to the origin. M13: drawn by the Lowtown chart (the slice's
## map_table prop) instead of M11's greybox polygons.
const POLITICS_FOOTPRINT := Rect2(-20, -10, 40, 10)

## M13: the stove and kettle on the back wall right of the quay door, the rain window left of the chair, and the
## rug under the reading corner.
## M14: the fireplace's feet (against the back wall, its hearth slab on the floor), solid at its base.
## M14 pass 2: the fireplace heads the hearth corner beside the armchair; the stove nook is by the quay door, with
## the rain window over it; the alcove's partition is a short wall (column, first and last row) west of the bed.
const FIREPLACE := Vector2(120, 64)
const FIREPLACE_FOOTPRINT := Rect2i(-27, -14, 54, 14)
const STOVE := Vector2(384, 64)
const WINDOW_SEAT := Vector2(68, 64)
const RUG := Rect2i(5, 5, 6, 4)
## The bed's art (feet), over the bed's solid rect.
const BED_FEET := Vector2(456, 88)

## M14 addendum 3 (G7, the warehouse motive; agent N): Hanne Toller waits by the stove nook at dusk, near the quay door
## she came in by, while `flag_slice_briefing_pending` is set (New Game sets it; her scene or freeing the captives
## clears it). Her scene, slice_hq.dialogue `hanne_hq`, comes after the letter and before the board offers
## the warehouse. Clear of the stations' approaches (x 368 and 456 from below) and of Ida's spot (she never shows then).
const HANNE_FEET := Vector2(400, 100)
const HANNE_START := "hanne_hq"
## M14 addendum 4 (H1, H4): her place at the stove nook's front (warming her hands, facing it), and her way out: west
## below the nook, then up to the quay door (it opens at the last point).
const HANNE_STOVE := Vector2(396, 76)
const HANNE_LEAVE: Array[Vector2] = [Vector2(340, 100), Vector2(328, 80), Vector2(328, 56)]

## Palette colours (art_source/palette/gravenholm.gpl).
const RECRUIT_BODY := Color("#5E8C6A")  # Moss 3, told apart from the M5 NPCs' greys and blue-grey

var _b: Builder
var _s: Slice
## M10 content, loaded by check_content().
var _recruit_character: CharacterData = null
var _recruit_dialogue: Resource = null
var _has_roster_station: bool = false


func _init(builder: Builder, slice: Slice) -> void:
	_b = builder
	_s = slice


## The content the HQ references: its components and the facility. False, with a message per missing item:
## nothing has been written yet at that point.
func check_content() -> bool:
	var missing := PackedStringArray()
	for path: String in [BOARD_SCRIPT, SLOT_SCRIPT, VISUAL_SCRIPT, BED_SCRIPT]:
		if not ResourceLoader.exists(path) or not load(path) is Script:
			missing.append("the component %s" % path)
	var registry: FacilityRegistry = null
	if ResourceLoader.exists(FacilityRegistry.PATH):
		registry = load(FacilityRegistry.PATH) as FacilityRegistry
	if registry == null or not registry.has(MAP_ROOM):
		missing.append("the facility %s in %s" % [MAP_ROOM, FacilityRegistry.PATH])
	for item: String in missing:
		printerr("BUILD_DEMO: missing M9 content: ", item)
	var has_map_table: bool = ResourceLoader.exists(MAP_TABLE_SCRIPT) and load(MAP_TABLE_SCRIPT) is Script
	if not has_map_table:
		printerr("BUILD_DEMO: missing M11 content: the component ", MAP_TABLE_SCRIPT)
	return _check_recruit_content() and missing.is_empty() and has_map_table


## M10: the recruit's character and conversation (required) and the roster station's script (a warning).
func _check_recruit_content() -> bool:
	var missing := PackedStringArray()
	var characters: CharacterRegistry = null
	if ResourceLoader.exists(CharacterRegistry.PATH):
		characters = load(CharacterRegistry.PATH) as CharacterRegistry
	_recruit_character = characters.find(RECRUIT_CHARACTER) if characters != null else null
	if _recruit_character == null:
		missing.append("the character %s in %s" % [RECRUIT_CHARACTER, CharacterRegistry.PATH])
	if ResourceLoader.exists(RECRUIT_DIALOGUE):
		_recruit_dialogue = load(RECRUIT_DIALOGUE)
	if _recruit_dialogue == null:
		missing.append("the dialogue %s" % RECRUIT_DIALOGUE)
	for item: String in missing:
		printerr("BUILD_DEMO: missing M10 content: ", item)
	_has_roster_station = ResourceLoader.exists(ROSTER_STATION_SCRIPT) and load(ROSTER_STATION_SCRIPT) is Script
	if not _has_roster_station:
		print("BUILD_DEMO WARNING: %s does not exist yet: the HQ's roster desk is placed without its " % ROSTER_STATION_SCRIPT
				+ "RosterStation. Run the builder again once it exists.")
	return missing.is_empty()


## Called from the yard's build: the door to the HQ in its back wall and the spawn in front of it.
func add_yard_door() -> void:
	_b._prop(Builder.P.DOOR, YARD_HQ_DOOR, "HqDoor")
	_b._door(YARD_HQ_DOOR, HQ, &"from_yard", "DoorToHq")
	_b._spawn("from_hq", YARD_HQ_DOOR + SPAWN_DROP, Vector2i.DOWN)


func hq() -> Location:
	var room := Rect2i(Vector2i.ZERO, ROOM_SIZE * Builder.TILE)
	var location: Location = _b._location(HQ, room, "ambient_interior", load(Slice.INTERIOR_TILE_SET))
	# Night 1 around the room, excluded from every light, as in the study.
	var outer := Rect2(room.grow(480))
	var void_rect := _polygon(outer, Builder.NIGHT_1, location, "Void")
	void_rect.light_mask = 0
	location.move_child(void_rect, 1)  # after the CanvasModulate, before the ground
	_paint_room()
	var demo_only: Array[ConditionData] = [_s.flag(&"flag_slice_active", true)]
	var yard_door: Prop = _b._prop(Builder.P.DOOR, DOOR, "YardDoor")
	_s.presence(yard_door, demo_only)
	_b._door(DOOR, YARD, &"from_hq", "DoorToYard")
	_s.presence(_b._exits.get_node(^"DoorToYard"), demo_only)
	_s.prop(&"hq", Slice.HP.ARMCHAIR, CHAIR, "Chair", Rect2i(-11, -6, 22, 6))
	_b._save_point(SAVE_POINT, Vector2(16, 10), "SavePoint", REST)
	_board()
	_slot()
	_bed()
	_roster_desk()
	_recruit()
	_politics_table()
	_furnish()
	_b._light("candle_light", Vector2(220, 60), "Candle")
	_b._light("window_moonlight", WINDOW_SEAT + Vector2(0, -24), "Moonlight")
	_b._spawn("from_yard", DOOR + SPAWN_DROP, Vector2i.DOWN)
	_b._spawn(String(REST), REST_FEET, Vector2i.UP)
	_s.add_hq_pieces()  # after the M9 spawns: `from_yard` stays the first (the reach checks start there)
	_hanne()
	_s.apply_layers(&"loc_demo_hq", null)  # M14 §4G: the agents' content layers
	return location


## Walls, floor boards and the cut-away front wall, as the study's.
func _paint_room() -> void:
	var last_row: int = ROOM_SIZE.y - 1
	var last_col: int = ROOM_SIZE.x - 1
	for y: int in ROOM_SIZE.y:
		for x: int in ROOM_SIZE.x:
			var cell := Vector2i(x, y)
			if x == 0 or x == last_col:
				var flags: int = TileSetAtlasSource.TRANSFORM_TRANSPOSE
				if x == last_col:
					flags |= TileSetAtlasSource.TRANSFORM_FLIP_H
				_b._walls.set_cell(cell, 0, _b._atlas(Builder.I.WALL_CAP), flags)
			elif y == 1:
				_s.tile(_b._walls, cell, Slice.IT.WALLPAPER_WARM, Slice.INTERIOR_COLUMNS)
			elif y <= 2:
				_b._walls.set_cell(cell, 0, _b._atlas([Builder.I.WALL_CAP, Builder.I.WALLPAPER, Builder.I.WAINSCOT][y]))
			elif y == last_row:
				_b._walls.set_cell(cell, 0, _b._atlas(Builder.I.WALL_CAP), TileSetAtlasSource.TRANSFORM_FLIP_V)
			else:
				_b._ground.set_cell(cell, 0, _b._atlas(_b._pick([Builder.I.BOARDS_A, Builder.I.BOARDS_A,
						Builder.I.BOARDS_B], cell)))


## A pinboard on the wall (frame, cork, pinned sheets) and the station at its foot.
func _board() -> void:
	var board := Node2D.new()
	_b._add(_b._floor_props, board, "Board")
	# M13: the slice's corkboard art (wall-mounted, drawn over BOARD_RECT's rows 12-38).
	_s.prop(&"hq", Slice.HP.CORKBOARD, Vector2(BOARD_RECT.get_center().x, 51), "Corkboard", Rect2i(), board)
	_station(BOARD_SCRIPT, BOARD_USE, Vector2(32, 10), "OperationsBoard")


## The slot's build site, the map table that replaces it once built, and the slot itself. (M14: the build site
## replaced M9's flat stone mark, the owner's "black mat".)
func _slot() -> void:
	var site: Prop = _s.prop(&"quay_large", Slice.QL.BUILD_SITE, SLOT_FEET + Vector2(4, 0), "BuildSite")
	var visual := Node2D.new()
	visual.set_script(load(VISUAL_SCRIPT))
	visual.set(&"facility_id", MAP_ROOM)
	visual.position = SLOT_FEET
	_b._add(_b._sorted, visual, "MapTable")
	var until_built: Array[NodePath] = [visual.get_path_to(site)]
	visual.set(&"shown_until_built", until_built)
	var slot := _station(SLOT_SCRIPT, SLOT_USE, Vector2(40, 8), "FacilitySlot")
	slot.set(&"facility_id", MAP_ROOM)


## The bed against the back wall (M13: the slice's bed art), a solid body, and the bed's use at its foot, present
## only while the slice's night work is not pending (see the top of this file).
func _bed() -> void:
	var bed := Node2D.new()
	_b._add(_b._floor_props, bed, "Bed")
	_s.prop(&"hq", Slice.HP.BED, BED_FEET, "BedFrame", Rect2i(), bed)
	# M14 pass 2: A1's curtained alcove around it, drawn over the bed's sides (its feet a pixel below the bed's).
	_s.prop(&"pass2_large", Slice.P2L.BED_ALCOVE, BED_FEET + Vector2(0, 1), "BedAlcove")
	var body := StaticBody2D.new()
	body.collision_layer = Builder.WORLD_LAYER
	body.collision_mask = 0
	_b._add(bed, body, "Body")
	_b._shape(body, BED_RECT)
	var sleep := _station(BED_SCRIPT, BED_USE, Vector2(24, 8), "Sleep")
	_s.presence(sleep, [_s.flag(&"flag_slice_work_pending", true)])


## M10: the study's desk prop as the roster desk, and the RosterStation at its front when D3's script exists.
func _roster_desk() -> void:
	_b._prop(Builder.P.DESK, ROSTER_DESK, "RosterDesk")
	if _has_roster_station:
		_station(ROSTER_STATION_SCRIPT, ROSTER_USE, Vector2(32, 8), "RosterStation")


## M14 (G7): Hanne by the stove nook, facing the room, until her scene at the HQ is done (see HANNE_FEET).
## M14 addendum 4 (H1, H4): she waits as a person does, between the room and the stove's warmth (HANNE_ROUTINE), and
## when her scene ends she walks out by the quay door she came in by, as her last line says ("I'll be at my lamp on
## the quay"), the door opening for her: never a vanish. On a later visit she is simply gone.
func _hanne() -> void:
	var hanne := _s.npc(&"char_slice_hanne", Slice.DIALOGUE_HQ, HANNE_START, HANNE_FEET, &"hanne", Vector2.LEFT, "HanneHq")
	_s.presence_on_foot(hanne, [_s.flag(&"flag_slice_active"), _s.flag(&"flag_slice_briefing_pending")], HANNE_LEAVE,
			[], _b._exits.get_node(^"DoorToQuay"))
	_s.routine(hanne, [HANNE_FEET, HANNE_STOVE], [6.0, 4.0], [Vector2.LEFT, Vector2.UP], [1])


## M10: the demo recruit, a greybox NPC (npc.tscn) like the yard's, always present.
func _recruit() -> void:
	var npc := _b._instance(Builder.NPC_SCENE) as Node2D
	npc.set(&"character", _recruit_character)
	npc.set(&"dialogue", _recruit_dialogue)
	npc.set(&"dialogue_start", RECRUIT_START)
	npc.set(&"body_colour", RECRUIT_BODY)
	npc.position = RECRUIT_FEET
	_b._add(_b._sorted, npc, "Recruit")
	_s.presence(npc, [_s.flag(&"flag_slice_active", true)])  # M13: demo only (plan D7)


## M11: the politics table (M13: the Lowtown chart's art, and a solid body under Sorted) and the MapTable station at its front.
func _politics_table() -> void:
	var table := Node2D.new()
	table.position = POLITICS_TABLE
	_b._add(_b._sorted, table, "PoliticsTable")
	_s.prop(&"large", Slice.LP.MAP_TABLE, Vector2.ZERO, "LowtownChart", Rect2i(), table)  # M13: the chart
	var body := StaticBody2D.new()
	body.collision_layer = Builder.WORLD_LAYER
	body.collision_mask = 0
	_b._add(table, body, "Body")
	_b._shape(body, POLITICS_FOOTPRINT)
	_station(MAP_TABLE_SCRIPT, POLITICS_USE, Vector2(32, 8), "MapTableStation")


## M13: the room's homely things, clear of every station's approach (the drivers walk up to the stations from
## below: x 96, 160, 272, 368 and 456) and of the open floor at y 116.
func _furnish() -> void:
	# The hearth corner: the rug before the fire, the footstool on it, the tea table by the armchair, the bookcase and
	# the log basket.
	_rug(RUG)
	_fireplace()
	_s.prop(&"hq", Slice.HP.SIDE_TABLE_TEA, CHAIR + Vector2(24, 4), "TeaTable", Rect2i(-6, -4, 12, 4))
	_s.prop(&"hq", Slice.HP.BOOKCASE_LOW, Vector2(32, 60), "Bookcase", Rect2i(-13, -6, 26, 6))
	_s.prop(&"hq", Slice.HP.LOG_BASKET, Vector2(40, 96), "LogBasket", Rect2i(-10, -5, 20, 5))
	_s.prop(&"hq", Slice.HP.BOOKS_PILE, Vector2(60, 132), "Books", Rect2i(-6, -4, 12, 4))
	# The work corner: the painting over Adrian's desk; the coat stand by the door.
	_s.prop(&"pass2", Slice.P2P.WALL_SHELVES_BOOKS, Vector2(212, 54), "WallShelves", Rect2i(), _b._floor_props)
	_s.prop(&"pass2", Slice.P2P.COAT_RACK_ADRIAN, Vector2(302, 58), "CoatRack", Rect2i(), _b._floor_props)
	_s.prop(&"pass2", Slice.P2P.PAPERS_BOXES, Vector2(250, 98), "PapersBoxes", Rect2i(-13, -6, 26, 6))
	# The stove nook by the quay door: the stove and kettle, the water bucket, the rain window over them.
	_s.prop(&"pass2_large", Slice.P2L.STOVE_NOOK, STOVE, "StoveNook", Rect2i(-28, -10, 56, 10))
	_b._light("window_glow", STOVE + Vector2(0, -14), "StoveGlow")
	var seat: Prop = _s.prop(&"pass2", Slice.P2P.WINDOW_SEAT, WINDOW_SEAT, "WindowSeat", Rect2i(-13, -6, 26, 6))
	_s.presence(seat, [_s.flag(&"flag_slice_active")])
	# The sleeping alcove: the trunk at the bed's side, the sconce over it.
	_s.prop(&"pass2", Slice.P2P.TRUNK, Vector2(482, 110), "Trunk", Rect2i(-12, -5, 24, 5))
	_b._light("window_glow", Vector2(456, 60), "AlcoveGlow")
	# Along the front: papers by the roster desk, the settee, books, the candle stand and the clock.
	_s.prop(&"pass2", Slice.P2P.PAPERS_BOXES, Vector2(136, 174), "PapersBoxes", Rect2i(-13, -6, 26, 6))
	_s.prop(&"large", Slice.LP.SETTEE, Vector2(440, 186), "Settee", Rect2i(-26, -8, 52, 8))
	_s.prop(&"hq", Slice.HP.BOOKS_PILE, Vector2(176, 196), "Books", Rect2i(-6, -4, 12, 4))
	_s.prop(&"hq", Slice.HP.CANDLE_STAND, Vector2(208, 204), "CandleStand", Rect2i(-4, -3, 8, 3))
	_b._light("lamp_light", Vector2(208, 176), "CandleStandLight")
	_s.prop(&"hq", Slice.HP.CLOCK, Vector2(488, 196), "Clock", Rect2i(-6, -4, 12, 4))
	_s.prop(&"hq", Slice.HP.FERN, Vector2(28, 200), "Fern", Rect2i(-8, -4, 16, 4))
	_b._light("window_glow", POLITICS_TABLE + Vector2(10, -24), "ChartCandle")


## M14 (R7): the fireplace against the back wall, its hearth slab, the live fire with its light, the log basket and
## a footstool on the hearth's corner. The fire is `Sorted/FireplaceFire` (the fire sound's source, agent U).
func _fireplace() -> void:
	_s.blocker([Rect2(FIREPLACE_FOOTPRINT.position + Vector2i(FIREPLACE), FIREPLACE_FOOTPRINT.size)], "Fireplace")
	_s.fire(FIREPLACE, "FireplaceFire")
	_s.prop(&"hq", Slice.HP.FOOTSTOOL, FIREPLACE + Vector2(-12, 36), "Footstool", Rect2i(-7, -4, 14, 4))


## A rug (the slice's nine-patch) over `cells`, in the ground detail layer.
func _rug(cells: Rect2i) -> void:
	for y: int in range(cells.position.y, cells.end.y):
		for x: int in range(cells.position.x, cells.end.x):
			var col: int = 0 if x == cells.position.x else (2 if x == cells.end.x - 1 else 1)
			var row: int = 0 if y == cells.position.y else (2 if y == cells.end.y - 1 else 1)
			var index: int = [[Slice.IT.RUG_TL, Slice.IT.RUG_T, Slice.IT.RUG_TR], [Slice.IT.RUG_L, Slice.IT.RUG_C,
					Slice.IT.RUG_R], [Slice.IT.RUG_BL, Slice.IT.RUG_B, Slice.IT.RUG_BR]][row][col]
			_s.tile(_b._detail, Vector2i(x, y), index, Slice.INTERIOR_COLUMNS)


## An Interactable with `script_path` under Sorted, its origin the point of use.
func _station(script_path: String, pos: Vector2, size: Vector2, node_name: String) -> Area2D:
	var station := _b._component(script_path)
	station.position = pos
	station.collision_layer = Builder.INTERACT_LAYER
	station.collision_mask = 0
	_b._add(_b._sorted, station, node_name)
	_b._shape(station, Rect2(-size / 2.0, size))
	return station


## A filled whole-pixel rectangle in `colour` under `parent`.
func _polygon(rect: Rect2, colour: Color, parent: Node, node_name: String) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	polygon.color = colour
	_b._add(parent, polygon, node_name)
	return polygon
