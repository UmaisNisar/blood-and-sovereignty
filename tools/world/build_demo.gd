extends SceneTree
## Builds the M4 demo environment from the approved M3 atlases: the two TileSets, the lighting presets,
## the reusable prop scene, the three demo locations and the location registry. Layouts live here as data,
## because a tile layout cannot be reviewed inside a .tscn.
##
## Run: godot --headless --path . -s res://tools/world/build_demo.gd
## It OVERWRITES every file listed in OUTPUTS. Once a scene is edited by hand in the editor, the scene is
## the source of truth: change this file to match before running it again, or stop using it.
## Atlas indexes: art_source/environment/*.txt. Lighting values: Art Bible §11.2.
## M5: the yard also gets the two greybox demo NPCs and the study letter a consequence (M5 plan §3). Their
## dialogue and characters are content files; the script stops before writing anything when they are
## missing.
## M6: the study gets a save point at the reading chair, with its own spawn `rest`, and the registry gets the
## player-facing location names (M6 plan D6, D9).
## M7: the clues of the greybox quest quest_demo_broken_seal (docs/quests/quest_demo_broken_seal.md, M7 plan
## D7, D10): the letter and the street notebook give evidence items and get the Senses rim (SensesHighlight);
## a torn page by the study desk exists only under Enhanced Senses (SensesReveal). The script stops before
## writing anything when those components or the clues' consequences are missing.
## M8: the greybox arena and corridor, and the yard's doors to them, come from build_demo_combat.gd (M8 plan
## D16). An output whose text is unchanged apart from the random per-node `unique_id`s keeps its old bytes, so
## a run changes only what it really changes (the M4 street and study stay byte-identical).
## M9: the greybox HQ and the yard's door to it come from build_demo_hq.gd (M9 plan D14). The script stops
## before writing anything when the HQ's components or its facility are missing.
## M13: the vertical slice's places, loc_slice_docks and loc_slice_warehouse, the slice's TileSets and prop atlases,
## and the HQ's slice pieces come from build_slice.gd (M13 plan H3, H4); the HQ is re-skinned and gated in
## build_demo_hq.gd. The script stops before writing anything when the slice's content (agent C's ids,
## docs/quests/slice_world_hooks.md) or art is missing.
## M14 (lead's pass 2, item 4): **all or nothing.** Any error reported while it builds (a script error in a layout, a
## push_error, a missing resource; caught by a Logger) fails the build: every file it wrote is put back as it was and
## every file it created is removed, and it prints BUILD_DEMO FAILED and exits 1. (M14 found the old builder printing
## OK after a script error had cut a location short, and saving the half-built scene.)
## Options (after `--`):
## - `--dry-run` builds everything in memory and writes nothing;
## - `--out-root=<absolute dir>` writes every output under that folder instead of the project (`res://a/b.tscn` goes to
##   `<dir>/a/b.tscn`); scenes still reference the project's resources. For tests: a real build, rolled back, without
##   touching the project's files;
## - `--fault=<stage>` (only with `--dry-run` or `--out-root`, for tests/m14/world_builder_guard_test.gd) causes a
##   deliberate error at that stage (`resources`, `hq`, `docks`, `warehouse`) to prove the guard.
## Writes are not staged: a build killed from outside (no chance to roll back) can leave some outputs new and some old.
## Staging was judged not cheap here: the builder loads some of its own outputs back while it builds (the prop scene,
## the atlases), and the scenes reference them by their final paths. Rerun the builder after a killed build.

const TILE := 16
const ATLAS_COLUMNS := 8
const WORLD_LAYER := 1  # physics layer 1, `world`
const INTERACT_LAYER := 1 << 6  # layer 7, `interact`
const TRIGGER_LAYER := 1 << 7  # layer 8, `trigger`
const PLAYER_LAYER := 1 << 1  # layer 2, `player`

const LIGHTING := "res://world/lighting/"
## Loaded at run time, not referenced by class name: these scripts use autoloads, which a `-s` script
## does not see while it is being compiled.
const DOOR_SCRIPT := "res://world/components/door.gd"
const EXIT_SCRIPT := "res://world/components/exit.gd"
const INSPECTABLE_SCRIPT := "res://world/components/inspectable.gd"
const PRESENCE_SCRIPT := "res://world/components/presence_condition.gd"
const SAVE_POINT_SCRIPT := "res://world/components/save_point.gd"
## M7 (A4's components): a clue's crimson rim under Senses, and a clue that exists only under Senses.
const SENSES_HIGHLIGHT_SCRIPT := "res://world/components/senses_highlight.gd"
const SENSES_REVEAL_SCRIPT := "res://world/components/senses_reveal.gd"
## M8: the combat locations' layouts and enemies.
const COMBAT_BUILDER := "res://tools/world/build_demo_combat.gd"
## M9: the HQ's layout and stations.
const HQ_BUILDER := "res://tools/world/build_demo_hq.gd"
## M13: the slice's places and the HQ's slice pieces.
const SLICE_BUILDER := "res://tools/world/build_slice.gd"
## M14: the slice's player-facing strings (agent C's file).
const SliceTexts := preload("res://tools/world/slice_texts.gd")
const SLICE_SCENES: Dictionary[StringName, String] = {
	&"loc_slice_docks": "res://world/locations/slice/docks.tscn",
	&"loc_slice_warehouse": "res://world/locations/slice/warehouse.tscn",
}
const NPC_SCENE := "res://actors/npcs/npc.tscn"
## The demo yard's conversation file, with a start title per NPC (M5 plan §3). One constant, so a switch
## to another format only changes this path.
const DEMO_DIALOGUE := "res://content/dialogue/demo_yard.dialogue"
const LAMPLIGHTER := &"char_demo_lamplighter"
const FERRYMAN := &"char_demo_ferryman"
## The Ferryman stands in the yard only once the Lamplighter has sent for him.
const FERRYMAN_FLAG := &"flag_demo_ferryman_called"
## Reading the study letter records the discovery (M5 plan D14).
const LETTER_CONSEQUENCE := &"csq_demo_read_letter"
## M7: the quest's other two clues give their evidence items (inspections only give items, so finding a clue
## early, or again, is always safe).
const NOTEBOOK_CONSEQUENCE := &"csq_demo_found_notebook"
const PAGE_CONSEQUENCE := &"csq_demo_found_page"
## Where the Senses-only page lies: on open boards left of the desk, out of the desk inspect's reach (26 px).
const PAGE_FEET := Vector2(206, 121)
## Location ids and their player-facing names (M6 plan D9: save slots name their place).
const LOCATION_NAMES: Dictionary[StringName, String] = {
	&"loc_demo_street": "Street",
	&"loc_demo_study": "Study",
	&"loc_demo_yard": "Yard",
	&"loc_demo_arena": "Arena",
	&"loc_demo_corridor": "Corridor",
	&"loc_demo_hq": "HQ",
	&"loc_slice_docks": SliceTexts.DOCKS_NAME,
	&"loc_slice_warehouse": SliceTexts.WAREHOUSE_NAME,
}
const DEMO := "res://world/locations/demo/"
const OUTPUTS: Array[String] = [
	"res://world/tilesets/street.tres", "res://world/tilesets/interior.tres", "res://world/props/prop.tscn",
	"res://world/lighting/light_radial.tres", "res://world/lighting/*.tscn", "res://world/locations/demo/*.tscn",
	"res://content/locations/location_registry.tres",
	"res://world/tilesets/slice_*.tres", "res://world/props/slice_*_atlas.tres", "res://world/locations/slice/*.tscn",
]

