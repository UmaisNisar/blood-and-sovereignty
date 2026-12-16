extends RefCounted
## M13 (plan H3, H4, H7): the vertical slice's places, built with build_demo.gd's building blocks. Called from
## build_demo.gd (which writes the one location registry); not run on its own. Layouts are data, as in the other
## builders. Everything here is `[PROPOSED]` content for the owner's M14 review.
##
## - loc_slice_docks, the Lowtown quay: build_slice_docks.gd.
## - loc_slice_warehouse, the Sable warehouse: build_slice_warehouse.gd.
## - The slice's pieces in the HQ (loc_demo_hq): the door to the quay, Adrian's desk with the packet, notebook,
##   end note and Clara's page, and Ida by the stove (`add_hq_pieces`, called from build_demo_hq.gd, which owns the
##   room, its stations and the demo-only gating).
##
## The world hooks (which node needs which id, and its presence conditions) are agent C's contract,
## docs/quests/slice_world_hooks.md. `check_content` stops the build before anything is written when any id it
## names is missing from its registry.
##
## Art: the M13 atlases (art_source/environment/SLICE_ATLAS_NOTES.md), all `candidate` until M14, through the
## tables below (one place to swap an atlas). Characters get their sprite frames (agent V's `frames` export,
## `*_frames.tres`); a missing frames file stops the build.

const Builder := preload("res://tools/world/build_demo.gd")
## M14: every player-facing string the slice's builders write (agent C edits it; this file only places it).
const Texts := preload("res://tools/world/slice_texts.gd")

const DOCKS_BUILDER := "res://tools/world/build_slice_docks.gd"
const WAREHOUSE_BUILDER := "res://tools/world/build_slice_warehouse.gd"
const DOCKS := &"loc_slice_docks"
const WAREHOUSE := &"loc_slice_warehouse"
const HQ := &"loc_demo_hq"
## Their scenes and player-facing names are in build_demo.gd (SLICE_SCENES, LOCATION_NAMES), with the one registry.

# --- Art (one table: swap an atlas here) ------------------------------------------------------------------
## Prop atlases: key -> [texture, cell, columns, glowing indexes (Candle 4-6 pixels: flames, lit glass, embers)].
const PROP_ATLASES: Dictionary[StringName, Array] = {
	&"docks": ["res://assets/props/slice_docks_props.png", Vector2i(32, 48), 8, [7]],
	&"warehouse": ["res://assets/props/slice_warehouse_props.png", Vector2i(32, 48), 8, [6, 7, 8, 13]],
	&"hq": ["res://assets/props/slice_hq_props.png", Vector2i(32, 48), 8, [2, 3, 4, 9, 12]],
	&"large": ["res://assets/props/slice_large_props.png", Vector2i(64, 64), 4, [1, 4, 5, 7]],
	# M14 (agent A1's kit, art_source/environment/M14_ATLAS_NOTES.md): framed doors and signs, quay furniture and the
	# canal hatch, the large quay pieces (the chandler's shopfront and display, the Sable doorway, the fish stall, the
	# dray, the HQ's build site).
	&"facade": ["res://assets/props/slice_facade_props.png", Vector2i(32, 48), 5, [0, 1, 2]],
	&"quay": ["res://assets/props/slice_quay_props.png", Vector2i(32, 48), 9, []],
	&"quay_large": ["res://assets/props/slice_quay_large_props.png", Vector2i(64, 64), 3, [0, 2, 4]],
	# M14 pass 2 (A1, M14_ATLAS_NOTES.md "Pass 2"): the HQ's and the warehouse's pieces, the lamplighter's ladder.
	&"pass2": ["res://assets/props/slice_pass2_props.png", Vector2i(32, 48), 6, [4, 7, 11]],
	&"pass2_large": ["res://assets/props/slice_pass2_large_props.png", Vector2i(64, 64), 4, [1]],
}
## Where each PropAtlas resource is saved (the props reference it).
const PROP_ATLAS_DIR := "res://world/props/"
const DOCKS_TILES := "res://assets/environment/slice_docks_tiles.png"
const INTERIOR_TILES := "res://assets/environment/slice_interior_tiles.png"
const STREET_TILES := "res://assets/environment/street_tiles.png"
const INTERIOR_M3_TILES := "res://assets/environment/interior_tiles.png"
## M14: A1's facade kit (16 x 16, 8 columns), source SRC_FACADE of the docks TileSet; and the fireplace's frames.
const FACADE_TILES := "res://assets/environment/slice_facade_tiles.png"
const FIREPLACE_SHEET := "res://assets/props/slice_fireplace_anim.png"
## M14 pass 2: A1's road, floor-mark and partition tiles (16 x 16, 8 columns), a source of both slice TileSets.
const PASS2_TILES := "res://assets/environment/slice_pass2_tiles.png"
## TileSets: the docks (source 0 the M3 street atlas as street.tres, source 1 the slice docks tiles) and the
## slice interiors (source 0 the M3 interior atlas as interior.tres, 1 the slice interior tiles, 2 the M3 street
## atlas for brick walls).
const DOCKS_TILE_SET := "res://world/tilesets/slice_docks.tres"
const INTERIOR_TILE_SET := "res://world/tilesets/slice_interior.tres"
const SRC_SLICE := 1
const SRC_BRICK := 2
## M14: the docks' facade kit (the docks TileSet's third source; the interiors' source 2 stays the brick).
const SRC_FACADE := 2
## M14 pass 2: A1's pass-2 tiles, source 3 of both slice TileSets.
const SRC_PASS2 := 3
const INTERIOR_COLUMNS := 5

## Docks tiles (slice_docks_tiles.png, 8 columns).
enum DT { PUDDLE, PUDDLE_WARM, WATER_LAMP_A, WATER_LAMP_B, DRAIN, HATCH_TOP, CARGO_TL, CARGO_TR, LADDER, EDGE_W,
		EDGE_E, CORNER_SW, CORNER_SE, HATCH_BOTTOM, CARGO_BL, CARGO_BR, PIER_EDGE_L, PIER_DECK, PIER_EDGE_R,
		BRICK_CORNICE, BRICK_PLINTH, RAILING, STEPS, GUTTER, PIER_END_L, PIER_END, PIER_END_R }
