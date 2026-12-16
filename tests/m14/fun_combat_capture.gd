extends Node2D
## M14 §4G F1 (agent F1): captures of the combat, feeding and Veil feel changes with the real player, keeper and guard
## scenes, their frames and the real CombatFeedback, on a plain Stone 1 floor (no location lighting). Not a test suite;
## touches no user data (test save and settings paths first; nothing here saves). Run it only hidden and silent:
##   python tools/qa/hidden_run.py --timeout 180 -- --path . --scene res://tests/m14/fun_combat_capture.tscn --
##       --out=<absolute dir>
## Writes <out>/fun_<shot>.png (640x360: a 160x90 view at 4x; the tree is paused for each shot) and prints
## FUN_CAPTURE <file> per image, then FUN_CAPTURE_DONE and quits (exit 0; 1 on a failure). Shots:
## - the four hits on a hold keeper: a light flinch, the staggering hit (ring), the killing hit (streaks);
## - the death: reeling, landed (dust), lying; the drained guard: sagging, lying pale; both bodies side by side;
## - a keeper's wind-up at its start and in its last moment, its strike's slash, the opening after it;
## - Blood Veil through a keeper's strike (the mist parting); a feed on a staggered keeper torn off by a second.

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const GUARD_SCENE: PackedScene = preload("res://actors/enemies/guard.tscn")
const BRAWLER_SCENE: PackedScene = preload("res://actors/enemies/brawler.tscn")
const GUARD_FRAMES: SpriteFrames = preload("res://actors/enemies/sable_quay_guard_frames.tres")
const KEEPER_FRAMES: SpriteFrames = preload("res://actors/enemies/sable_hold_keeper_frames.tres")
const FLOOR := Color("#2A2C33")  # Stone 1
const CENTRE := Vector2(160, 90)
const S := EnemyBrain.State

var _out: String = ""
var _stage: Node2D = null
var _failed: bool = false
var _camera: Camera2D = null


