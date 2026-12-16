extends RefCounted
## M8 (plan D16): the demo's two greybox combat locations and the yard's doors to them, built with
## build_demo.gd's building blocks. Called from build_demo.gd; not run on its own. Layouts are data here, as
## there. Demo, non-canon: no names, factions or lore.
##
## - loc_demo_arena: a closed courtyard with two pillars, a crate pile and two brawlers.
## - loc_demo_corridor: a long quay alley with pillars beside a guard's patrol (line-of-sight cover), and a
##   brawler past the patrol's east end that the alarm engages (within 160 px of a patrol point).
##
## The enemies are A3's scenes (M8 plan §4: exports `feed_consequence`, and `patrol_points` on the guard, in
## the location's coordinates). An enemy whose scene doesn't exist yet is left out with a printed warning, not
## an error: run the builder again once the scenes exist.

const Builder := preload("res://tools/world/build_demo.gd")

const ARENA := &"loc_demo_arena"
const CORRIDOR := &"loc_demo_corridor"
const YARD := &"loc_demo_yard"
const BRAWLER_SCENE := "res://actors/enemies/brawler.tscn"
const GUARD_SCENE := "res://actors/enemies/guard.tscn"
## What feeding on any demo enemy records (plan D7): a demo flag only. Which choice tag feeding on a hostile
## human records is a story decision, so there is none.
const FEED_CONSEQUENCE := &"csq_demo_fed_on_enemy"
## M9 (plan D15): the corridor guard records its own consequence instead, which sets FEED_CONSEQUENCE's flag
## too, so the operation op_demo_quiet_guard can tell that this guard was taken down.
const GUARD_FEED_CONSEQUENCE := &"csq_demo_guard_taken_down"
## M9 review W1: defeating the guard in combat also takes it down for op_demo_quiet_guard (its flag only, not
## the feeding flag).
const GUARD_DEFEAT_CONSEQUENCE := &"csq_demo_guard_defeated"

## Doors stand on the plinth line of a back wall (y 112). The spawn in front of a door is a step below its
## threshold, just out of its reach (28 px, as on the street), facing away from it.
const SPAWN_DROP := Vector2(0, 28)
## The yard's back wall, between its windows (x 264, 360, 456), clear of the M4 route (y 200 and the quay).
const YARD_CORRIDOR_DOOR := Vector2(312, 112)
const YARD_ARENA_DOOR := Vector2(408, 112)

# --- Arena: 40 x 23 tiles (640 x 368 px), one screen --------------------------------------------------
## Brick fronts at the back, a cobbled courtyard, roofs closing the front; the side ends are invisible walls.
const ARENA_ROWS: Array[String] = [
	"roof", "roof", "cornice", "wall", "wall", "wall", "plinth",  # y 0-112
	"flag", "flag", "cobble", "cobble", "cobble", "cobble", "cobble", "cobble", "cobble", "cobble", "cobble",
	"cobble", "cobble", "flag",  # y 112-336
	"roof", "roof",  # y 336-368: the near roofs, solid
]
const ARENA_SIZE := Vector2i(640, 368)
const ARENA_DOOR := Vector2(320, 112)
## 2 x 2 masonry pillars, by their top-left cell.
const ARENA_PILLARS: Array[Vector2i] = [Vector2i(10, 12), Vector2i(28, 12)]
## A crate pile in the middle, for cover.
const ARENA_CRATES: Array[Vector2] = [Vector2(312, 268), Vector2(328, 268), Vector2(320, 256)]
## About 220 px from the entry spawn (320, 140): out of their 96 px aggro radius, so arriving is safe.
const ARENA_BRAWLERS: Array[Vector2] = [Vector2(160, 296), Vector2(480, 296)]
const ARENA_LAMPS: Array[Vector2] = [Vector2(96, 124), Vector2(544, 124)]

