extends Node2D
## M14 §4D H6 (agent E): captures a stagger with the real enemy scenes and frames on a plain Stone 1 floor: a quay guard
## and a hold keeper side by side, at rest, at the impact, reeling (twice, swaying), recovering and recovered, and for
## comparison a light hit's flinch and a death. Not a test suite; touches no user data (test save and settings paths
## first; nothing here saves). Run it only hidden and silent:
##   python tools/qa/hidden_run.py --timeout 120 -- --path . --scene res://tests/m14/stagger_capture.tscn --
##       --out=<absolute dir>
## Writes <out>/stagger_<n>_<shot>.png (640x360: a 320x180 view at 2x), prints STAGGER_CAPTURE <file> per image, then
## STAGGER_CAPTURE_DONE and quits (exit 0; 1 on a failure).

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const GUARD_FRAMES := "res://actors/enemies/sable_quay_guard_frames.tres"
const KEEPER_FRAMES := "res://actors/enemies/sable_hold_keeper_frames.tres"
const CENTRE := Vector2(160, 100)

var _out: String = ""
var _failed: bool = false
var _shot: int = 0
var _world: World = null


func _init() -> void:
	SaveManager.save_dir = "user://test_saves/m14_stagger_capture"
	Audio.settings_path = "user://test_settings/m14_stagger_capture.cfg"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	if _out.is_empty():
		push_error("stagger_capture: --out=<dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	RenderingServer.set_default_clear_color(Color("#2A2C33"))
	var camera := Camera2D.new()
	camera.position = CENTRE
	camera.zoom = Vector2(2, 2)
	add_child(camera)
	_world = World.new()
	add_child(_world)
	var guard := _world.add_guard(Vector2(120, 110), {"frames": load(GUARD_FRAMES), "start_facing": Vector2.RIGHT,
			"stagger_seconds": 2.5})
	var keeper := _world.add_brawler(Vector2(200, 110), {"frames": load(KEEPER_FRAMES), "stagger_seconds": 2.5})
	await _frames(20)
	await _capture("rest")
	for enemy: Enemy in [guard, keeper]:
		_check(await _world.swing(_world.add_hitbox(enemy.global_position + Vector2(0, -14), Vector2(12, 12)), 40),
				"a staggering blow on %s" % enemy.name)
	_check(guard.get_state() == EnemyBrain.State.STAGGERED and keeper.get_state() == EnemyBrain.State.STAGGERED,
			"both staggered")
	await _frames(4)
	await _capture("impact")
	await _frames(20)
	await _capture("reeling_a")
	await _frames(18)
	await _capture("reeling_b")
	await _frames_until(func() -> bool: return keeper.get_brain().time_left() < 0.25)
	await _capture("recovering")
	await _frames_until(func() -> bool: return keeper.get_state() != EnemyBrain.State.STAGGERED)
	await _frames(20)
	await _capture("recovered")
	var other := _world.add_brawler(Vector2(160, 150), {"frames": load(KEEPER_FRAMES)})
	await _frames(5)
	_check(await _world.swing(_world.add_hitbox(other.global_position + Vector2(0, -14), Vector2(12, 12)), 5), "a hit")
	await _frames(3)
	await _capture("light_hit_flinch")
	var dead := DamageInfo.new()
	dead.amount = 999
	other.get_health().take_damage(dead)
	await _frames(5)
	await _capture("death_falling")  # M14 §4G F1: a death falls (EnemyFallLook) before it lies
	await _frames_until(func() -> bool: return not other.get_visuals().is_falling())
	await _frames(10)
	await _capture("death_lies_down")
	print("STAGGER_CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _frames_until(done: Callable) -> void:
	var waited := 0
	while not bool(done.call()) and waited < 400:
		await get_tree().physics_frame
		waited += 1
	_check(bool(done.call()), "a wait ended in time")


func _capture(shot: String) -> void:
	await RenderingServer.frame_post_draw
	_shot += 1
	var file := _out.path_join("stagger_%d_%s.png" % [_shot, shot])
	_check(get_viewport().get_texture().get_image().save_png(file) == OK, "saved %s" % file)
	print("STAGGER_CAPTURE %s" % file)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("stagger_capture: not %s" % what)