## Slice interior tiles (slice_interior_tiles.png, 5 columns).
enum IT { RUG_TL, RUG_T, RUG_TR, PLANKS_A, PLANKS_B, RUG_L, RUG_C, RUG_R, PLANKS_C, TRAPDOOR, RUG_BL, RUG_B,
		RUG_BR, WALLPAPER_WARM, HEARTH }
## Docks props.
enum DP { CRATE_STACK, CRATES_HIGH, BARREL_SIDE, SACKS, ROPE_COIL, BOLLARD, BOLLARD_ROPE, WALL_LANTERN, HOIST,
		NOTICE_BOARD, NET_RACK, NET_PILE, FISH_BOXES, HANDCART, ANCHOR, BENCH, DRAG_MARKS }
## Warehouse props.
enum WP { RACK_CRATES, RACK_SACKS, CAGE_PANEL, STRAW, WATER_BUCKET, CRATE_OPEN, LANTERN_FLOOR, LANTERN_POST,
		CLERK_DESK, LEDGER, CABINET, STRONGBOX, STOOL, STOVE, TALLY_BOARD, SPILLED_INK }
## HQ props.
enum HP { ARMCHAIR, BED, BOOKCASE_LOW, CANDLE_STAND, SIDE_TABLE_TEA, CLOCK, FERN, LOG_BASKET, PAINTING,
		WALL_SCONCE, FOOTSTOOL, COAT_STAND, BOOKS_PILE, CORKBOARD }
## Large props (64x64).
enum LP { BOAT_ROWING, BOAT_MOORED, CRANE, HOLDING_PEN, FIREPLACE, MAP_TABLE, SETTEE, WATCH_BOX }
## M14 facade tiles (slice_facade_tiles.png, 8 columns; "overlay" tiles go on the Facade or RoofDetail layers).
enum FT { RENDER_A, RENDER_B, BOARDS_A, BOARDS_B, RENDER_PLINTH, BOARDS_PLINTH, SLATE_A, SLATE_B, PANTILE_A,
		PANTILE_B, ROOF_RIDGE, ROOF_EAVES, PARAPET_L, PARAPET_R, DORMER_LIT, DORMER_DARK, CHIMNEY_TOP, CHIMNEY_STACK,
		EAVES_SHADOW, CORNICE_STONE, STRING_COURSE, QUOIN_L, QUOIN_R, DAMP_MOSS, DRAINPIPE_HEAD, DRAINPIPE,
		DRAINPIPE_SHOE, WINDOW_LIT_T, WINDOW_LIT_B, WINDOW_DARK_T, WINDOW_DARK_B, WINDOW_SMALL_LIT, WINDOW_SMALL_DARK,
		WINDOW_SHUT_T, WINDOW_SHUT_B, AWNING_L, AWNING_M, AWNING_R, BRICK_BAND, WALL_ANCHORS, GABLE_STEP_TL,
		GABLE_STEP_TM, GABLE_STEP_TR, GABLE_PLAIN_TL, GABLE_PLAIN_TM, GABLE_PLAIN_TR, STEP_L, STEP_R, GABLE_STEP_BL,
		GABLE_STEP_BM, GABLE_STEP_BR, GABLE_PLAIN_BL, GABLE_PLAIN_BM, GABLE_PLAIN_BR, CELLAR_FLAP, COAL_PLATE }
## M14 facade props (32 x 48, 5 columns).
enum FP { DOOR_SHOP, DOOR_TAVERN, DOOR_MISSION, DOOR_PLAIN, DOOR_SIDE_SABLE, SIGN_ANCHOR, SIGN_CHANDLER,
		SIGN_MISSION, WINDOW_BOX, SHUTTERS_OPEN }
## M14 quay props (32 x 48, 9 columns).
enum QP { MOORING_POST, MOORING_POST_ROPE, PALLET_SACKS, PALLET_CRATES, CARGO_SLING, PUMP, TROUGH,
		CANAL_HATCH_CLOSED, CANAL_HATCH_OPEN }
## M14 pass 2 tiles (slice_pass2_tiles.png, 8 columns; "overlay" ones on a layer over the floor).
enum P2 { SETTS_A, SETTS_B, SETTS_RUT, COBBLES_RUT, SETTS_KERB_N, SETTS_KERB_S, PUDDLE_LAMP_A, PUDDLE_LAMP_B, STRAW,
		ROPE_END, DROPPED_CAP, LEAVES, SCUFF_A, SCUFF_B, OIL_STAIN, SAWDUST, CHALK_LINE, CHALK_CORNER, CHALK_TALLY,
		BRICK_CAP_H, BRICK_CAP_V, BRICK_END_CAP, BRICK_END_FACE, BRICK_END_BASE, BRICK_WASH_A, BRICK_WASH_B,
		BRICK_WASH_BASE, PLANK_CAP_H, PLANK_FACE, PLANK_FACE_BASE, PLANK_CAP_V, PLANK_END_CAP, PLANK_END_FACE,
		PLANK_END_BASE, HAY_LITTER }
## M14 pass 2 props (32 x 48, 6 columns) and large props (64 x 64, 4 columns).
enum P2P { LAMPLIGHTER_LADDER, TRUNK, PAPERS_BOXES, COAT_RACK_ADRIAN, WALL_SHELVES_BOOKS, WINDOW_SEAT,
		DOORFRAME_PLANK_OPEN, DOORFRAME_OFFICE, CRATE_STACK_S, CRATE_STACK_M, BALE_STACK_M, HANGING_LAMP }
enum P2L { BED_ALCOVE, STOVE_NOOK, CRATE_STACK_L, BALE_STACK_L }
## M14 large quay props (64 x 64, 3 columns).
enum QL { SHOPFRONT_CHANDLER, CARGO_DOORWAY_SABLE, FISH_STALL, DRAY_CART, CHANDLER_DISPLAY, BUILD_SITE }