## Street atlas (17 tiles).
enum S { COBBLE_A, COBBLE_B, COBBLE_C, FLAG_A, FLAG_B, KERB, MASONRY_A, MASONRY_B, MASONRY_TOP, MASONRY_BASE,
		BRICK_A, BRICK_B, ROOF_A, ROOF_B, WATER_A, WATER_B, CANAL_EDGE }
## Interior atlas (11 tiles).
enum I { BOARDS_A, BOARDS_B, WALLPAPER, WAINSCOT, WALL_CAP, RUG_TL, RUG_T, RUG_C, RUG_L, RUG_TR, RUG_R }
## Prop atlas (13 props), the order of Prop.index.
enum P { LAMP_POST, CRATE, BARREL, DOOR, WINDOW_LIT, WINDOW_DARK, WINDOW_RAIN, BOOKSHELF, DESK, CANDELABRA,
		CHAIR, CLUE_LETTER, CLUE_NOTEBOOK }
## Props that lie flat on the floor: they go in FloorProps, under every actor, instead of y-sorting with
## them (QA M4: a y-sorted notebook drew over Adrian's boots as he passed).
const FLAT_PROPS: Array[int] = [P.CLUE_LETTER, P.CLUE_NOTEBOOK]

const NIGHT_1 := Color("#0B0E1A")
const LAMP_COLOUR := Color("#FFB050")
const MOON_COLOUR := Color("#8397B8")

# --- Street: 60 x 28 tiles (960 x 448 px), larger than the 640 x 360 view both ways -------------------
const STREET_ROWS: Array[String] = [
	"roof", "roof", "cornice", "wall", "wall", "wall", "wall", "plinth",  # building fronts, y 0-128
	"flag", "flag", "flag", "kerb",  # pavement, y 128-192
	"cobble", "cobble", "cobble", "cobble", "cobble", "cobble", "cobble",  # road, y 192-304
	"flag", "flag", "flag", "canal_edge",  # quay and coping, y 304-368
	"water", "water", "water", "water", "water",
]
## Building fronts: x = first column, y = end column (exclusive), z = 0 masonry, 1 brick.
const STREET_BUILDINGS: Array[Vector3i] = [
	Vector3i(0, 10, 0), Vector3i(10, 22, 1), Vector3i(22, 34, 0), Vector3i(34, 44, 1), Vector3i(44, 54, 0),
	Vector3i(54, 60, 1),
]
## Windows: x, then upper and lower storey (0 none, 1 dark, 2 lit). The study door stands below x 456.
const STREET_WINDOWS: Array[Vector3i] = [
	Vector3i(40, 1, 2), Vector3i(120, 1, 1), Vector3i(200, 2, 1), Vector3i(256, 1, 1), Vector3i(312, 1, 2),
	Vector3i(392, 1, 2), Vector3i(456, 2, 0), Vector3i(520, 1, 1), Vector3i(584, 1, 1), Vector3i(664, 2, 1),
	Vector3i(744, 1, 2), Vector3i(824, 1, 1), Vector3i(912, 1, 1),
]

# --- Yard: 40 x 23 tiles (640 x 368 px): a canal landing behind the street, one screen ----------------
## Columns 0-31: a brick back wall, a cobbled yard and the quay. Columns 32-39: a warehouse that juts
## forward to the quay, leaving a strip of flagstones along its front.
const YARD_ROWS_WEST: Array[String] = [
	"roof", "roof", "cornice", "wall", "wall", "wall", "plinth", "flag", "flag",
	"cobble", "cobble", "cobble", "cobble", "cobble", "flag", "canal_edge",
	"water", "water", "water", "water", "water", "water", "water",
]
const YARD_ROWS_EAST: Array[String] = [
	"roof", "roof", "roof", "roof", "cornice", "wall", "wall", "wall", "wall", "wall", "wall", "wall", "wall",
	"plinth", "flag", "canal_edge", "water", "water", "water", "water", "water", "water", "water",
]
const YARD_SPLIT := 32

# --- Study: 25 x 13 tiles (400 x 208 px), smaller than the view, front wall cut away (Art Bible §6) ---
const ROOM_SIZE := Vector2i(25, 13)
const RUG := Rect2i(13, 8, 6, 3)

