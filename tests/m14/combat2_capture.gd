extends Node2D
## M14 Addendum 2 (agent B): captures of the claw combo, a feed and an enemy's hit reaction with the real player,
## guard and brawler scenes, their frames and the real CombatFeedback, on a plain Stone 1 floor (no location
## lighting). Not a test suite; touches no user data (test save and settings paths first; nothing here saves). Run it
## only hidden and silent:
##   python tools/qa/hidden_run.py --timeout 120 -- --path . --scene res://tests/m14/combat2_capture.tscn --
##       --out=<absolute dir>
## Writes <out>/combat2_<shot>.png (640x360: a 160x90 view at 4x; the tree is paused for each shot) and prints COMBAT2_CAPTURE <file> per image, then
## COMBAT2_CAPTURE_DONE and quits (exit 0; 1 on a failure).

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const GUARD_SCENE: PackedScene = preload("res://actors/enemies/guard.tscn")
const BRAWLER_SCENE: PackedScene = preload("res://actors/enemies/brawler.tscn")
const GUARD_FRAMES: SpriteFrames = preload("res://actors/enemies/sable_quay_guard_frames.tres")
const KEEPER_FRAMES: SpriteFrames = preload("res://actors/enemies/sable_hold_keeper_frames.tres")
const FLOOR := Color("#2A2C33")  # Stone 1
const CENTRE := Vector2(160, 90)

var _out: String = ""
var _stage: Node2D = null
var _failed: bool = false
var _camera: Camera2D = null


func _init() -> void:
	SaveManager.save_dir = "user://test_saves/m14b_combat2_capture"
	Audio.settings_path = "user://test_settings/m14b_combat2_capture.cfg"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the shots pause the tree; this harness keeps running
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	if _out.is_empty():
		push_error("combat2_capture: --out=<dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	var feedback := CombatFeedback.new()
	feedback.camera_path = NodePath()
	add_child(feedback)
	_camera = Camera2D.new()
	_camera.position = CENTRE
	_camera.zoom = Vector2(4, 4)
	add_child(_camera)
	await _claw_shots()
	await _feed_shots()
	print("COMBAT2_CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


## The claw combo: each phase of a swing to the right and down (alone, so the frames and trails read clean), the
## heavy third; then a swing into a hold keeper for the impact (rake, flecks, hit flash) and its flinch. Each shot
## pauses the tree on the frame its condition first holds, so it shows exactly that frame.
func _claw_shots() -> void:
	var adrian := _adrian(CENTRE, Vector2i.RIGHT)
	var melee := adrian.get_node(^"Melee") as PlayerMelee
	await _frames(4)
	await _tap(&"attack")
	await _until(func() -> bool: return melee.combo.phase() == MeleeCombo.PHASE_ANTICIPATION, 10)
	await _capture("claw_1_anticipation")
	await _until(_striking.bind(melee, 1), 20)
	await _capture("claw_1_strike")
	await _until(func() -> bool: return melee.combo.phase() == MeleeCombo.PHASE_FOLLOW, 20)
	await _frames(1)
	await _capture("claw_1_follow_through")
	await _tap(&"attack")
	await _until(_striking.bind(melee, 2), 30)
	await _capture("claw_2_strike")
	await _tap(&"attack")
	await _until(_striking.bind(melee, 3), 40)
	await _capture("claw_3_heavy_strike")
	_reset()
	adrian = _adrian(CENTRE + Vector2(0, -8), Vector2i.DOWN)
	melee = adrian.get_node(^"Melee") as PlayerMelee
	await _frames(4)
	await _tap(&"attack")
	await _until(func() -> bool: return melee.combo.phase() == MeleeCombo.PHASE_ANTICIPATION, 10)
	await _capture("claw_down_anticipation")
	await _until(_striking.bind(melee, 1), 20)
	await _capture("claw_down_strike")
	await _until(func() -> bool: return melee.combo.phase() == MeleeCombo.PHASE_FOLLOW, 20)
	await _frames(1)
	await _capture("claw_down_follow_through")
	# The impact and the hit reaction.
	_reset()
	var keeper := _keeper(CENTRE + Vector2(18, 0))
	adrian = _adrian(CENTRE, Vector2i.RIGHT)
	await _frames(2)
	await _tap(&"attack")
	var full: int = keeper.get_health().maximum
	await _until(func() -> bool: return keeper.get_health().current < full, 20)
	await _frames(1)
	await _capture("claw_impact")
	_check(keeper.get_visuals().is_flinching(), "the keeper flinches")
	await _frames(5)
	await _capture("claw_enemy_flinch")


## A takedown feed on an unaware guard from behind: the grab, the bite, the drink and the gain.
func _feed_shots() -> void:
	_reset()
	var guard := _guard(CENTRE + Vector2(8, 0), Vector2.RIGHT)
	var adrian := _adrian(CENTRE - Vector2(4, 0), Vector2i.RIGHT)
	var embrace := adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace
	await _frames(20)
	_check(guard.get_feedable().can_feed(), "the guard is open to a takedown")
	await _tap(&"feed")
	await _until(func() -> bool: return adrian.get_state() == Player.State.FEED, 10)
	await _capture("feed_1_grab")
	await _until(embrace.is_flashing, 10)
	await _frames(1)
	await _capture("feed_2_bite")
	await _frames(12)
	await _capture("feed_3_drink")
	await _until(func() -> bool: return adrian.get_state() != Player.State.FEED, 60)
	await _frames(2)
	await _capture("feed_4_gain")
	await _frames(8)
	await _capture("feed_5_after")


## Swing `step` is in its strike with the trail past half its sweep.
static func _striking(melee: PlayerMelee, step: int) -> bool:
	if melee.combo.step != step or melee.combo.phase() != MeleeCombo.PHASE_STRIKE:
		return false
	var span: Array[float] = melee.trail_span()
	return span.size() == 2 and span[1] > 0.5


func _guard(at: Vector2, facing: Vector2) -> Guard:
	var made: Guard = GUARD_SCENE.instantiate()
	made.position = at
	made.start_facing = facing
	made.frames = GUARD_FRAMES
	_stage_node().add_child(made)
	return made


func _keeper(at: Vector2) -> Enemy:
	var made: Enemy = BRAWLER_SCENE.instantiate()
	made.position = at
	made.frames = KEEPER_FRAMES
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
		_stage.process_mode = Node.PROCESS_MODE_PAUSABLE  # paused for each shot
		_stage.y_sort_enabled = true
		var ground := ColorRect.new()
		ground.color = FLOOR
		ground.size = Vector2(400, 260)
		ground.position = Vector2(-40, -30)
		ground.z_index = -10
		_stage.add_child(ground)
		add_child(_stage)
	return _stage


func _reset() -> void:
	if _stage != null:
		_stage.free()
		_stage = null


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(done: Callable, limit: int) -> void:
	for i: int in limit:
		if bool(done.call()):
			return
		await get_tree().physics_frame
	_check(false, "a condition within %d frames" % limit)


## Pauses the tree (so the shot shows this physics frame's state), saves the frame, resumes.
func _capture(shot: String) -> void:
	get_tree().paused = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path := _out.path_join("combat2_%s.png" % shot)
	var error := get_viewport().get_texture().get_image().save_png(path)
	_check(error == OK, "saved %s" % path)
	print("COMBAT2_CAPTURE %s" % path)
	get_tree().paused = false


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("combat2_capture: not %s" % what)