## Character art (agent V's `*_frames.tres`, set through the `frames` export). Required: a missing file fails the
## build (no fallback).
const FRAMES: Dictionary[StringName, String] = {
	&"quay_guard": "res://actors/enemies/sable_quay_guard_frames.tres",
	&"hold_keeper": "res://actors/enemies/sable_hold_keeper_frames.tres",
	&"factor": "res://actors/npcs/factor_frames.tres",
	&"ida": "res://actors/npcs/ida_frames.tres",
	&"hanne": "res://actors/npcs/hanne_frames.tres",
	&"bram": "res://actors/npcs/bram_frames.tres",
	&"captive_seamstress": "res://actors/npcs/captive_seamstress_frames.tres",
	&"captive_dockhand_a": "res://actors/npcs/captive_dockhand_a_frames.tres",
	&"captive_dockhand_b": "res://actors/npcs/captive_dockhand_b_frames.tres",
	&"captive_sailor": "res://actors/npcs/captive_sailor_frames.tres",
	&"captive_older_man": "res://actors/npcs/captive_older_man_frames.tres",
	# M14 (F5): the new population, recolours (art_source/characters/population_m14/).
	&"sable_lookout": "res://actors/enemies/sable_lookout_frames.tres",  # the warehouse loader's (brown jacket)
	&"sable_crew": "res://actors/enemies/sable_crew_frames.tres",
	&"lamplighter": "res://actors/npcs/lamplighter_frames.tres",
	&"fishwife": "res://actors/npcs/fishwife_frames.tres",
	&"shift_dockhand_a": "res://actors/npcs/shift_dockhand_a_frames.tres",
	&"shift_dockhand_b": "res://actors/npcs/shift_dockhand_b_frames.tres",
}

# --- Content (agent C's ids: docs/quests/slice_world_hooks.md) --------------------------------------------
const DIALOGUE_HQ := "res://content/dialogue/slice_hq.dialogue"
const DIALOGUE_DOCKS := "res://content/dialogue/slice_docks.dialogue"
const DIALOGUE_WAREHOUSE := "res://content/dialogue/slice_warehouse.dialogue"
const CHARACTERS: Array[StringName] = [&"char_adrian", &"char_slice_contact", &"char_slice_hanne", &"char_slice_bram",
		&"char_slice_ida", &"char_slice_factor", &"char_slice_lamplighter", &"char_slice_fishwife", &"char_slice_dockhand"]
const FLAGS: Array[StringName] = [&"flag_slice_active", &"flag_slice_work_pending", &"flag_slice_found_hatch",
		&"flag_slice_keeper_west_down", &"flag_slice_keeper_east_down", &"flag_slice_captives_freed",
		&"flag_slice_ida_told", &"flag_slice_ida_left", &"flag_slice_factor_deceived", &"flag_slice_factor_dead",
		&"flag_slice_dawn_passed", &"flag_slice_tallyman_down", &"flag_slice_loader_down"]
const CONSEQUENCES: Array[StringName] = [&"csq_slice_tally_slip", &"csq_slice_found_hatch",
		&"csq_slice_quay_guard_fought", &"csq_slice_keeper_west_down", &"csq_slice_keeper_east_down",
		&"csq_slice_tallyman_down", &"csq_slice_loader_down"]
const ITEMS: Array[StringName] = [&"item_slice_tally_slip", &"item_slice_casebook_page"]
const RECRUIT := &"recruit_slice_ida"
## (Arrays, not PackedStringArrays: in Godot 4.7.2 a const typed collection of packed arrays built from literals
## is corrupt and crashes when read.)
const DIALOGUE_TITLES: Dictionary[String, Array] = {
	DIALOGUE_HQ: ["contact_packet", "ida_dusk"],
	DIALOGUE_DOCKS: ["hanne", "reunion", "watch_box", "lamplighter", "fishwife", "dockhand_a", "dockhand_b"],
	DIALOGUE_WAREHOUSE: ["hold", "ida", "pay_desk", "factor"],
}

const NPC_HOOK_SCRIPT := "res://world/components/npc_hook.gd"
## M14: the live fire (R7) and the staged exits (R10).
const FIRE_SCRIPT := "res://world/props/fireplace_fire.gd"
const FIRE_LIGHT_SCALE := 2.2
const STORY_EXIT_SCRIPT := "res://world/components/story_exit.gd"
## M14 (E4): agent G's hint area.
const HINT_ZONE_SCRIPT := "res://world/components/hint_zone.gd"
## M14 (agent B3's Senses pieces): a line Adrian's senses add, and a trail only Senses shows.
const SENSES_NOTE_SCRIPT := "res://world/components/senses_note.gd"
const SENSES_TRAIL_SCRIPT := "res://world/components/senses_trail.gd"
## M14 addendum 4 (agent L; H4, H7): light routines, witnessing violence, the Factor's entrance.
const ROUTINE_SCRIPT := "res://world/components/npc_routine.gd"
const WITNESS_SCRIPT := "res://world/components/npc_witness.gd"
const ENTRANCE_SCRIPT := "res://world/components/npc_entrance_trigger.gd"
## The pass-2 tiles that are walls: solid whole (faces, end pieces, north-south caps) or on their lower half (the
## east-west caps: the floor behind shows above their band).
const PASS2_SOLID: Array[int] = [P2.BRICK_CAP_V, P2.BRICK_END_CAP, P2.BRICK_END_FACE, P2.BRICK_END_BASE,
		P2.BRICK_WASH_A, P2.BRICK_WASH_B, P2.BRICK_WASH_BASE, P2.PLANK_FACE, P2.PLANK_FACE_BASE, P2.PLANK_CAP_V,
		P2.PLANK_END_CAP, P2.PLANK_END_FACE, P2.PLANK_END_BASE]
const PASS2_LOWER: Array[int] = [P2.BRICK_CAP_H, P2.PLANK_CAP_H]
const GUARD_SCENE := "res://actors/enemies/guard.tscn"
const BRAWLER_SCENE := "res://actors/enemies/brawler.tscn"
const RECRUIT_REGISTRY := "res://content/roster/recruit_registry.tres"