var _root: Node
var _ground: TileMapLayer
var _detail: TileMapLayer
var _walls: TileMapLayer
var _overhead: TileMapLayer
var _sorted: Node2D
var _floor_props: Node2D
var _lights: Node2D
var _spawns: Node2D
var _exits: Node2D
var _prop_scene: PackedScene
var _failed: bool = false
## M5 content the yard's NPCs reference, loaded before anything is written.
var _dialogue: Resource
var _characters: Dictionary[StringName, CharacterData] = {}
## M8: build_demo_combat.gd, given this builder (untyped here: it preloads this script for its own typing).
var _combat: RefCounted
## M9: build_demo_hq.gd, given this builder (untyped for the same reason).
var _hq: RefCounted
## M13: build_slice.gd, given this builder (untyped for the same reason).
var _slice: RefCounted
## The random per-node ids Godot writes into a saved scene; ignored when comparing an output with its old text.
var _node_ids := RegEx.create_from_string(" unique_id=[0-9]+")
## M14: true with `--dry-run`: nothing is written.
var dry_run: bool = false
## M14: the stage where `--fault` causes an error (dry runs only); empty: none.
var _fault: String = ""
## M14: every error reported during the build.
var _errors: BuildErrors = null
## M14: what the build changed, to put back on a failure: path -> its bytes before (empty: it didn't exist).
var _originals: Dictionary[String, PackedByteArray] = {}
## M14: the outputs this build created (they didn't exist before it): removed on a failure.
var _created: Dictionary[String, bool] = {}
## M14: `--out-root`: where outputs go instead of the project (empty: the project).
var _out_root: String = ""


## M14: counts every error the engine reports while the build runs (script errors, push_error, failed loads).
## Warnings and plain prints don't count.
class BuildErrors extends Logger:
	var count: int = 0
	var first: String = ""

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if first.is_empty():
			first = "%s:%d %s" % [file, line, rationale if not rationale.is_empty() else code]

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	_errors = BuildErrors.new()
	OS.add_logger(_errors)
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--dry-run":
			dry_run = true
		elif arg.begins_with("--fault="):
			_fault = arg.trim_prefix("--fault=")
		elif arg.begins_with("--out-root="):
			_out_root = arg.trim_prefix("--out-root=")
	if not _out_root.is_empty() and (_out_root.begins_with("res://") or _out_root.begins_with("user://")
			or not _out_root.is_absolute_path()):
		print("BUILD_DEMO FAILED: --out-root must be an absolute folder outside the project (nothing written)")
		_finish(1)
		return
	if not _fault.is_empty() and not dry_run and _out_root.is_empty():
		print("BUILD_DEMO FAILED: --fault is for dry runs or --out-root builds only (nothing written)")
		_finish(1)
		return
	var content_ok: bool = _load_npc_content()
	content_ok = _check_clue_content() and content_ok  # both run, so every missing item is reported
	_combat = (load(COMBAT_BUILDER) as GDScript).new(self) as RefCounted
	content_ok = _combat.call(&"check_content") and content_ok
	_slice = (load(SLICE_BUILDER) as GDScript).new(self) as RefCounted
	content_ok = _slice.call(&"check_content") and content_ok
	_hq = (load(HQ_BUILDER) as GDScript).new(self, _slice) as RefCounted
	content_ok = _hq.call(&"check_content") and content_ok
	if not content_ok or _errors.count > 0:
		print("BUILD_DEMO FAILED (nothing written)")
		_finish(1)
		return
	_build_tile_sets()
	_build_lighting()
	_build_prop_scene()
	_slice.call(&"build_resources")
	_trip("resources")
	_save_scene(_street(), DEMO + "street.tscn")
	_save_scene(_study(), DEMO + "study.tscn")
	_save_scene(_yard(), DEMO + "yard.tscn")
	_save_scene(_combat.call(&"arena") as Location, DEMO + "arena.tscn")
	_save_scene(_combat.call(&"corridor") as Location, DEMO + "corridor.tscn")
	var hq := _hq.call(&"hq") as Location
	_trip("hq")
	_save_scene(hq, DEMO + "hq.tscn")
	var docks := _slice.call(&"docks") as Location
	_trip("docks")
	_save_scene(docks, SLICE_SCENES[&"loc_slice_docks"])
	var warehouse := _slice.call(&"warehouse") as Location
	_trip("warehouse")
	_save_scene(warehouse, SLICE_SCENES[&"loc_slice_warehouse"])
	var registry := LocationRegistry.new()
	registry.scenes = {
		&"loc_demo_street": DEMO + "street.tscn",
		&"loc_demo_study": DEMO + "study.tscn",
		&"loc_demo_yard": DEMO + "yard.tscn",
		&"loc_demo_arena": DEMO + "arena.tscn",
		&"loc_demo_corridor": DEMO + "corridor.tscn",
		&"loc_demo_hq": DEMO + "hq.tscn",
	}
	for id: StringName in SLICE_SCENES:
		registry.scenes[id] = SLICE_SCENES[id]
	registry.names = LOCATION_NAMES.duplicate()
	_save(registry, "res://content/locations/location_registry.tres")
	_slice.call(&"report_pending_art")
	if _failed or _errors.count > 0:
		var restored: int = _roll_back()
		printerr("BUILD_DEMO: %d error(s) during the build; the first: %s" % [_errors.count, _errors.first])
		print("BUILD_DEMO FAILED (%d file(s) put back as they were; nothing written)" % restored)
		_finish(1)
		return
	print("BUILD_DEMO OK%s" % (" (dry run: nothing written)" if dry_run else ""))
	_finish(0)


## M14: a deliberate error at `stage` when `--fault` names it (dry runs only): a missing node, as a broken layout's
## lookup would.
func _trip(stage: String) -> void:
	if stage == _fault:
		root.get_node(NodePath("__build_fault_%s__" % stage))


