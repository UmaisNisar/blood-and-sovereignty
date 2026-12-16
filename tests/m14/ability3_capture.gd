extends Node2D
## M14 plan §4C G4 (agent A2): capture sheets of Adrian's three redesigned abilities with the real player, guard and
## brawler scenes and the real EnhancedSenses. Not a test suite; touches no user data (test save and settings paths
## first; nothing here saves). Run it only hidden and silent:
##   python tools/qa/hidden_run.py --timeout 180 -- --path . --scene res://tests/m14/ability3_capture.tscn --
##       --out=<absolute dir>
## Writes, into <out>:
## - veil_<n>.png and veil_sheet.png: the dissolve and burst, the cloud gliding in its mist, the reform gathering,
##   the arrival (a 160x90 view at 4x, the tree paused for each shot);
## - feed_<n>.png and feed_sheet.png: the grab, the bite, a gulp, the drained target, the release, after;
## - senses_<n>.png and senses_sheet.png at 1x (640x360, the whole view, on the docks atlas so the look is judged
##   on real colours): off, the ripple early and late, fully on.
## Prints ABILITY3_CAPTURE <file> per image, then ABILITY3_CAPTURE_DONE and quits (exit 0; 1 on a failure).

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const GUARD_SCENE: PackedScene = preload("res://actors/enemies/guard.tscn")
const GUARD_FRAMES: SpriteFrames = preload("res://actors/enemies/sable_quay_guard_frames.tres")
const BACKDROP: Texture2D = preload("res://assets/environment/slice_docks_tiles.png")
const FLOOR := Color("#2A2C33")  # Stone 1
const CENTRE := Vector2(160, 90)

var _out: String = ""
var _stage: Node2D = null
var _failed: bool = false
var _camera: Camera2D = null
var _shots: Dictionary[String, Array] = {}