# --- The HQ's slice pieces (build_demo_hq.gd's room: floor x 16-496, y 48-208) -----------------------------
## The quay door on the back wall beside the board (the packet's last line sends Adrian to the board, and the
## door is beside it); its spawn a step below.
const HQ_QUAY_DOOR := Vector2(328, 48)
## Adrian's desk (feet) between the reading chair and the board, and its points of use at the front: the
## packet and the end note where the packet lay, the notebook beside them.
const HQ_DESK := Vector2(224, 84)
const HQ_PACKET := Vector2(218, 92)
const HQ_NOTEBOOK := Vector2(234, 92)
## Clara's page on the desk top, relative to the desk's feet.
const HQ_PAGE := Vector2(-4, -15)
## Ida by the stove in its nook (build_demo_hq.gd's), as her line says.
const HQ_IDA := Vector2(408, 96)
## M14 addendum 4 (H1): Ida's way out, west below the stove nook and up to the quay door (it opens at the last point).
const HQ_IDA_LEAVE: Array[Vector2] = [Vector2(340, 96), Vector2(328, 80), Vector2(328, 56)]
## M14 (E4): the HQ's hint zones: around the `rest` spawn, in front of the board, around the quay door's spawn.
const HINT_MOVE := Rect2(136, 100, 48, 36)
const HINT_BOARD := Rect2(252, 56, 40, 28)
const HINT_SLEEP := Rect2(308, 60, 40, 32)
## M14 (F8, QA): the stations nobody explained: in front of the roster desk, the chart table (the family reports, through
## its map) and the facility slot (Build). build_demo_hq.gd's points of use, a step in front of each.
const HINT_ROSTER := Rect2(76, 162, 40, 32)
const HINT_REPORTS := Rect2(268, 138, 40, 26)
const HINT_BUILD := Rect2(348, 138, 40, 26)

var _b: Builder
var _docks: RefCounted
var _warehouse: RefCounted
var _atlases: Dictionary[StringName, PropAtlas] = {}
var _characters: Dictionary[StringName, CharacterData] = {}
var _dialogues: Dictionary[String, Resource] = {}
## Frames per FRAMES key, loaded by check_content().
var _frames: Dictionary[StringName, SpriteFrames] = {}
## What is still drawn without its own art, printed after the build.
var _pending_art := PackedStringArray()


func _init(builder: Builder) -> void:
	_b = builder
	_docks = (load(DOCKS_BUILDER) as GDScript).new(builder, self) as RefCounted
	_warehouse = (load(WAREHOUSE_BUILDER) as GDScript).new(builder, self) as RefCounted


## Everything the slice's nodes reference: art, components, characters, dialogue titles, flags, consequences,
## items, the recruit and the enemy scenes. False, with a message per missing item: nothing is written yet.
func check_content() -> bool:
	var missing := PackedStringArray()
	for key: StringName in PROP_ATLASES:
		if not ResourceLoader.exists(PROP_ATLASES[key][0] as String):
			missing.append("the prop atlas %s" % PROP_ATLASES[key][0])
	for path: String in [DOCKS_TILES, INTERIOR_TILES, FACADE_TILES, FIREPLACE_SHEET, PASS2_TILES, SENSES_NOTE_SCRIPT,
			SENSES_TRAIL_SCRIPT, Builder.NPC_SCENE, NPC_HOOK_SCRIPT,
			GUARD_SCENE, BRAWLER_SCENE, FIRE_SCRIPT, STORY_EXIT_SCRIPT, HINT_ZONE_SCRIPT]:
		if not ResourceLoader.exists(path):
			missing.append(path)
	var characters := _registry(CharacterRegistry.PATH, missing) as CharacterRegistry
	if characters != null:
		for id: StringName in CHARACTERS:
			var character: CharacterData = characters.find(id)
			if character == null:
				missing.append("the character %s" % id)
			else:
				_characters[id] = character
	for path: String in DIALOGUE_TITLES:
		var dialogue: Resource = load(path) if ResourceLoader.exists(path) else null
		if dialogue == null:
			missing.append("the dialogue %s" % path)
			continue
		_dialogues[path] = dialogue
		var cues: Variant = dialogue.get(&"cues")  # the addon's titles (DialogueResource.cues)
		for title: String in DIALOGUE_TITLES[path]:
			if not cues is Dictionary or not (cues as Dictionary).has(title):
				missing.append("the title '%s' in %s" % [title, path])
	_check_ids(_registry(IdRegistry.FLAGS_PATH, missing), FLAGS, "flag", missing)
	_check_ids(_registry(ConsequenceRegistry.PATH, missing), CONSEQUENCES, "consequence", missing)
	_check_ids(_registry(ItemRegistry.PATH, missing), ITEMS, "item", missing)
	var recruits: Resource = _registry(RECRUIT_REGISTRY, missing)
	if recruits != null and not recruits.call(&"has", RECRUIT):
		missing.append("the recruit %s" % RECRUIT)
	for key: StringName in FRAMES:
		var frames: SpriteFrames = load(FRAMES[key]) as SpriteFrames if ResourceLoader.exists(FRAMES[key]) else null
		if frames == null:
			missing.append("the sprite frames %s" % FRAMES[key])
		else:
			_frames[key] = frames
	for item: String in missing:
		printerr("BUILD_DEMO: missing M13 slice content: ", item)
	return missing.is_empty()