## M14: puts back every file the build changed and removes the ones it created. Returns how many.
func _roll_back() -> int:
	var count: int = 0
	for path: String in _originals:
		var before: PackedByteArray = _originals[path]
		if _created.has(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file == null:
				printerr("BUILD_DEMO: could not put back ", path)
				continue
			file.store_buffer(before)
			file.close()
		count += 1
	return count


func _finish(code: int) -> void:
	if _errors != null:
		OS.remove_logger(_errors)
	quit(code)


# --- TileSets --------------------------------------------------------------------------------------

func _build_tile_sets() -> void:
	var walls: Array[int] = [S.MASONRY_A, S.MASONRY_B, S.MASONRY_TOP, S.MASONRY_BASE, S.BRICK_A, S.BRICK_B,
			S.ROOF_A, S.ROOF_B, S.WATER_A]
	# The canal edge is a stone coping over water: its top half (rows 0-8) is walkable, the water below
	# it is not.
	_save(_tile_set(preload("res://assets/environment/street_tiles.png"), 17, S.WATER_A, walls, [S.CANAL_EDGE]),
			"res://world/tilesets/street.tres")
	_save(_tile_set(preload("res://assets/environment/interior_tiles.png"), 11, -1,
			[I.WALLPAPER, I.WAINSCOT, I.WALL_CAP], []), "res://world/tilesets/interior.tres")


func _tile_set(texture: Texture2D, count: int, animated: int, solid: Array[int], lower: Array[int]) -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, WORLD_LAYER)
	tile_set.set_physics_layer_collision_mask(0, 0)
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)
	for i: int in count:
		if animated >= 0 and i == animated + 1:
			continue  # the second frame of the animated tile
		var coords: Vector2i = _atlas(i)
		source.create_tile(coords)
		if i == animated:
			source.set_tile_animation_frames_count(coords, 2)
			source.set_tile_animation_frame_duration(coords, 0, 0.7)
			source.set_tile_animation_frame_duration(coords, 1, 0.7)
		var data: TileData = source.get_tile_data(coords, 0)
		if i in solid:
			_collide(data, Rect2(-8.0, -8.0, 16.0, 16.0))
		elif i in lower:
			_collide(data, Rect2(-8.0, 1.0, 16.0, 7.0))
	return tile_set


func _collide(data: TileData, rect: Rect2) -> void:
	data.add_collision_polygon(0)
	data.set_collision_polygon_points(0, 0, PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)]))


# --- Lighting presets (Art Bible §8.1, §11.2) --------------------------------------------------------

func _build_lighting() -> void:
	# The M2/M3 radial: the same stops, smooth falloff (Art Bible §8.1).
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.25),
			Color(1, 1, 1, 0.0)])
	var radial := GradientTexture2D.new()
	radial.gradient = gradient
	radial.width = 128
	radial.height = 128
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5, 0.5)
	radial.fill_to = Vector2(1.0, 0.5)
	_save(radial, LIGHTING + "light_radial.tres")
	var texture: Texture2D = load(LIGHTING + "light_radial.tres")
	_save_light("lamp_light", texture, LAMP_COLOUR, 1.0, 1.35, 0.06)  # gas lamp: pool on the pavement
	_save_light("candle_light", texture, LAMP_COLOUR, 1.5, 2.0, 0.08)  # the room's one strong warm light
	_save_light("moon_light", texture, MOON_COLOUR, 0.55, 9.0, -1.0)  # exterior only, large and soft
	_save_light("window_moonlight", texture, MOON_COLOUR, 0.3, 0.9, -1.0)  # interior window fill
	_save_light("window_glow", texture, LAMP_COLOUR, 0.4, 0.6, -1.0)  # spill below a lit street window
	_save_ambient("ambient_street", Color(0.40, 0.47, 0.66))
	_save_ambient("ambient_interior", Color(0.36, 0.32, 0.36))


## `flicker` < 0 makes a steady PointLight2D; otherwise a FlickerLight with that amount.
func _save_light(file: String, texture: Texture2D, colour: Color, energy: float, scale_factor: float,
		flicker: float) -> void:
	var light: PointLight2D
	if flicker >= 0.0:
		var flickering := FlickerLight.new()
		flickering.amount = flicker
		light = flickering
	else:
		light = PointLight2D.new()
	light.name = file.to_pascal_case()
	light.color = colour
	light.energy = energy
	light.texture = texture
	light.texture_scale = scale_factor
	_save_scene(light, LIGHTING + file + ".tscn")


func _save_ambient(file: String, colour: Color) -> void:
	var modulate := CanvasModulate.new()
	modulate.name = "CanvasModulate"
	modulate.color = colour
	_save_scene(modulate, LIGHTING + file + ".tscn")


func _build_prop_scene() -> void:
	var prop := Prop.new()
	prop.name = "Prop"
	_save_scene(prop, "res://world/props/prop.tscn")
	_prop_scene = ResourceLoader.load("res://world/props/prop.tscn", "", ResourceLoader.CACHE_MODE_REPLACE)


# --- Street ----------------------------------------------------------------------------------------

