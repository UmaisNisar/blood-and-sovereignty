extends Node
## Screenshots of the M7 Senses, journal and debug menu at 640×360, in a real window (headless can't render),
## in the real Main, with Main's own EnhancedSenses node and Journal (added here only if main.tscn lacks them).
## The journal and the debug menu's quest page read fixture quests (a fake Quests) and
## fixture items; nothing is saved.
##
##   & $env:GODOT_BIN --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m7/ui_capture.tscn -- --capture=<absolute dir>
##
## Each shot is saved at 1× and as a ×3 nearest-neighbour copy (`<name>_x3.png`). Prints `CAPTURE <path>` per
## shot and a `PIXEL_CHECK` line (a UI-layer probe must keep its exact colour with Senses on while the world
## dims) and a `RIM_CHECK` line per occlusion shot (the page's rim hidden while Adrian stands on it, shown when
## he steps off), then `CAPTURE_DONE`. Exit 0 done, 1 a shot or the pixel check failed, 2 bad arguments.

const FakeQuests := preload("res://tests/m7/fixtures/ui_fake_quests.gd")
const Fixtures := preload("res://tests/m7/fixtures/ui_quest_fixtures.gd")
const MAIN_SCENE := "res://core/main/main.tscn"
const JOURNAL_SCENE := "res://ui/journal/journal.tscn"
const ZOOM := 3
const TIMEOUT_FRAMES := 600
## Senses fully faded in, rims pulsing and particles risen (M3 waited the same).
const SETTLE_FRAMES := 60
const PROBE_COLOR := Color("#E8DCC4")
const PROBE_RECT := Rect2i(624, 4, 8, 8)