## The PropAtlas resources and the two slice TileSets. Run before any location (the HQ uses the interior set).
func build_resources() -> void:
	for key: StringName in PROP_ATLASES:
		var entry: Array = PROP_ATLASES[key]
		var atlas := PropAtlas.new()
		atlas.texture = load(entry[0] as String) as Texture2D
		atlas.cell = entry[1]
		atlas.columns = entry[2]
		var glowing: Array[int] = []
		glowing.assign(entry[3])
		atlas.emissive = glowing
		var path: String = PROP_ATLAS_DIR + "slice_%s_atlas.tres" % key
		_b._save(atlas, path)
		_atlases[key] = atlas if _b.dry_run else ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as PropAtlas
	var street_walls: Array[int] = [Builder.S.MASONRY_A, Builder.S.MASONRY_B, Builder.S.MASONRY_TOP,
			Builder.S.MASONRY_BASE, Builder.S.BRICK_A, Builder.S.BRICK_B, Builder.S.ROOF_A, Builder.S.ROOF_B,
			Builder.S.WATER_A]
	# The docks: the street set as street.tres, plus the slice docks tiles. Water and walls are solid; the quay's
	# lower edges (ladder, steps, pier ends) are walkable on their top half, like canal_edge; the iron railing
	# (the gate yard's fence and the quay rail) is solid.
	var docks: TileSet = _b._tile_set(load(STREET_TILES) as Texture2D, 17, Builder.S.WATER_A, street_walls,
			[Builder.S.CANAL_EDGE])
	_add_source(docks, SRC_SLICE, load(DOCKS_TILES) as Texture2D, Builder.ATLAS_COLUMNS, DT.size(),
			[DT.WATER_LAMP_A], [DT.WATER_LAMP_A, DT.HATCH_TOP, DT.HATCH_BOTTOM, DT.CARGO_TL, DT.CARGO_TR, DT.CARGO_BL,
			DT.CARGO_BR, DT.BRICK_CORNICE, DT.BRICK_PLINTH, DT.RAILING, DT.EDGE_W, DT.EDGE_E, DT.CORNER_SW,
			DT.CORNER_SE], [DT.LADDER, DT.STEPS, DT.PIER_END_L, DT.PIER_END, DT.PIER_END_R])
	# M14: the facade kit. Walls rows are never walked on (the plinth stops the feet), but the plinths are solid like
	# the M3 masonry base; the steps and the cellar flap are walkable ground.
	_add_source(docks, SRC_FACADE, load(FACADE_TILES) as Texture2D, Builder.ATLAS_COLUMNS, FT.size(), [],
			[FT.RENDER_PLINTH, FT.BOARDS_PLINTH], [])
	# M14 pass 2: the road's setts, puddles and clutter (all walkable; the puddle shimmers on two frames).
	_add_source(docks, SRC_PASS2, load(PASS2_TILES) as Texture2D, Builder.ATLAS_COLUMNS, P2.size(),
			[P2.PUDDLE_LAMP_A], [], [])
	_b._save(docks, DOCKS_TILE_SET)
	# The interiors: the M3 interior set as interior.tres, the slice floors and warm wallpaper, and the M3 brick.
	var interior: TileSet = _b._tile_set(load(INTERIOR_M3_TILES) as Texture2D, 11, -1,
			[Builder.I.WALLPAPER, Builder.I.WAINSCOT, Builder.I.WALL_CAP], [])
	_add_source(interior, SRC_SLICE, load(INTERIOR_TILES) as Texture2D, INTERIOR_COLUMNS, IT.size(), [],
			[IT.WALLPAPER_WARM], [])
	# M14 pass 2: the stone coping (MASONRY_TOP) is solid too: it tops the interior partitions.
	_add_source(interior, SRC_BRICK, load(STREET_TILES) as Texture2D, Builder.ATLAS_COLUMNS, Builder.S.BRICK_B + 1,
			[], [Builder.S.BRICK_A, Builder.S.BRICK_B, Builder.S.MASONRY_BASE, Builder.S.MASONRY_TOP], [])
	# M14 pass 2: the partitions (solid as their art: faces whole, east-west caps on their lower half) and floor marks.
	_add_source(interior, SRC_PASS2, load(PASS2_TILES) as Texture2D, Builder.ATLAS_COLUMNS, P2.size(),
			[P2.PUDDLE_LAMP_A], PASS2_SOLID, PASS2_LOWER)
	_b._save(interior, INTERIOR_TILE_SET)


func docks() -> Location:
	var location: Location = _docks.call(&"docks") as Location
	apply_layers(DOCKS, location)
	return location


func warehouse() -> Location:
	var location: Location = _warehouse.call(&"warehouse") as Location
	apply_layers(WAREHOUSE, location)
	return location


## M14 §4G: each agent's content goes in its own layer script, so the location builders stay unshared. A layer is a
## RefCounted made with (builder, slice) whose apply(location_id, location) adds nodes through this file's helpers;
## location is null for the HQ (the builder's current location). A missing layer is skipped.
const LAYERS: Array[String] = [
	"res://tools/world/layers/investigation_layer.gd",  # agent 4: leads' clues, night events, patrols
	"res://tools/world/layers/city_layer.gd",  # agent 5: contacts, the safehouse, city reactions
	"res://tools/world/layers/hq_people_layer.gd",  # agent 3: talking with the roster at the HQ
]


func apply_layers(location_id: StringName, location: Location) -> void:
	for path: String in LAYERS:
		if ResourceLoader.exists(path):
			(load(path) as GDScript).new(_b, self).call(&"apply", location_id, location)


## Prints what is still drawn as greybox (no art yet), once, after the build.
func report_pending_art() -> void:
	for item: String in _pending_art:
		print("BUILD_DEMO NOTE (M13 art pending): ", item)


# --- The HQ's slice pieces --------------------------------------------------------------------------------