func _street() -> Location:
	var location := _location(&"loc_demo_street", Rect2i(0, 0, 960, 448), "ambient_street",
			load("res://world/tilesets/street.tres"))
	for y: int in STREET_ROWS.size():
		for x: int in 60:
			var building: Vector3i = STREET_BUILDINGS[0]
			var b_index: int = 0
			for i: int in STREET_BUILDINGS.size():
				if x >= STREET_BUILDINGS[i].x and x < STREET_BUILDINGS[i].y:
					building = STREET_BUILDINGS[i]
					b_index = i
			_paint(Vector2i(x, y), STREET_ROWS[y], building.z, b_index % 2)
	# The open ends: the west end of the street is closed off-screen; the east end is the exit to the yard.
	_edge_blockers([Rect2(-16.0, 0.0, 16.0, 448.0), Rect2(960.0, 0.0, 16.0, 448.0)])
	for w: Vector3i in STREET_WINDOWS:
		if w.y > 0:
			_prop(P.WINDOW_LIT if w.y == 2 else P.WINDOW_DARK, Vector2(w.x, 74), "Window")
		if w.z > 0:
			_prop(P.WINDOW_LIT if w.z == 2 else P.WINDOW_DARK, Vector2(w.x, 106), "Window")
		if w.z == 2:
			_light("window_glow", Vector2(w.x, 116), "WindowGlow")
	_prop(P.DOOR, Vector2(456, 128), "StudyDoor")
	_door(Vector2(456, 128), &"loc_demo_study", &"from_street", "DoorToStudy")
	# Gas lamps on the kerb and along the quay; each light sits below its lantern so the pool lands on
	# the stones around the post (as in the M3 scene).
	for lamp: Vector2 in [Vector2(136, 182), Vector2(424, 182), Vector2(712, 182), Vector2(264, 344),
			Vector2(840, 344)]:
		_prop(P.LAMP_POST, lamp, "LampPost")
		_light("lamp_light", lamp + Vector2(0, -30), "Lamp")
	_light("moon_light", Vector2(600, 400), "Moon")
	# Against the house fronts.
	_prop(P.BARREL, Vector2(228, 140), "Barrel")
	_prop(P.BARREL, Vector2(244, 138), "Barrel")
	_prop(P.CRATE, Vector2(808, 142), "Crate")
	# The quay: a cart's worth of crates and barrels by the water, and a smaller pile to the west.
	_prop(P.CRATE, Vector2(577, 320), "Crate")
	_prop(P.CRATE, Vector2(568, 334), "Crate")
	_prop(P.CRATE, Vector2(586, 334), "Crate")
	_prop(P.BARREL, Vector2(608, 332), "Barrel")
	_prop(P.BARREL, Vector2(624, 327), "Barrel")
	_prop(P.BARREL, Vector2(168, 330), "Barrel")
	_prop(P.CRATE, Vector2(186, 334), "Crate")
	var notebook: Prop = _prop(P.CLUE_NOTEBOOK, Vector2(488, 160), "Notebook")
	_senses_component(SENSES_HIGHLIGHT_SCRIPT, notebook, "SensesHighlight")
	_inspect(Vector2(392, 132), Vector2(16, 12), "InspectWindow",
			["Lamplight behind the glass, and a curtain not quite drawn.", "Someone in there is still awake."])
	var notebook_inspect := _inspect(Vector2(488, 160), Vector2(14, 10), "InspectNotebook",
			["A pocket notebook, swollen with rain. The ink has run to grey.",
			"Whoever dropped it wrote small and pressed hard.",
			"Crossings and fares, night after night. A page near the back has been torn out."])
	notebook_inspect.set(&"consequence", NOTEBOOK_CONSEQUENCE)
	_inspect(Vector2(577, 337), Vector2(36, 8), "InspectCrates",
			["Crates nailed shut and stacked for a morning cart.", "Salt has dried white along the seams."])
	_inspect(Vector2(360, 357), Vector2(24, 8), "InspectCanal",
			["Black water, barely moving under the quay.", "It smells of coal smoke and old rope."])
	_spawn("start", Vector2(360, 156), Vector2i.DOWN)
	_spawn("from_study", Vector2(456, 156), Vector2i.DOWN)
	_spawn("from_yard", Vector2(912, 248), Vector2i.LEFT)
	_exit(Rect2(944, 128, 16, 240), &"loc_demo_yard", &"from_street", "ExitToYard")
	return location


# --- Yard ------------------------------------------------------------------------------------------

func _yard() -> Location:
	var location := _location(&"loc_demo_yard", Rect2i(0, 0, 640, 368), "ambient_street",
			load("res://world/tilesets/street.tres"))
	for y: int in YARD_ROWS_WEST.size():
		for x: int in 40:
			var east: bool = x >= YARD_SPLIT
			_paint(Vector2i(x, y), YARD_ROWS_EAST[y] if east else YARD_ROWS_WEST[y], 0 if east else 1,
					1 if east else 0)
	_edge_blockers([Rect2(-16.0, 0.0, 16.0, 368.0), Rect2(640.0, 0.0, 16.0, 368.0)])
	for w: Vector2i in [Vector2i(72, 2), Vector2i(168, 1), Vector2i(264, 1), Vector2i(360, 2), Vector2i(456, 1)]:
		_prop(P.WINDOW_LIT if w.y == 2 else P.WINDOW_DARK, Vector2(w.x, 90), "Window")
		if w.y == 2:
			_light("window_glow", Vector2(w.x, 100), "WindowGlow")
	# The warehouse front: two storeys, one window lit high up.
	for w: Vector3i in [Vector3i(552, 138, 1), Vector3i(616, 138, 2), Vector3i(552, 202, 1), Vector3i(616, 202, 1)]:
		_prop(P.WINDOW_LIT if w.z == 2 else P.WINDOW_DARK, Vector2(w.x, w.y), "Window")
	for lamp: Vector2 in [Vector2(232, 182), Vector2(560, 246)]:
		_prop(P.LAMP_POST, lamp, "LampPost")
		_light("lamp_light", lamp + Vector2(0, -30), "Lamp")
	_light("moon_light", Vector2(360, 330), "Moon")
	# Oil barrels by the warehouse corner, crates against the back wall, a pile at the water's edge.
	_prop(P.BARREL, Vector2(456, 214), "Barrel")
	_prop(P.BARREL, Vector2(472, 220), "Barrel")
	_prop(P.BARREL, Vector2(490, 214), "Barrel")
	_prop(P.CRATE, Vector2(120, 124), "Crate")
	_prop(P.CRATE, Vector2(138, 124), "Crate")
	_prop(P.CRATE, Vector2(129, 112), "Crate")
	_prop(P.CRATE, Vector2(340, 236), "Crate")
	_prop(P.BARREL, Vector2(358, 234), "Barrel")
	_inspect(Vector2(472, 223), Vector2(40, 8), "InspectBarrels",
			["Lamp oil, by the smell. The bungs are sealed with wax.", "Enough here to light a street for a winter."])
	# The demo NPCs (M5 plan §3), clear of the M4 route along the quay (feet y 241) and across the yard
	# (y 200). The Lamplighter waits by the lamp post on the open flagstones; the Ferryman at the warehouse
	# end of the quay, the landing, from the moment he is sent for.
	_npc(LAMPLIGHTER, "lamplighter", Vector2(256, 170), Color("#858A94"), [])
	_npc(FERRYMAN, "ferryman", Vector2(600, 236), Color("#5A7096"), [_flag_set(FERRYMAN_FLAG)])
	_spawn("from_street", Vector2(48, 184), Vector2i.RIGHT)
	_exit(Rect2(0, 112, 16, 144), &"loc_demo_street", &"from_yard", "ExitToStreet")
	_combat.call(&"add_yard_doors")  # M8: the doors to the corridor and the arena, in the back wall
	_hq.call(&"add_yard_door")  # M9: the door to the HQ, in the back wall
	return location