# --- Corridor: 80 x 23 tiles (1280 x 368 px), two screens wide ----------------------------------------
## Masonry fronts, a narrow quay (feet y 118-233) and the canal.
const CORRIDOR_ROWS: Array[String] = [
	"roof", "roof", "cornice", "wall", "wall", "wall", "plinth",  # y 0-112
	"flag", "flag", "cobble", "cobble", "cobble", "cobble", "flag", "canal_edge",  # y 112-240
	"water", "water", "water", "water", "water", "water", "water", "water",
]
const CORRIDOR_SIZE := Vector2i(1280, 368)
const CORRIDOR_DOOR := Vector2(48, 112)
## 1 x 2 masonry pillars (y 160-192), by their top cell. Those at x 704, 832 and 960 stand just above the
## patrol line (y 204): standing behind one, Adrian can be inside the cone's range but out of its sight.
const CORRIDOR_PILLARS: Array[Vector2i] = [Vector2i(30, 10), Vector2i(44, 10), Vector2i(52, 10), Vector2i(60, 10)]
## The guard walks between these, starting at the first. It starts facing its first walk, east, away from the
## entry spawn (48, 140).
const GUARD_PATROL: Array[Vector2] = [Vector2(672, 204), Vector2(1008, 204)]
const GUARD_START_FACING := Vector2.RIGHT
## Off the patrol, past its east end, out of the walkway's aggro reach until the alarm.
const CORRIDOR_BRAWLER := Vector2(1104, 140)
## M8 review W3: the alarm is measured from where the guard is when it sounds, anywhere on its 336 px patrol, so
## this guard's alarm reaches the whole corridor (the brawler is 437 px from the patrol's west end), and the
## brawler's leash is as long, so it reaches the fight instead of turning back at 200 px. Content tuning of
## existing exports (plan D12's 160 px and D11's 200 px stay the defaults).
const CORRIDOR_ALARM_RADIUS := 448.0
const CORRIDOR_BRAWLER_LEASH := 480.0
const CORRIDOR_LAMPS: Array[Vector2] = [Vector2(240, 122), Vector2(560, 122), Vector2(896, 122), Vector2(1200, 122)]

var _b: Builder
## Enemy scenes that don't exist yet: their enemies are left out.
var _missing_scenes := PackedStringArray()


func _init(builder: Builder) -> void:
	_b = builder


## The content these locations reference. False, with a message, when the feeding consequence is missing:
## nothing has been written yet at that point. Missing enemy scenes are only a warning.
func check_content() -> bool:
	var registry: ConsequenceRegistry = null
	if ResourceLoader.exists(ConsequenceRegistry.PATH):
		registry = load(ConsequenceRegistry.PATH) as ConsequenceRegistry
	for id: StringName in [FEED_CONSEQUENCE, GUARD_FEED_CONSEQUENCE, GUARD_DEFEAT_CONSEQUENCE]:
		if registry == null or not registry.has(id):
			printerr("BUILD_DEMO: missing M8 content: the consequence %s in %s" % [id, ConsequenceRegistry.PATH])
			return false
	for path: String in [BRAWLER_SCENE, GUARD_SCENE]:
		if not ResourceLoader.exists(path):
			_missing_scenes.append(path)
			print("BUILD_DEMO WARNING: %s does not exist yet: its enemies are left out of the arena and the " % path
					+ "corridor. Run the builder again once it exists.")
	return true


## Called from the yard's build: its two back-wall doors and the spawns in front of them.
func add_yard_doors() -> void:
	_door_with_spawn(YARD_CORRIDOR_DOOR, CORRIDOR, &"from_yard", "from_corridor", "Corridor")
	_door_with_spawn(YARD_ARENA_DOOR, ARENA, &"from_yard", "from_arena", "Arena")


func arena() -> Location:
	var location: Location = _b._location(ARENA, Rect2i(Vector2i.ZERO, ARENA_SIZE), "ambient_street",
			load("res://world/tilesets/street.tres"))
	_paint_rows(ARENA_ROWS, ARENA_SIZE.x / Builder.TILE, 1)
	_b._edge_blockers([Rect2(-16.0, 0.0, 16.0, ARENA_SIZE.y), Rect2(ARENA_SIZE.x, 0.0, 16.0, ARENA_SIZE.y)])
	for cell: Vector2i in ARENA_PILLARS:
		_pillar(cell, 2)
	for feet: Vector2 in ARENA_CRATES:
		_b._prop(Builder.P.CRATE, feet, "Crate")
	for lamp: Vector2 in ARENA_LAMPS:
		_lamp(lamp)
	_b._light("moon_light", Vector2(320, 300), "Moon")
	_door_with_spawn(ARENA_DOOR, YARD, &"from_arena", "from_yard", "Yard")
	for feet: Vector2 in ARENA_BRAWLERS:
		_enemy(BRAWLER_SCENE, feet, "Brawler")
	return location