## Called from build_demo_hq.gd's hq(): the quay door, Adrian's desk with its hooks, and Ida by the stove.
func add_hq_pieces() -> void:
	var active: Array[ConditionData] = [flag(&"flag_slice_active")]
	var door_prop: Prop = _b._prop(Builder.P.DOOR, HQ_QUAY_DOOR, "QuayDoor")
	presence(door_prop, active)
	_b._door(HQ_QUAY_DOOR, DOCKS, &"from_hq", "DoorToQuay")
	var quay_door: Node = _b._exits.get_node(^"DoorToQuay")
	presence(quay_door, active)
	door_visual(quay_door, door_prop)  # M14 addendum 4 (H1): it opens for whoever walks out through it
	_b._spawn("from_quay", HQ_QUAY_DOOR + Vector2(0, 28), Vector2i.DOWN)
	var desk: Prop = prop(&"warehouse", WP.CLERK_DESK, HQ_DESK, "AdrianDesk", Rect2i(-12, -6, 24, 6))
	prop(&"hq", HP.BOOKS_PILE, Vector2(16, -14), "Books", Rect2i(), desk)
	var packet := hook(HQ_PACKET, &"char_slice_contact", DIALOGUE_HQ, "contact_packet", Texts.PACKET_VERB,
			"ContactPacket")
	# M14 (E7): the end note takes the packet's place after the dawn. M13 left both there at the same point, and the
	# targeting tie-break always picked the packet: "Read" replayed the letter and the end note could never be read.
	# The letter stays readable in the journal's Notes.
	presence(packet, [flag(&"flag_slice_active"), flag(&"flag_slice_dawn_passed", true)])
	read_again(packet, &"item_slice_contact_note")
	# M14 (E3, E7): reading the notebook keeps it in the journal's Notes; the desk then offers "Read again".
	var notebook := inspect(HQ_NOTEBOOK, Vector2(12, 8), "Notebook", PackedStringArray(Texts.NOTEBOOK_LINES),
			Texts.NOTEBOOK_VERB, &"csq_slice_notebook_read")
	presence(notebook, active)
	read_again(notebook, &"item_slice_notebook")
	var end_note := inspect(HQ_PACKET, Vector2(12, 8), "EndNote", PackedStringArray(Texts.END_NOTE_LINES),
			Texts.END_NOTE_VERB)
	presence(end_note, [flag(&"flag_slice_dawn_passed")])
	# Clara's page beside it: a prop on the desk top (a child of the desk, so it draws over it). No Inspectable of
	# its own: the notebook and the note already share the desk's front, and the page is in the journal.
	var page: Prop = _b._prop(Builder.P.CLUE_LETTER, HQ_PAGE, "ClarasPage", desk)
	presence(page, [flag(&"flag_slice_dawn_passed"), held(&"item_slice_casebook_page")])
	var ida := npc(&"char_slice_ida", DIALOGUE_HQ, "ida_dusk", HQ_IDA, &"ida", Vector2.DOWN, "Ida")
	# M14 addendum 4 (H1): she stays by the stove; should her state change while Adrian is in the room, she walks out
	# by the quay door instead of vanishing.
	presence_on_foot(ida, [recruit_in([&"candidate", &"recruited", &"active"])], HQ_IDA_LEAVE, [], quay_door)
	# M14 (E4): the HQ's hint zones (agent C's points).
	hint_zone(HINT_MOVE, &"hint_move", "HintMove")
	hint_zone(HINT_BOARD, &"hint_board", "HintBoard")
	hint_zone(HINT_SLEEP, &"hint_sleep", "HintSleep")
	hint_zone(HINT_ROSTER, &"hint_roster", "HintRoster")
	hint_zone(HINT_REPORTS, &"hint_reports", "HintReports")
	hint_zone(HINT_BUILD, &"hint_build", "HintBuild")


## M14 (E7): `node` says "Read again" once `item` (the document it gives) is held.
func read_again(node: Node, item: StringName) -> void:
	node.set(&"used_verb", Texts.READ_AGAIN_VERB)
	var held_it: Array[ConditionData] = [held(item)]
	node.set(&"used_when", held_it)


# --- Shared building blocks (used by the docks and warehouse builders) -------------------------------------

## A slice prop from the atlas `atlas_key`, feet at `feet`, solid over `footprint` (empty: not solid). Under
## Sorted, or `parent` (FloorProps for flat or wall-mounted props).
func prop(atlas_key: StringName, index: int, feet: Vector2, node_name: String, footprint: Rect2i = Rect2i(),
		parent: Node = null) -> Prop:
	var made := _b._prop_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Prop
	made.atlas = _atlases[atlas_key]
	made.index = index
	made.footprint = footprint
	made.position = feet
	_b._add(parent if parent != null else _b._sorted, made, node_name)
	return made


## An NpcHook (an object conversation, or a person's) whose origin is its point of use, under Sorted or `parent`.
func hook(pos: Vector2, character_id: StringName, dialogue_path: String, start: String, verb: String,
		node_name: String, parent: Node = null) -> Area2D:
	var made := _b._component(NPC_HOOK_SCRIPT)
	made.set(&"verb", verb)
	made.set(&"character_id", character_id)
	made.set(&"dialogue", _dialogues[dialogue_path])
	made.set(&"dialogue_start", start)
	made.position = pos
	made.collision_layer = Builder.INTERACT_LAYER
	made.collision_mask = 0
	_b._add(parent if parent != null else _b._sorted, made, node_name)
	_b._shape(made, Rect2(-8.0, -5.0, 16.0, 10.0))
	return made


## An Inspectable (build_demo.gd's) with its verb and, optionally, a consequence.
func inspect(pos: Vector2, size: Vector2, node_name: String, lines: PackedStringArray, verb: String,
		consequence: StringName = &"", parent: Node = null) -> Area2D:
	var made := _b._inspect(pos, size, node_name, lines, parent)
	made.set(&"verb", verb)
	if consequence != &"":
		made.set(&"consequence", consequence)
	return made


## A named NPC (npc.tscn) under Sorted, with its art when the frames exist.
func npc(character_id: StringName, dialogue_path: String, start: String, feet: Vector2, frames_key: StringName,
		facing: Vector2, node_name: String) -> Node2D:
	var made := _b._instance(Builder.NPC_SCENE) as Node2D
	made.set(&"character", _characters[character_id])
	made.set(&"dialogue", _dialogues[dialogue_path])
	made.set(&"dialogue_start", start)
	made.position = feet
	_b._add(_b._sorted, made, node_name)
	set_frames(made, frames_key)
	set_checked(made, &"start_facing", facing)
	return made


## A non-talking figure (the hold's captives): its frames' idle animation facing down, feet at `feet` (the frames
## are 32 x 32 with the feet on the bottom row, as Adrian's).
func figure(feet: Vector2, frames_key: StringName, node_name: String, parent: Node) -> Node2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = _frames[frames_key]
	sprite.animation = &"idle_down"
	sprite.autoplay = "idle_down"
	sprite.offset = Vector2(0, -16)
	sprite.position = feet
	_b._add(parent, sprite, node_name)
	return sprite


## An enemy (build_demo_combat.gd's `_enemy`) with the slice's consequences and its art when the frames exist.
func enemy(scene_path: String, feet: Vector2, node_name: String, feed: StringName, defeat: StringName,
		frames_key: StringName) -> Node2D:
	var made := _b._combat.call(&"_enemy", scene_path, feet, node_name) as Node2D
	if made == null:
		_b._fail("%s could not be placed" % scene_path)
		return null
	set_checked(made, &"feed_consequence", feed)
	set_checked(made, &"defeat_consequence", defeat)
	set_frames(made, frames_key)
	return made


func set_checked(node: Node, property: StringName, value: Variant) -> void:
	_b._combat.call(&"_set_checked", node, property, value)


## Sets `frames` (agent V's export).
func set_frames(node: Node, frames_key: StringName) -> void:
	set_checked(node, &"frames", _frames[frames_key])