func _init() -> void:
	SaveManager.save_dir = "user://test_saves/m14c_ability3_capture"
	Audio.settings_path = "user://test_settings/m14c_ability3_capture.cfg"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	if _out.is_empty():
		push_error("ability3_capture: --out=<dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_camera = Camera2D.new()
	add_child(_camera)
	await _veil_shots()
	await _feed_shots()
	await _senses_shots()
	print("ABILITY3_CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


func _veil_shots() -> void:
	_zoom(4)
	_reset()
	var adrian := _adrian(CENTRE - Vector2(40, 0), Vector2i.RIGHT)
	var veil := adrian.get_node(^"BloodVeil") as BloodVeil
	await _frames(6)
	await _tap(&"dash")
	await _until(func() -> bool: return veil.rules.progress() >= 0.12, 20)
	await _capture("veil", "1_dissolve")
	await _until(func() -> bool: return veil.rules.progress() >= 0.42, 20)
	await _capture("veil", "2_glide")
	await _until(func() -> bool: return veil.rules.progress() >= 0.72, 20)
	await _capture("veil", "3_reform")
	await _until(func() -> bool: return adrian.get_state() != Player.State.DASH, 20)
	await _frames(1)
	await _capture("veil", "4_arrived")
	await _frames(40)
	await _capture("veil", "5_cooldown_ring")
	_sheet("veil", 3)


func _feed_shots() -> void:
	_zoom(4)
	_reset()
	var guard := _guard(CENTRE + Vector2(8, 0), Vector2.RIGHT)
	var adrian := _adrian(CENTRE - Vector2(4, 0), Vector2i.RIGHT)
	var embrace := adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace
	var feeding := adrian.get_node(^"Feeding") as FeedingAbility
	await _frames(20)
	_check(guard.get_feedable().can_feed(), "the guard is open to a takedown")
	await _tap(&"feed")
	await _until(func() -> bool: return adrian.get_state() == Player.State.FEED, 10)
	await _capture("feed", "1_grab")
	await _until(embrace.is_flashing, 10)
	await _frames(1)
	await _capture("feed", "2_bite")
	await _until(func() -> bool: return FeedingEmbrace.is_gulp(feeding.elapsed()), 40)
	await _frames(1)
	await _capture("feed", "3_gulp")
	await _until(embrace.is_draining, 40)
	await _frames(3)
	await _capture("feed", "4_drained")
	await _until(embrace.is_releasing, 40)
	await _frames(2)
	await _capture("feed", "5_release")
	await _frames(12)  # H5: the restore pulse bursts out of him as the gain arrives
	await _capture("feed", "5b_restore_pulse")
	await _until(func() -> bool: return adrian.get_state() != Player.State.FEED, 40)
	await _frames(6)
	await _capture("feed", "6_after")
	_sheet("feed", 3)


func _senses_shots() -> void:
	_zoom(1)
	_reset()
	_camera.position = Vector2(320, 180)
	var backdrop := Sprite2D.new()
	backdrop.texture = BACKDROP
	backdrop.centered = false
	backdrop.position = Vector2(320, 180) - Vector2(BACKDROP.get_size()) * 0.5
	backdrop.z_index = -5
	_stage_node().add_child(backdrop)
	var adrian := _adrian(Vector2(320, 200), Vector2i.DOWN)
	_guard(Vector2(400, 210), Vector2.LEFT)
	_guard(Vector2(220, 170), Vector2.RIGHT)
	var senses := EnhancedSenses.new()
	senses.transition_check = func() -> bool: return false
	add_child(senses)
	await _frames(10)
	await _capture("senses", "1_off")
	senses.toggle()
	await _until(func() -> bool: return senses.get_pulse().current_radius() >= 40.0, 30)
	await _capture("senses", "2_ripple_early")
	await _until(func() -> bool: return senses.get_pulse().current_radius() >= 105.0, 30)
	await _capture("senses", "3_ripple_late")
	await _until(func() -> bool: return not senses.get_pulse().is_running() and senses.get_strength() >= 1.0, 60)
	await _frames(10)
	await _capture("senses", "4_on")
	_check(adrian.is_inside_tree(), "Adrian stayed")
	senses.queue_free()
	_sheet("senses", 2)


func _zoom(factor: int) -> void:
	_camera.zoom = Vector2(factor, factor)
	_camera.position = CENTRE


func _guard(at: Vector2, facing: Vector2) -> Guard:
	var made: Guard = GUARD_SCENE.instantiate()
	made.position = at
	made.start_facing = facing
	made.frames = GUARD_FRAMES
	_stage_node().add_child(made)
	return made


func _adrian(at: Vector2, facing: Vector2i) -> Player:
	var made: Player = PLAYER_SCENE.instantiate()
	_stage_node().add_child(made)
	made.place_at(at, facing)
	return made


func _stage_node() -> Node2D:
	if _stage == null:
		_stage = Node2D.new()
		_stage.name = "Stage"
		_stage.process_mode = Node.PROCESS_MODE_PAUSABLE
		_stage.y_sort_enabled = true
		var ground := ColorRect.new()
		ground.color = FLOOR
		ground.size = Vector2(800, 500)
		ground.position = Vector2(-80, -70)
		ground.z_index = -10
		_stage.add_child(ground)
		add_child(_stage)
	return _stage


func _reset() -> void:
	if _stage != null:
		_stage.free()
		_stage = null


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(done: Callable, limit: int) -> void:
	for i: int in limit:
		if bool(done.call()):
			return
		await get_tree().physics_frame
	_check(false, "a condition within %d frames" % limit)


## Pauses the tree (the shot shows this physics frame's state), saves the frame, resumes.
func _capture(ability: String, shot: String) -> void:
	get_tree().paused = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := _out.path_join("%s_%s.png" % [ability, shot])
	_check(image.save_png(path) == OK, "saved %s" % path)
	if not _shots.has(ability):
		_shots[ability] = []
	_shots[ability].append(image)
	print("ABILITY3_CAPTURE %s" % path)
	get_tree().paused = false


## One sheet of an ability's shots, `columns` wide, with a 4 px Night 1 gutter.
func _sheet(ability: String, columns: int) -> void:
	var images: Array = _shots.get(ability, [])
	if images.is_empty():
		return
	var size: Vector2i = (images[0] as Image).get_size()
	var rows: int = ceili(images.size() / float(columns))
	var sheet := Image.create_empty(columns * (size.x + 4), rows * (size.y + 4), false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#0B0E1A"))
	for i: int in images.size():
		var image := images[i] as Image
		image.convert(Image.FORMAT_RGBA8)
		var cell := Vector2i(i % columns, floori(i / float(columns)))
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, size), cell * (size + Vector2i(4, 4)))
	var path := _out.path_join("%s_sheet.png" % ability)
	_check(sheet.save_png(path) == OK, "saved %s" % path)
	print("ABILITY3_CAPTURE %s" % path)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("ability3_capture: failed: %s" % what)