## One street-atlas cell from a row kind. `wall_kind` 0 masonry, 1 brick; `roof` picks roof_a or roof_b.
func _paint(cell: Vector2i, row: String, wall_kind: int, roof: int) -> void:
	match row:
		"roof":
			_overhead.set_cell(cell, 0, _atlas(S.ROOF_A + roof))
		"cornice":
			_walls.set_cell(cell, 0, _atlas(S.MASONRY_TOP))
		"wall":
			var options: Array = [S.BRICK_A, S.BRICK_B] if wall_kind == 1 else [S.MASONRY_A, S.MASONRY_B]
			_walls.set_cell(cell, 0, _atlas(_pick(options, cell)))
		"plinth":
			_walls.set_cell(cell, 0, _atlas(S.MASONRY_BASE))
		"flag":
			_ground.set_cell(cell, 0, _atlas(_pick([S.FLAG_A, S.FLAG_B], cell)))
		"kerb":
			_ground.set_cell(cell, 0, _atlas(S.KERB))
		"cobble":
			_ground.set_cell(cell, 0, _atlas(_pick([S.COBBLE_A, S.COBBLE_B, S.COBBLE_C], cell)))
		"canal_edge":
			_ground.set_cell(cell, 0, _atlas(S.CANAL_EDGE))
		"water":
			_ground.set_cell(cell, 0, _atlas(S.WATER_A))  # animated: water_a <-> water_b


# --- Study -----------------------------------------------------------------------------------------

func _study() -> Location:
	var room := Rect2i(Vector2i.ZERO, ROOM_SIZE * TILE)
	var location := _location(&"loc_demo_study", room, "ambient_interior",
			load("res://world/tilesets/interior.tres"))
	# Night 1 around the room, excluded from every light (light_mask 0): no light spills outside the room.
	var void_rect := Polygon2D.new()
	var outer := Rect2(room.grow(480))
	void_rect.polygon = PackedVector2Array([outer.position, Vector2(outer.end.x, outer.position.y), outer.end,
			Vector2(outer.position.x, outer.end.y)])
	void_rect.color = NIGHT_1
	void_rect.light_mask = 0
	_add(location, void_rect, "Void")
	location.move_child(void_rect, 1)  # after the CanvasModulate, before the ground
	var last_row: int = ROOM_SIZE.y - 1
	var last_col: int = ROOM_SIZE.x - 1
	for y: int in ROOM_SIZE.y:
		for x: int in ROOM_SIZE.x:
			var cell := Vector2i(x, y)
			if x == 0 or x == last_col:  # side walls seen from above: the cap tile turned on its side
				var flags: int = TileSetAtlasSource.TRANSFORM_TRANSPOSE
				if x == last_col:
					flags |= TileSetAtlasSource.TRANSFORM_FLIP_H
				_walls.set_cell(cell, 0, _atlas(I.WALL_CAP), flags)
			elif y <= 2:
				_walls.set_cell(cell, 0, _atlas([I.WALL_CAP, I.WALLPAPER, I.WAINSCOT][y]))
			elif y == last_row:  # the cut-away front wall: just its cap, edge facing the room
				_walls.set_cell(cell, 0, _atlas(I.WALL_CAP), TileSetAtlasSource.TRANSFORM_FLIP_V)
			else:
				_ground.set_cell(cell, 0, _atlas(_pick([I.BOARDS_A, I.BOARDS_A, I.BOARDS_B], cell)))
	for y: int in range(RUG.position.y, RUG.end.y):
		for x: int in range(RUG.position.x, RUG.end.x):
			var col: int = 0 if x == RUG.position.x else (2 if x == RUG.end.x - 1 else 1)
			var bottom: bool = y == RUG.end.y - 1
			var edge: bool = y == RUG.position.y or bottom  # the bottom edge reuses the top row, flipped
			var tile: int = [I.RUG_TL, I.RUG_T, I.RUG_TR][col] if edge else [I.RUG_L, I.RUG_C, I.RUG_R][col]
			_detail.set_cell(Vector2i(x, y), 0, _atlas(tile), TileSetAtlasSource.TRANSFORM_FLIP_V if bottom else 0)
	# Reading corner (back left), the rainy window and the door on the back wall.
	_prop(P.BOOKSHELF, Vector2(40, 56), "Bookshelf")
	_prop(P.BOOKSHELF, Vector2(72, 56), "Bookshelf")
	_prop(P.CHAIR, Vector2(100, 82), "Chair")
	_prop(P.WINDOW_RAIN, Vector2(152, 51), "Window")
	_prop(P.DOOR, Vector2(328, 48), "StreetDoor")
	_door(Vector2(328, 48), &"loc_demo_street", &"from_study", "DoorToStreet")
	# Desk cluster: the candelabra stands on the desk top (about 16 px above the desk's feet).
	var desk: Prop = _prop(P.DESK, Vector2(232, 112), "Desk")
	_prop(P.CANDELABRA, Vector2(-6, -16), "Candelabra", desk)
	_prop(P.CHAIR, Vector2(266, 114), "Chair")
	var letter_prop: Prop = _prop(P.CLUE_LETTER, Vector2(252, 160), "Letter")
	_senses_component(SENSES_HIGHLIGHT_SCRIPT, letter_prop, "SensesHighlight")
	# Storage in the front right corner.
	_prop(P.BARREL, Vector2(348, 186), "Barrel")
	_prop(P.CRATE, Vector2(366, 189), "Crate")
	_light("candle_light", Vector2(226, 80), "Candelabra")
	_light("window_moonlight", Vector2(152, 66), "WindowMoon")
	_inspect(Vector2(232, 114), Vector2(30, 8), "InspectDesk",
			["A writing desk, its varnish worn pale where wrists have rested.", "The candles were lit not long ago."])
	var letter := _inspect(Vector2(252, 160), Vector2(14, 10), "InspectLetter",
			["A letter, folded once and left face down.", "The seal is already broken."])
	letter.set(&"consequence", LETTER_CONSEQUENCE)
	# M7: the Senses-only clue (M7 plan D6, D7). Its prop and inspectable share a parent that SensesReveal keeps
	# hidden and disabled until Senses is on. A flat prop: no body, so it never blocks the player unseen.
	var page := Node2D.new()
	page.position = PAGE_FEET
	_add(_floor_props, page, "SensesPage")
	_prop(P.CLUE_LETTER, Vector2.ZERO, "Page", page)
	var page_inspect := _inspect(Vector2.ZERO, Vector2(14, 10), "InspectPage",
			["A page torn from a pocket notebook, damp at the edges.",
			"Small, hard handwriting. Someone stood at this desk tonight."], page)
	page_inspect.set(&"consequence", PAGE_CONSEQUENCE)
	_senses_component(SENSES_REVEAL_SCRIPT, page, "SensesReveal")
	# One per shelf: the Interactor's 24 px reach is measured to the origin, so one origin cannot serve both.
	_inspect(Vector2(40, 58), Vector2(26, 8), "InspectBookshelf",
			["Ledgers and almanacs, their spines cracked from use.", "Dust on every shelf but the lowest."])
	_inspect(Vector2(72, 58), Vector2(26, 8), "InspectBookshelf",
			["A row of sermons nobody has opened.", "The bindings have faded to the colour of weak tea."])
	# The save point (M6 plan D6): rest in the reading chair. Its origin is the chair's front, where the player
	# stands to use it; the chair is the only prop there, so the prompt never competes with the shelves (40 px
	# away) or the desk. Its spawn `rest` is a step below, facing it, just out of reach (30 px), so arriving
	# from a load shows no prompt until the player steps up to the chair.
	_save_point(Vector2(100, 86), Vector2(16, 10), "SavePoint", &"rest")
	_spawn("from_street", Vector2(328, 76), Vector2i.DOWN)
	_spawn("rest", Vector2(100, 116), Vector2i.UP)
	return location