## M14 (R7): a live fire (world/props/fireplace_fire.gd) at a fireplace's feet, under Sorted after the fireplace
## prop, with its `FireLight`: the lamp colour, larger than a candle's, its energy driven by the flames.
func fire(feet: Vector2, node_name: String) -> Node2D:
	var made := Node2D.new()
	made.set_script(load(FIRE_SCRIPT))
	made.set(&"sheet", load(FIREPLACE_SHEET) as Texture2D)
	made.position = feet
	_b._add(_b._sorted, made, node_name)
	var light := PointLight2D.new()
	light.color = Builder.LAMP_COLOUR
	light.energy = 1.5
	light.texture = load(Builder.LIGHTING + "light_radial.tres") as Texture2D
	light.texture_scale = FIRE_LIGHT_SCALE
	light.position = Vector2(0, -18)
	_b._add(made, light, "FireLight")
	return made


## M14 (R10): a StoryExit child on `parent` (world/components/story_exit.gd): present while `flag` is unset; set during
## the visit, the exit is staged (`mode` 0 WALK along `path`, 1 FADE). By number: a `-s` script can't name the class.
func story_exit(parent: Node, flag_id: StringName, mode: int, path: PackedVector2Array, node_name: String) -> Node:
	var made := Node.new()
	made.set_script(load(STORY_EXIT_SCRIPT))
	var conditions: Array[ConditionData] = [flag(flag_id, true)]
	made.set(&"conditions", conditions)
	made.set(&"mode", mode)
	made.set(&"walk_path", path)
	_b._add(parent, made, node_name)
	return made


## M14 (agent B3, agent C): a SensesNote child on each target named in Texts.SENSES_NOTES for `location`, in the
## table's order (the first whose conditions hold is shown). A target that isn't in the location fails the build.
func place_senses_notes(location: Location) -> void:
	for entry: Dictionary in Texts.SENSES_NOTES:
		if StringName(entry["location"]) != location.location_id:
			continue
		var target: Node = location.find_child(String(entry["target"]), true, false)
		if target == null:
			_b._fail("%s: no node '%s' for a Senses note" % [location.location_id, entry["target"]])
			continue
		var note := Node.new()
		note.set_script(load(SENSES_NOTE_SCRIPT))
		note.set(&"senses_note", entry["text"])
		var conditions: Array[ConditionData] = []
		for spec: Array in entry["conditions"]:
			var condition := ConditionData.new()
			condition.type = ConditionData.Type[String(spec[0])] as ConditionData.Type
			condition.subject = StringName(spec[1])
			condition.negate = bool(spec[2])
			if spec.size() > 3:
				var values: Array[StringName] = []
				for value: Variant in spec[3]:
					values.append(StringName(value))
				condition.values = values
			conditions.append(condition)
		note.set(&"conditions", conditions)
		_b._add(target, note, "SensesNote")


## M14 (agent B3): a SensesTrail under `parent` along `points` (the parent's space), DRAG (1) or DROPS (0), present
## while `conditions` hold.
func senses_trail(parent: Node, points: PackedVector2Array, style: int, conditions: Array[ConditionData],
		node_name: String) -> Node2D:
	var made := Node2D.new()
	made.set_script(load(SENSES_TRAIL_SCRIPT))
	made.set(&"points", points)
	made.set(&"style", style)
	_b._add(parent, made, node_name)
	if not conditions.is_empty():
		presence(made, conditions)
	return made


## M14 (agent B3): the key rim (gold, `SensesRim.Kind.KEY`) on `node`: a SensesHighlight child, or its existing one.
func key_rim(node: Node) -> void:
	var existing: Node = null
	for child: Node in node.get_children():
		if child.get_script() != null and (String(child.get_script().resource_path).ends_with("senses_highlight.gd")
				or String(child.get_script().resource_path).ends_with("senses_reveal.gd")):
			existing = child
	if existing == null:
		existing = Node.new()
		existing.set_script(load(Builder.SENSES_HIGHLIGHT_SCRIPT))
		_b._add(node, existing, "SensesHighlight")
	existing.set(&"kind", 1)  # SensesRim.Kind.KEY (by number: a `-s` script can't name the class)


## A pass-2 tile (source SRC_PASS2).
func pass2_tile(layer: TileMapLayer, cell: Vector2i, index: int, flags: int = 0) -> void:
	tile(layer, cell, index, Builder.ATLAS_COLUMNS, SRC_PASS2, flags)


## A loaded dialogue file (check_content loaded every one the slice uses).
func dialogue_resource(path: String) -> Resource:
	return _dialogues[path]


## M14 (E4): a HintZone (agent G's component) over `rect` (location coordinates) sending `hint_id`, under Exits beside
## the other trigger areas.
func hint_zone(rect: Rect2, hint_id: StringName, node_name: String) -> Area2D:
	var made := _b._component(HINT_ZONE_SCRIPT)
	made.set(&"hint_id", hint_id)
	made.position = rect.get_center()
	made.collision_layer = Builder.TRIGGER_LAYER
	made.collision_mask = Builder.PLAYER_LAYER
	_b._add(_b._exits, made, node_name)
	_b._shape(made, Rect2(-rect.size / 2.0, rect.size))
	return made


## A PresenceCondition child on `parent` with `conditions` (all must hold).
func presence(parent: Node, conditions: Array[ConditionData]) -> void:
	var made := Node.new()
	made.set_script(load(Builder.PRESENCE_SCRIPT))
	made.set(&"conditions", conditions)
	_b._add(parent, made, "PresenceCondition")


## M14 addendum 4 (H1): a PresenceCondition on `npc` that, when the story moves it during the visit, walks it out along
## `leave` to `door` (a Door, opened through its visual, or a bare door prop) and, with `arrive`, in from there.
func presence_on_foot(npc: Node, conditions: Array[ConditionData], leave: Array[Vector2], arrive: Array[Vector2],
		door: Node) -> Node:
	var made := Node.new()
	made.set_script(load(Builder.PRESENCE_SCRIPT))
	made.set(&"conditions", conditions)
	made.set(&"leave_path", PackedVector2Array(leave))
	made.set(&"arrive_path", PackedVector2Array(arrive))
	_b._add(npc, made, "PresenceCondition")
	if door != null:
		made.set(&"exit_door", made.get_path_to(door))
	return made


