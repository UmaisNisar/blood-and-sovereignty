extends Node2D
## M14 combat (agent B): captures of the enemy visual language and Blood Veil with the real player, guard and
## brawler scenes and agent A2's frames, on a plain Night 2 floor (no location lighting). Not a test suite; touches
## no user data (test save and settings paths first; nothing here saves). Run it only hidden and silent:
##   python tools/qa/hidden_run.py --timeout 120 -- --path . --scene res://tests/m14/combat_capture.tscn --
##       --out=<absolute dir>
## Writes <out>/combat_<shot>.png (640x360: a 320x180 view at 2x) and prints COMBAT_CAPTURE <file> per image,
## then COMBAT_CAPTURE_DONE and quits (exit 0; 1 on a failure).

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const GUARD_SCENE: PackedScene = preload("res://actors/enemies/guard.tscn")
const BRAWLER_SCENE: PackedScene = preload("res://actors/enemies/brawler.tscn")
const GUARD_FRAMES: SpriteFrames = preload("res://actors/enemies/sable_quay_guard_frames.tres")
const KEEPER_FRAMES: SpriteFrames = preload("res://actors/enemies/sable_hold_keeper_frames.tres")
const FLOOR := Color("#2A2C33")  # Stone 1
const CENTRE := Vector2(160, 100)

var _out: String = ""
var _stage: Node2D = null
var _failed: bool = false


func _init() -> void:
	SaveManager.save_dir = "user://test_saves/m14_combat_capture"
	Audio.settings_path = "user://test_settings/m14_combat_capture.cfg"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	if _out.is_empty():
		push_error("combat_capture: --out=<dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	var camera := Camera2D.new()
	camera.position = CENTRE
	camera.zoom = Vector2(2, 2)
	add_child(camera)
	await _shots()
	print("COMBAT_CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


func _shots() -> void:
	# 1. Calm: a guard at its post looking around (cone, Night 7), a keeper with its ring as Adrian nears.
	var guard := _guard(Vector2(90, 100), Vector2.RIGHT)
	_keeper(Vector2(230, 90))
	_adrian(Vector2(230, 200), Vector2i.UP)
	await _frames(50)
	await _capture("calm")
	# 2. Suspicious: Adrian in the guard's cone; the cone fills, "?" and the lean.
	_reset()
	guard = _guard(Vector2(110, 100), Vector2.RIGHT)
	_adrian(Vector2(176, 100), Vector2i.LEFT)
	await _frames(30)
	_check(guard.get_alert() == GuardAlert.Alert.SUSPICIOUS, "the guard is suspicious")
	await _capture("suspicious")
	# 3. Alert: alarmed and running at him; the keeper's "!" when it notices him.
	await _frames(40)
	_keeper(Vector2(250, 140))
	await _frames(20)
	_check(guard.get_alert() == GuardAlert.Alert.ALARMED, "the guard is alarmed")
	await _capture("alert")
	# 4. The takedown cue: behind an unaware guard, in reach.
	_reset()
	guard = _guard(Vector2(160, 100), Vector2.RIGHT)
	var adrian := _adrian(Vector2(146, 100), Vector2i.RIGHT)
	await _frames(20)
	_check((adrian.get_node(^"TakedownCue") as TakedownCue).get_target() == guard, "the takedown cue is up")
	await _capture("takedown")
	# 5. Blood Veil: dissolve, cloud, reform, then the cooldown ring.
	_reset()
	adrian = _adrian(Vector2(110, 110), Vector2i.RIGHT)
	await _frames(10)
	Input.action_press(&"dash")
	await _frames(2)
	Input.action_release(&"dash")
	await _capture("veil_1")
	await _frames(4)
	await _capture("veil_2")
	await _frames(5)
	await _capture("veil_3")
	await _frames(40)
	await _capture("veil_ring")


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


func _capture(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("combat_%s.png" % shot)
	var error := get_viewport().get_texture().get_image().save_png(path)
	_check(error == OK, "saved %s" % path)
	print("COMBAT_CAPTURE %s" % path)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("combat_capture: not %s" % what)