# --- Shared building blocks ------------------------------------------------------------------------

## A Location on the TDD §4.2 template.
func _location(id: StringName, bounds: Rect2i, ambient: String, tile_set: TileSet) -> Location:
	var location := Location.new()
	location.name = String(id).trim_prefix("loc_").to_pascal_case()
	location.location_id = id
	location.bounds = bounds
	_root = location
	_add(location, _instance(LIGHTING + ambient + ".tscn"), "CanvasModulate")
	_ground = _add(location, _tile_layer(tile_set), "Ground") as TileMapLayer
	_detail = _add(location, _tile_layer(tile_set), "GroundDetail") as TileMapLayer
	_walls = _add(location, _tile_layer(tile_set), "Walls") as TileMapLayer
	_floor_props = _add(location, Node2D.new(), "FloorProps") as Node2D
	_sorted = Node2D.new()
	_sorted.y_sort_enabled = true
	_add(location, _sorted, "Sorted")
	_overhead = _add(location, _tile_layer(tile_set), "Overhead") as TileMapLayer
	_lights = _add(location, Node2D.new(), "Lights") as Node2D
	_spawns = _add(location, Node2D.new(), "SpawnPoints") as Node2D
	_exits = _add(location, Node2D.new(), "Exits") as Node2D
	return location


func _tile_layer(tile_set: TileSet) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.tile_set = tile_set
	return layer


func _prop(index: int, feet: Vector2, node_name: String, parent: Node = null) -> Prop:
	var prop := _prop_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Prop
	prop.index = index
	prop.footprint = Prop.default_footprint(index)
	prop.position = feet
	var default_parent: Node = _floor_props if index in FLAT_PROPS else _sorted
	_add(parent if parent != null else default_parent, prop, node_name)
	return prop


func _light(preset: String, pos: Vector2, node_name: String) -> void:
	var light := _instance(LIGHTING + preset + ".tscn") as Node2D
	light.position = pos
	_add(_lights, light, node_name)


## An Inspectable whose origin is its point of use (the Interactor measures reach to the origin). Under
## Sorted unless `parent` is given (`pos` is then relative to it).
func _inspect(pos: Vector2, size: Vector2, node_name: String, lines: PackedStringArray,
		parent: Node = null) -> Area2D:
	var inspectable := _component(INSPECTABLE_SCRIPT)
	inspectable.set(&"verb", "Inspect")
	inspectable.set(&"lines", lines)
	inspectable.position = pos
	inspectable.collision_layer = INTERACT_LAYER
	inspectable.collision_mask = 0
	_add(parent if parent != null else _sorted, inspectable, node_name)
	_shape(inspectable, Rect2(-size / 2.0, size))
	return inspectable


## A SavePoint (invisible: the prop it stands at is its look) whose origin is its point of use, loading at
## `spawn` in the same location.
func _save_point(pos: Vector2, size: Vector2, node_name: String, spawn: StringName) -> void:
	var save_point := _component(SAVE_POINT_SCRIPT)
	save_point.set(&"verb", "Rest")
	save_point.set(&"spawn_id", spawn)
	save_point.position = pos
	save_point.collision_layer = INTERACT_LAYER
	save_point.collision_mask = 0
	_add(_sorted, save_point, node_name)
	_shape(save_point, Rect2(-size / 2.0, size))


## A greybox NPC (npc.tscn) under Sorted, feet at `feet`, named after its character. `conditions` go on
## a PresenceCondition child; none means always present.
func _npc(character_id: StringName, start: String, feet: Vector2, body_colour: Color,
		conditions: Array[ConditionData]) -> void:
	var npc := _instance(NPC_SCENE) as Node2D
	npc.set(&"character", _characters[character_id])
	npc.set(&"dialogue", _dialogue)
	npc.set(&"dialogue_start", start)
	npc.set(&"body_colour", body_colour)
	npc.position = feet
	_add(_sorted, npc, String(character_id).trim_prefix("char_demo_").to_pascal_case())
	if not conditions.is_empty():
		var presence := Node.new()
		presence.set_script(load(PRESENCE_SCRIPT))
		presence.set(&"conditions", conditions)
		_add(npc, presence, "PresenceCondition")


func _flag_set(flag: StringName) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = flag
	return condition


## A Senses component (SensesHighlight or SensesReveal, M7) as the last child of `parent`, which it acts on.
func _senses_component(script_path: String, parent: Node, node_name: String) -> void:
	var component := Node.new()
	component.set_script(load(script_path))
	_add(parent, component, node_name)