## H1: the Door `door` shows `prop` open while a character passes through it.
func door_visual(door: Node, prop: Node) -> void:
	set_checked(door, &"visual", door.get_path_to(prop))


## H4: a light routine (NpcRoutine) on `npc`: stops (location coordinates), seconds at each, the facing at each, and
## the stops where it gestures.
func routine(npc: Node, stops: Array[Vector2], waits: Array[float], facings: Array[Vector2], gestures: Array[int]) -> Node:
	var made := Node.new()
	made.set_script(load(ROUTINE_SCRIPT))
	made.set(&"stops", PackedVector2Array(stops))
	made.set(&"waits", PackedFloat32Array(waits))
	made.set(&"facings", PackedVector2Array(facings))
	made.set(&"gestures", PackedInt32Array(gestures))
	_b._add(npc, made, "NpcRoutine")
	return made


## H4: what `npc` perceives of violence (NpcWitness); `see_through` are bodies its sight passes (bars).
func witness(npc: Node, see_through: Array[Node] = []) -> Node:
	var made := Node.new()
	made.set_script(load(WITNESS_SCRIPT))
	_b._add(npc, made, "NpcWitness")
	var paths: Array[NodePath] = []
	for body: Node in see_through:
		paths.append(made.get_path_to(body))
	made.set(&"see_through", paths)
	return made


## H7: an entrance scene (NpcEntranceTrigger) over `rect` (location coordinates) for `npc`, opening `title` in
## `dialogue_path` once per story state (`done_flag`), while `conditions` hold. Placed only once the title exists (agent
## N writes it): until then the build says so and places nothing, and running the builder again wires it.
func entrance(npc: Node, rect: Rect2, dialogue_path: String, title: String, done_flag: StringName,
		conditions: Array[ConditionData], node_name: String) -> Area2D:
	var dialogue: Resource = _dialogues[dialogue_path]
	var cues: Variant = dialogue.get(&"cues")
	if not cues is Dictionary or not (cues as Dictionary).has(title):
		print("BUILD_DEMO NOTE (M14 H7): no title '%s' in %s yet: %s is not placed. Run the builder again once it exists."
				% [title, dialogue_path, node_name])
		return null
	var made := _b._component(ENTRANCE_SCRIPT)
	made.set(&"dialogue", dialogue)
	made.set(&"title", title)
	made.set(&"done_flag", done_flag)
	made.set(&"conditions", conditions)
	made.position = rect.get_center()
	made.collision_layer = Builder.TRIGGER_LAYER
	made.collision_mask = Builder.PLAYER_LAYER
	_b._add(_b._exits, made, node_name)
	_b._shape(made, Rect2(-rect.size / 2.0, rect.size))
	made.set(&"npc_path", made.get_path_to(npc))
	return made


func flag(id: StringName, negate: bool = false) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = id
	condition.negate = negate
	return condition


func held(item: StringName, negate: bool = false) -> ConditionData:
	var condition := flag(item, negate)
	condition.type = ConditionData.Type.ITEM_HELD
	return condition


func recruit_in(states: Array[StringName]) -> ConditionData:
	var condition := flag(RECRUIT)
	condition.type = ConditionData.Type.RECRUIT_STATE_IN
	condition.values = states
	return condition


## A filled whole-pixel rectangle in `colour` under `parent`.
func polygon(rect: Rect2, colour: Color, parent: Node, node_name: String) -> Polygon2D:
	var made := Polygon2D.new()
	made.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	made.color = colour
	_b._add(parent, made, node_name)
	return made


## A solid StaticBody2D on `world` over `rects`, under Walls (invisible: the props drawn there are its look).
func blocker(rects: Array[Rect2], node_name: String) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = Builder.WORLD_LAYER
	body.collision_mask = 0
	_b._add(_b._walls, body, node_name)
	for rect: Rect2 in rects:
		_b._shape(body, rect)


## A slice tile (source SRC_SLICE) in `layer`; `columns` is the atlas's.
func tile(layer: TileMapLayer, cell: Vector2i, index: int, columns: int = Builder.ATLAS_COLUMNS,
		source: int = SRC_SLICE, flags: int = 0) -> void:
	layer.set_cell(cell, source, Vector2i(index % columns, floori(index / float(columns))), flags)


## Night 1 around a room, excluded from every light, as in the study and the HQ.
func void_around(location: Location, room: Rect2i) -> void:
	var outer := Rect2(room.grow(480))
	var made := polygon(outer, Builder.NIGHT_1, location, "Void")
	made.light_mask = 0
	location.move_child(made, 1)  # after the CanvasModulate, before the ground


# --- Internals --------------------------------------------------------------------------------------------

## Adds `texture` as `source_id`: `count` tiles in `columns`; each index in `animated` plays with the next tile as
## its second frame (0.7 s each, as the M4 water); `solid` blocks the whole tile, `lower` its lower half.
func _add_source(tile_set: TileSet, source_id: int, texture: Texture2D, columns: int, count: int,
		animated: Array[int], solid: Array[int], lower: Array[int]) -> void:
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(Builder.TILE, Builder.TILE)
	tile_set.add_source(source, source_id)
	for i: int in count:
		if i - 1 in animated:
			continue  # the second frame of an animated tile
		var coords := Vector2i(i % columns, floori(i / float(columns)))
		source.create_tile(coords)
		if i in animated:
			source.set_tile_animation_frames_count(coords, 2)
			source.set_tile_animation_frame_duration(coords, 0, 0.7)
			source.set_tile_animation_frame_duration(coords, 1, 0.7)
		var data: TileData = source.get_tile_data(coords, 0)
		if i in solid:
			_b._collide(data, Rect2(-8.0, -8.0, 16.0, 16.0))
		elif i in lower:
			_b._collide(data, Rect2(-8.0, 1.0, 16.0, 7.0))


func _registry(path: String, missing: PackedStringArray) -> Resource:
	var registry: Resource = load(path) if ResourceLoader.exists(path) else null
	if registry == null:
		missing.append("the registry %s" % path)
	return registry


func _check_ids(registry: Resource, ids: Array[StringName], kind: String, missing: PackedStringArray) -> void:
	if registry == null:
		return
	for id: StringName in ids:
		if not registry.call(&"has", id):
			missing.append("the %s %s in %s" % [kind, id, registry.resource_path])