func _init() -> void:
	SaveManager.save_dir = "user://test_saves/m14_fun_combat_capture"
	Audio.settings_path = "user://test_settings/m14_fun_combat_capture.cfg"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	if _out.is_empty():
		push_error("fun_combat_capture: --out=<dir> is required")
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
	await _hit_shots()
	await _fall_shots()
	await _telegraph_shots()
	await _veil_shot()
	await _feed_break_shot()
	print("FUN_CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


## A light hit, the staggering hit and the killing hit, each a few frames after it lands; then the death's fall.
func _hit_shots() -> void:
	for shot: Array in [["hit_1_light_flinch", 50], ["hit_2_stagger_ring", 20], ["hit_3_kill_streaks", 5]]:
		_reset()
		var keeper := _keeper(CENTRE + Vector2(16, 0))
		var adrian := _adrian(CENTRE, Vector2i.RIGHT)
		await _frames(3)
		keeper.get_health().debug_set_current(shot[1] as int)
		var before: int = keeper.get_health().current
		await _tap(&"attack")
		await _until(func() -> bool: return keeper.get_health().current < before or keeper.is_defeated(), 20)
		await _frames(5)  # past the 0.08 s white hit flash
		await _capture(shot[0] as String)
		if keeper.is_defeated():
			await _until(func() -> bool: return not keeper.get_visuals().is_falling(), 30)
			await _capture("death_1_landed_dust")
			await _frames(20)
			await _capture("death_2_lying")
		adrian.queue_free()


## A takedown on an unaware guard: the victim sags and lies pale; then a dead keeper and a drained guard together.
func _fall_shots() -> void:
	_reset()
	var guard := _guard(CENTRE + Vector2(8, 0), Vector2.RIGHT)
	var adrian := _adrian(CENTRE - Vector2(4, 0), Vector2i.RIGHT)
	await _frames(20)
	_check(guard.get_feedable().can_feed(), "the guard is open to a takedown")
	await _tap(&"feed")
	await _until(func() -> bool: return guard.is_defeated(), 90)
	await _frames(8)
	await _capture("drained_1_sagging")
	await _until(func() -> bool: return not guard.get_visuals().is_falling(), 40)
	await _frames(30)
	await _capture("drained_2_lying_pale")
	adrian.position += Vector2(0, 30)
	var keeper := _keeper(CENTRE + Vector2(-30, 0))
	await _frames(2)
	keeper.get_health().take_damage(DamageInfo.make(keeper.get_health().current, Vector2.LEFT, 0.0, DamageInfo.MELEE))
	await _until(func() -> bool: return not keeper.get_visuals().is_falling(), 40)
	await _frames(20)
	await _capture("bodies_dead_left_drained_right")
	# QA S3: the same two bodies at game size (1×, the 640×360 canvas) and at 3×.
	for zoom: int in [1, 3]:
		_camera.zoom = Vector2(zoom, zoom)
		_camera.position = CENTRE + Vector2(-15, 0)
		await _frames(2)
		await _capture("bodies_%dx_dead_left_drained_right" % zoom)
	_camera.zoom = Vector2(4, 4)
	_camera.position = CENTRE


## A keeper winds up on Adrian (unhurt: the shots only look): the outline, its last moment, the slash, the opening.
func _telegraph_shots() -> void:
	_reset()
	var keeper := _keeper(CENTRE + Vector2(16, 0))
	var adrian := _adrian(CENTRE, Vector2i.RIGHT)
	adrian.get_health().set_invulnerable(&"capture", true)
	await _until(func() -> bool: return keeper.get_state() == S.WIND_UP, 60)
	await _frames(2)
	await _capture("enemy_1_windup")
	await _until(func() -> bool: return keeper.get_telegraph().is_late(), 40)
	await _capture("enemy_2_windup_last_moment")
	await _until(func() -> bool: return keeper.get_state() == S.ATTACK, 20)
	await _capture("enemy_3_strike_slash")
	await _until(func() -> bool: return keeper.get_state() == S.RECOVER, 20)
	await _frames(2)
	await _capture("enemy_4_opening")


## Blood Veil through a keeper's strike: the shot is taken the frame the mist parts.
func _veil_shot() -> void:
	_reset()
	var keeper := _keeper(CENTRE + Vector2(14, 0))
	var adrian := _adrian(CENTRE - Vector2(8, 0), Vector2i.RIGHT)
	var veil := adrian.get_node(^"BloodVeil") as BloodVeil
	var parted: Array[bool] = [false]
	veil.evaded.connect(func(_at: Vector2) -> void: parted[0] = true)
	await _until(func() -> bool: return keeper.get_state() == S.WIND_UP and keeper.get_brain().time_left() < 0.05, 90)
	Input.action_press(&"move_right")
	await _tap(&"dash")
	Input.action_release(&"move_right")
	await _until(func() -> bool: return parted[0], 30)
	await _frames(2)
	await _capture("veil_evade_mist_parts")


## A feed on a staggered keeper, torn off by a second keeper's strike: the stream snapping.
func _feed_break_shot() -> void:
	_reset()
	var prey := _keeper(CENTRE + Vector2(12, 0))
	var other := _keeper(CENTRE + Vector2(-14, 0))
	other.process_mode = Node.PROCESS_MODE_DISABLED
	var adrian := _adrian(CENTRE, Vector2i.RIGHT)
	var embrace := adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace
	var snapped: Array[bool] = [false]
	embrace.broken.connect(func(_at: Vector2) -> void: snapped[0] = true)
	await _frames(3)
	var blow := DamageInfo.make(40, Vector2.RIGHT, 0.0, DamageInfo.MELEE)
	prey.get_health().take_damage(blow)
	prey.get_hurtbox().hit_received.emit(blow)
	await _frames(3)
	await _tap(&"feed")
	await _until(embrace.is_flashing, 20)
	await _frames(6)
	await _capture("feed_1_struggling_fighter")
	other.process_mode = Node.PROCESS_MODE_INHERIT
	other.get_brain().engage()
	await _until(func() -> bool: return snapped[0], 120)
	await _frames(2)
	await _capture("feed_2_torn_off")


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
		_stage.process_mode = Node.PROCESS_MODE_PAUSABLE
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
	for child: Node in get_children():
		if child is CombatFeedback:
			for fx: Node in child.get_children():
				fx.queue_free()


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


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("fun_combat_capture: failed: %s" % what)


## Pauses the tree (so the shot shows this physics frame's state), saves the frame, resumes.
func _capture(shot: String) -> void:
	get_tree().paused = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path := _out.path_join("fun_%s.png" % shot)
	var error := get_viewport().get_texture().get_image().save_png(path)
	_check(error == OK, "saved %s" % path)
	print("FUN_CAPTURE %s" % path)
	get_tree().paused = false