## The M7 clue content: A4's Senses components and the clues' consequences. False, with a message per
## missing item, when any is missing: nothing has been written yet at that point.
func _check_clue_content() -> bool:
	var missing := PackedStringArray()
	for path: String in [SENSES_HIGHLIGHT_SCRIPT, SENSES_REVEAL_SCRIPT]:
		if not ResourceLoader.exists(path) or not load(path) is Script:
			missing.append("the Senses component %s (M7, A4)" % path)
	var registry: ConsequenceRegistry = null
	if ResourceLoader.exists(ConsequenceRegistry.PATH):
		registry = load(ConsequenceRegistry.PATH) as ConsequenceRegistry
	if registry == null:
		missing.append("the consequence registry %s" % ConsequenceRegistry.PATH)
	else:
		for id: StringName in [LETTER_CONSEQUENCE, NOTEBOOK_CONSEQUENCE, PAGE_CONSEQUENCE]:
			if not registry.has(id):
				missing.append("the consequence %s in %s" % [id, ConsequenceRegistry.PATH])
	for item: String in missing:
		printerr("BUILD_DEMO: missing M7 clue content: ", item)
	return missing.is_empty()


## Loads the dialogue and the characters the yard's NPCs use. False, with a message per missing item,
## when any is missing: nothing has been written yet at that point.
func _load_npc_content() -> bool:
	var missing := PackedStringArray()
	if ResourceLoader.exists(DEMO_DIALOGUE):
		_dialogue = load(DEMO_DIALOGUE)
	if _dialogue == null:
		missing.append("the dialogue %s" % DEMO_DIALOGUE)
	var registry: CharacterRegistry = null
	if ResourceLoader.exists(CharacterRegistry.PATH):
		registry = load(CharacterRegistry.PATH) as CharacterRegistry
	if registry == null:
		missing.append("the character registry %s" % CharacterRegistry.PATH)
	else:
		for id: StringName in [LAMPLIGHTER, FERRYMAN]:
			var character: CharacterData = registry.find(id)
			if character == null:
				missing.append("the character %s in %s" % [id, CharacterRegistry.PATH])
			else:
				_characters[id] = character
	for item: String in missing:
		printerr("BUILD_DEMO: missing M5 content: ", item)
	return missing.is_empty()


## A Door on its threshold (the door prop's feet), with a small interaction area around it.
func _door(threshold: Vector2, target: StringName, spawn: StringName, node_name: String) -> void:
	var door := _component(DOOR_SCRIPT)
	door.set(&"verb", "Open")
	door.set(&"target_location", target)
	door.set(&"target_spawn", spawn)
	door.position = threshold
	door.collision_layer = INTERACT_LAYER
	door.collision_mask = 0
	_add(_exits, door, node_name)
	_shape(door, Rect2(-10.0, -8.0, 20.0, 16.0))


func _exit(rect: Rect2, target: StringName, spawn: StringName, node_name: String) -> void:
	var exit := _component(EXIT_SCRIPT)
	exit.set(&"target_location", target)
	exit.set(&"target_spawn", spawn)
	exit.position = rect.get_center()
	exit.collision_layer = TRIGGER_LAYER
	exit.collision_mask = PLAYER_LAYER
	_add(_exits, exit, node_name)
	_shape(exit, Rect2(-rect.size / 2.0, rect.size))


func _spawn(spawn_id: String, feet: Vector2, facing: Vector2i) -> void:
	var spawn := SpawnPoint.new()
	spawn.position = feet
	spawn.facing = facing
	_add(_spawns, spawn, spawn_id)


## Invisible walls where the playable area simply ends (the camera clamps there, so the edge is the screen
## edge).
func _edge_blockers(rects: Array[Rect2]) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	_add(_walls, body, "EdgeBlockers")
	for rect: Rect2 in rects:
		_shape(body, rect)


func _shape(parent: Node, rect: Rect2) -> void:
	var box := RectangleShape2D.new()
	box.size = rect.size
	var shape := CollisionShape2D.new()
	shape.shape = box
	shape.position = rect.get_center()
	_add(parent, shape, "CollisionShape2D")


## An Area2D with one of the component scripts (Door, Exit, Inspectable, SavePoint).
func _component(script_path: String) -> Area2D:
	var area := Area2D.new()
	area.set_script(load(script_path))
	return area


func _instance(path: String) -> Node:
	return (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)


## Adds `node` under `parent` with a unique readable name, owned by the scene being built.
func _add(parent: Node, node: Node, node_name: String) -> Node:
	var unique: String = node_name
	var n: int = 2
	while parent.has_node(NodePath(unique)):
		unique = "%s%d" % [node_name, n]
		n += 1
	node.name = unique
	parent.add_child(node)
	node.owner = _root
	return node


func _atlas(index: int) -> Vector2i:
	return Vector2i(index % ATLAS_COLUMNS, floori(index / float(ATLAS_COLUMNS)))


## A stable pseudo-random variant per cell, so the layout is identical on every run (as in M3).
func _pick(options: Array, cell: Vector2i) -> int:
	var h: int = absi((cell.x * 73856093) ^ (cell.y * 19349663))
	return options[h % options.size()]


func _save_scene(root: Node, path: String) -> void:
	_root = root
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		_save(packed, path)
	else:
		_fail("pack %s: %s" % [path, error_string(err)])
	root.free()


func _save(resource: Resource, res_path: String) -> void:
	if dry_run:
		print("dry run, not saved ", res_path)
		return
	var path: String = res_path if _out_root.is_empty() else _out_root.path_join(res_path.trim_prefix("res://"))
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var existed: bool = FileAccess.file_exists(path)
	var old: PackedByteArray = FileAccess.get_file_as_bytes(path) if existed else PackedByteArray()
	if not _originals.has(path):
		_originals[path] = old
		if not existed:
			_created[path] = true
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		_fail("save %s: %s" % [path, error_string(err)])
	elif not old.is_empty() and _without_node_ids(old) == _without_node_ids(FileAccess.get_file_as_bytes(path)):
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			_fail("restore %s: %s" % [path, error_string(FileAccess.get_open_error())])
			return
		file.store_buffer(old)
		file.close()
		print("unchanged ", path)
	else:
		print("saved ", path)


func _without_node_ids(bytes: PackedByteArray) -> String:
	return _node_ids.sub(bytes.get_string_from_utf8(), "", true)


func _fail(message: String) -> void:
	printerr("BUILD_DEMO: ", message)
	_failed = true