var _dir: String = ""
var _failed: bool = false
var _main: Node
var _senses: EnhancedSenses
var _quests: FakeQuests
## The last shot, at 1×.
var _last: Image = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_dir = arg.trim_prefix("--capture=")
	if _dir.is_empty():
		printerr("ui_capture: --capture=<absolute dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_senses = _main.get_node_or_null(^"EnhancedSenses") as EnhancedSenses
	if _senses == null:
		_senses = EnhancedSenses.new()
		_senses.name = "EnhancedSenses"
		_main.add_child(_senses)
	_quests = _fixture_quests()
	add_child(_quests)
	var journal := _main.get_node_or_null(^"UI/Journal") as Journal
	if journal == null:
		journal = (load(JOURNAL_SCENE) as PackedScene).instantiate() as Journal
		_main.get_node(^"UI").add_child(journal)
	journal.quests = _quests
	journal.item_registry = Fixtures.items()
	var debug := _main.get_node_or_null(^"UI/DebugMenu") as DebugMenu
	if debug != null:
		debug.quests = _quests
		debug.quest_registry = _quests.registry
	add_child(_main)
	await _settled()

	# The street: Adrian beside the notebook (an ordinary clue with a SensesHighlight).
	await _stand(Vector2(472, 160), Vector2i.RIGHT)
	await _shot("m7_street_senses_off.png")
	var street_off: Image = _last
	await _act(EnhancedSenses.ACTION)
	await _frames(SETTLE_FRAMES)
	await _shot("m7_street_senses_on.png")
	var street_on: Image = _last
	await _act(EnhancedSenses.ACTION)
	await _frames(30)

	# The study: the letter (a highlight) and the torn page that exists only under Senses (SensesReveal).
	SceneRouter.go_to(&"loc_demo_study", &"from_street")
	await _settled()
	# Adrian beside the page (in reach, not covering it).
	await _stand(Vector2(222, 138), Vector2i.UP)
	await _shot("m7_study_senses_off.png")
	await _act(EnhancedSenses.ACTION)
	await _frames(SETTLE_FRAMES)
	await _shot("m7_study_senses_on.png")
	# Adrian standing on the page: its rim (drawn above the whole world) is hidden while his body covers it, and
	# back as soon as he steps off.
	await _stand(Vector2(206, 138), Vector2i.UP)
	await _frames(10)
	await _shot("m7_study_senses_on_rim_over_adrian.png")
	_rim_check("on the page", false)
	await _stand(Vector2(222, 138), Vector2i.UP)
	await _frames(10)
	await _shot("m7_study_senses_on_adrian_stepped_off.png")
	_rim_check("stepped off", true)
	await _pixel_check(street_off, street_on)

	# The journal: opening it turns Senses off (a menu opened).
	for id: StringName in [Fixtures.ITEM_KEY, Fixtures.ITEM_LETTER, Fixtures.ITEM_GLOVE]:
		GameState.add_item(id)
	await _act(Journal.ACTION)
	await _frames(20)
	await _shot("m7_journal.png")
	await _act(&"interact")
	await _act(&"move_down")
	await _act(&"move_down")
	await _shot("m7_journal_details_scrolled.png")
	await _act(&"interact")
	await _act(&"move_down")
	await _act(&"move_down")
	await _shot("m7_journal_completed_quest.png")
	await _act(&"move_down")
	await _shot("m7_journal_completed_one_route.png")
	# The same quest still active with no route recorded: both routes' open objectives are its options.
	_quests.set_status(Fixtures.Q_FORK, QuestStatus.ACTIVE)
	_quests.set_approach(Fixtures.Q_FORK, &"")
	_quests.set_done(Fixtures.Q_FORK, [&"obj_find"])
	_quests.notify()
	await _shot("m7_journal_active_options.png")
	await _act(&"cancel")
	await _frames(2)

	# The debug menu's quest page.
	if debug != null:
		await _act(DebugMenu.TOGGLE_ACTION)
		debug.show_page(DebugMenu.Page.QUESTS)
		await _shot("m7_debug_quests.png")
		debug.show_page(DebugMenu.Page.WORLD)
		await _shot("m7_debug_world_items.png")
		await _act(DebugMenu.TOGGLE_ACTION)
	print("CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)



## Lantern and seal active (one objective done), river and the forked quest completed, ash failed, the fifth
## never started.
func _fixture_quests() -> FakeQuests:
	var quests := FakeQuests.new()
	quests.registry = Fixtures.quests()
	quests.set_status(Fixtures.Q_LANTERN, QuestStatus.ACTIVE)
	quests.set_status(Fixtures.Q_SEAL, QuestStatus.ACTIVE)
	quests.set_status(Fixtures.Q_RIVER, QuestStatus.COMPLETED)
	quests.set_status(Fixtures.Q_ASH, QuestStatus.FAILED)
	quests.set_done(Fixtures.Q_LANTERN, [&"obj_ask"])
	quests.set_done(Fixtures.Q_RIVER, [&"obj_map"])
	quests.set_approach(Fixtures.Q_LANTERN, Fixtures.APPROACH_IDS[1])
	# Completed by one route: the other route's open objective must not be listed.
	quests.registry.quests.append(Fixtures.forked_quest())
	quests.set_status(Fixtures.Q_FORK, QuestStatus.COMPLETED)
	quests.set_approach(Fixtures.Q_FORK, Fixtures.APPROACH_IDS[1])
	quests.set_done(Fixtures.Q_FORK, [&"obj_find", &"obj_force", &"obj_settle"])
	return quests


## With Senses fully on, a probe on the UI layer keeps its exact colour, and the world (everything outside
## the probe) is darker on average than with Senses off.
func _pixel_check(world_off: Image, world_on: Image) -> void:
	var probe := ColorRect.new()
	probe.color = PROBE_COLOR
	probe.position = Vector2(PROBE_RECT.position)
	probe.size = Vector2(PROBE_RECT.size)
	_main.get_node(^"UI").add_child(probe)
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var centre: Vector2i = PROBE_RECT.get_center()
	var ui_pixel: Color = image.get_pixelv(centre)
	probe.queue_free()
	var ui_ok: bool = _same(ui_pixel, PROBE_COLOR) and _senses.get_strength() == 1.0
	var off_luma: float = _mean_luma(world_off)
	var on_luma: float = _mean_luma(world_on)
	var world_ok: bool = on_luma < off_luma * 0.9
	print("PIXEL_CHECK senses=%.2f ui_probe=%s expected=%s ui_ok=%s world_luma_off=%.1f world_luma_on=%.1f world_ok=%s"
			% [_senses.get_strength(), ui_pixel.to_html(false), PROBE_COLOR.to_html(false), ui_ok, off_luma, on_luma,
			world_ok])
	if not ui_ok or not world_ok:
		_failed = true


## The torn page's rim (the study's SensesReveal clue) must be `shown`.
func _rim_check(step: String, shown: bool) -> void:
	var location: Location = SceneRouter.current_location()
	var reveal: Node = location.get_node_or_null(^"FloorProps/SensesPage/SensesReveal") if location != null else null
	var rims: Array[SensesRim] = _senses.get_rims(reveal) if reveal != null else []
	var visible_now: bool = not rims.is_empty() and rims[0].rim.visible
	var ok: bool = not rims.is_empty() and visible_now == shown
	print("RIM_CHECK %s rim_visible=%s expected=%s ok=%s" % [step, visible_now, shown, ok])
	if not ok:
		_failed = true


func _same(a: Color, b: Color) -> bool:
	return a.r8 == b.r8 and a.g8 == b.g8 and a.b8 == b.b8


func _mean_luma(image: Image) -> float:
	var total: float = 0.0
	var count: int = 0
	for y: int in range(0, image.get_height(), 2):
		for x: int in range(0, image.get_width(), 2):
			var c: Color = image.get_pixel(x, y)
			total += (0.299 * c.r8 + 0.587 * c.g8 + 0.114 * c.b8)
			count += 1
	return total / float(count)


## Puts the player at `feet` facing `facing`, snaps the camera and lets the prompt update.
func _stand(feet: Vector2, facing: Vector2i) -> void:
	var player := _player()
	if player == null:
		printerr("ui_capture: no player")
		_failed = true
		return
	player.place_at(feet, facing)
	(_main.get_node(^"World/WorldCamera") as WorldCamera).snap_to_target()
	for i: int in 6:
		await get_tree().physics_frame
	await _frames(2)


func _player() -> Player:
	var location: Location = SceneRouter.current_location()
	if location == null:
		return null
	for child: Node in location.get_sorted_root().get_children():
		if child is Player:
			return child as Player
	return null


func _settled() -> void:
	for i: int in TIMEOUT_FRAMES:
		await get_tree().process_frame
		if SceneRouter.current_location() != null and not SceneRouter.is_transitioning():
			break
	await _frames(4)


## One tap of `action` in a later frame, then a frame for it to show.
func _act(action: StringName) -> void:
	await _frames(1)
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_tree().root.push_input(event)
	var release := InputEventAction.new()
	release.action = action
	get_tree().root.push_input(release)
	await _frames(2)


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _shot(file_name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	_last = image
	var path: String = _dir.path_join(file_name)
	var big: Image = image.duplicate()
	big.resize(image.get_width() * ZOOM, image.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	var ok: bool = image.save_png(path) == OK
	ok = big.save_png(path.get_basename() + "_x%d.png" % ZOOM) == OK and ok
	if not ok:
		printerr("ui_capture: could not save %s" % path)
		_failed = true
		return
	print("CAPTURE %s %dx%d" % [path, image.get_width(), image.get_height()])