func corridor() -> Location:
	var location: Location = _b._location(CORRIDOR, Rect2i(Vector2i.ZERO, CORRIDOR_SIZE), "ambient_street",
			load("res://world/tilesets/street.tres"))
	_paint_rows(CORRIDOR_ROWS, CORRIDOR_SIZE.x / Builder.TILE, 0)
	_b._edge_blockers([Rect2(-16.0, 0.0, 16.0, CORRIDOR_SIZE.y),
			Rect2(CORRIDOR_SIZE.x, 0.0, 16.0, CORRIDOR_SIZE.y)])
	for cell: Vector2i in CORRIDOR_PILLARS:
		_pillar(cell, 1)
	# Crates and barrels against the back wall, clear of the patrol.
	_b._prop(Builder.P.CRATE, Vector2(400, 126), "Crate")
	_b._prop(Builder.P.CRATE, Vector2(416, 126), "Crate")
	_b._prop(Builder.P.BARREL, Vector2(1232, 124), "Barrel")
	_b._prop(Builder.P.BARREL, Vector2(1248, 124), "Barrel")
	for lamp: Vector2 in CORRIDOR_LAMPS:
		_lamp(lamp)
	_b._light("moon_light", Vector2(640, 300), "Moon")
	_door_with_spawn(CORRIDOR_DOOR, YARD, &"from_corridor", "from_yard", "Yard")
	var guard: Node2D = _enemy(GUARD_SCENE, GUARD_PATROL[0], "Guard")
	if guard != null:
		_set_checked(guard, &"feed_consequence", GUARD_FEED_CONSEQUENCE)
		_set_checked(guard, &"defeat_consequence", GUARD_DEFEAT_CONSEQUENCE)
		_set_checked(guard, &"patrol_points", PackedVector2Array(GUARD_PATROL))
		_set_checked(guard, &"start_facing", GUARD_START_FACING)
		_set_checked(guard, &"alarm_radius", CORRIDOR_ALARM_RADIUS)
	var brawler: Node2D = _enemy(BRAWLER_SCENE, CORRIDOR_BRAWLER, "Brawler")
	if brawler != null:
		_set_checked(brawler, &"leash_range", CORRIDOR_BRAWLER_LEASH)
	return location


## Paints every cell from row kinds, as the yard does. `wall_kind` 0 masonry, 1 brick.
func _paint_rows(rows: Array[String], columns: int, wall_kind: int) -> void:
	for y: int in rows.size():
		for x: int in columns:
			_b._paint(Vector2i(x, y), rows[y], wall_kind, 0)


## A free-standing masonry pillar, `width` tiles wide and two tall, solid on `world` like every wall tile.
func _pillar(top_left: Vector2i, width: int) -> void:
	for dx: int in width:
		_b._walls.set_cell(top_left + Vector2i(dx, 0), 0, _b._atlas(Builder.S.MASONRY_TOP))
		_b._walls.set_cell(top_left + Vector2i(dx, 1), 0, _b._atlas(Builder.S.MASONRY_BASE))


func _lamp(feet: Vector2) -> void:
	_b._prop(Builder.P.LAMP_POST, feet, "LampPost")
	_b._light("lamp_light", feet + Vector2(0, -30), "Lamp")


## A door prop and its Door on `threshold`, leading to `target_spawn` in `target`, and this location's spawn
## `own_spawn` in front of it.
func _door_with_spawn(threshold: Vector2, target: StringName, target_spawn: StringName, own_spawn: String,
		label: String) -> void:
	_b._prop(Builder.P.DOOR, threshold, label + "Door")
	_b._door(threshold, target, target_spawn, "DoorTo" + label)
	_b._spawn(own_spawn, threshold + SPAWN_DROP, Vector2i.DOWN)


## An enemy instance under Sorted, feet at `feet`, recording FEED_CONSEQUENCE when fed on; null (nothing
## placed) while its scene is missing.
func _enemy(scene_path: String, feet: Vector2, node_name: String) -> Node2D:
	if scene_path in _missing_scenes:
		return null
	var enemy := _b._instance(scene_path) as Node2D
	if enemy == null:
		_b._fail("%s is not a Node2D scene" % scene_path)
		return null
	enemy.position = feet
	_set_checked(enemy, &"feed_consequence", FEED_CONSEQUENCE)
	_b._add(_b._sorted, enemy, node_name)
	return enemy


## Sets an export and fails the build when the scene has no such property (a renamed export would otherwise
## be dropped silently).
func _set_checked(node: Node, property: StringName, value: Variant) -> void:
	node.set(property, value)
	if node.get(property) != value:
		_b._fail("%s has no export %s" % [node.scene_file_path, property])
