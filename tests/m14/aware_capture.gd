extends Node2D
## M14 §4C G8 (agent E): captures a discovery sequence in the real quay yard (loc_slice_docks, its lighting and frames):
## a quiet takedown of the first quay guard, then the second finding the body on his beat ("?"), calling out and
## investigating ("??", Candle 3 cone), searching, and walking on cautious (the wider cone). Adrian is a stand-in kept
## out of sight (untargetable): the sequence is the guards'. Not a test suite; touches no user data (test save and
## settings paths first; nothing here saves). Run it only hidden and silent:
##   python tools/qa/hidden_run.py --timeout 180 -- --path . --scene res://tests/m14/aware_capture.tscn --
##       --out=<absolute dir>
## Writes <out>/aware_<n>_<shot>.png (640x360, a 320x180 view at 2x) and prints AWARE_CAPTURE <file> per image and an
## AWARE_EVENT line per change, then AWARE_CAPTURE_DONE and quits (exit 0; 1 on a failure).

const FakePlayer := preload("res://tests/m8/fixtures/enemy_fake_player.gd")
const REGISTRY_PATH := "res://content/locations/location_registry.tres"
const DOCKS := &"loc_slice_docks"
const TIME_SCALE := 2.0
const NAMES := ["unaware", "suspicious", "alarmed", "investigating"]

var _out: String = ""
var _failed: bool = false
var _shot: int = 0
var _camera: Camera2D = null
var _clock: float = 0.0


func _init() -> void:
	SaveManager.save_dir = "user://test_saves/m14_aware_capture"
	Audio.settings_path = "user://test_settings/m14_aware_capture.cfg"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	if _out.is_empty():
		push_error("aware_capture: --out=<dir> is required")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	GameState.reset()
	await _sequence()
	Engine.time_scale = 1.0
	print("AWARE_CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


func _physics_process(delta: float) -> void:
	_clock += delta


func _sequence() -> void:
	var path: String = (load(REGISTRY_PATH) as LocationRegistry).scene_path(DOCKS)
	var docks := (load(path) as PackedScene).instantiate() as Location
	add_child(docks)
	var adrian := FakePlayer.new()
	adrian.targetable = false
	adrian.visible = false
	adrian.position = Vector2(-2000, -2000)
	add_child(adrian)
	_camera = Camera2D.new()
	_camera.zoom = Vector2(2, 2)
	_camera.position = Vector2(920, 200)
	add_child(_camera)
	_camera.make_current()
	var first := docks.find_child("QuayGuard", true, false) as Guard
	var second := docks.find_child("QuayGuard2", true, false) as Guard
	second.alert_changed.connect(func(state: GuardAlert.Alert) -> void:
		print("AWARE_EVENT t=%.1fs %s -> %s (cause %d)" % [_clock, second.name, NAMES[state],
				second.get_alert_rules().get_cause()]))
	second.called_out.connect(func(point: Vector2, reached: int) -> void:
		print("AWARE_EVENT t=%.1fs %s calls out about %s (%d reached)" % [_clock, second.name, point, reached]))
	await _frames(40)
	await _capture("patrol", (first.global_position + second.global_position) / 2.0)
	# A quiet takedown from behind (the feed's own presentation is A2's; here only its result matters).
	adrian.position = first.global_position - first.facing * 12.0
	await _frames(3)
	_check(first.get_feedable().available, "the first guard offers a takedown from behind")
	_check(first.get_feedable().begin(adrian) and first.get_feedable().finish(), "the takedown")
	adrian.position = Vector2(-2000, -2000)
	print("AWARE_EVENT t=%.1fs %s taken down quietly at %s" % [_clock, first.name, first.global_position])
	await _frames(2)
	await _capture("body", first.global_position)
	Engine.time_scale = TIME_SCALE
	await _until(func() -> bool: return second.get_alert() == GuardAlert.Alert.SUSPICIOUS, 1500)
	_check(second.get_alert_rules().get_cause() == GuardAlert.Cause.BODY, "the second guard sees the body")
	await _capture("sees_body", (first.global_position + second.global_position) / 2.0)
	await _until(func() -> bool: return second.get_alert() == GuardAlert.Alert.INVESTIGATING, 200)
	await _frames(12)
	await _capture("investigating", second.global_position)
	await _until(func() -> bool: return second.get_search().get_phase() == GuardSearch.Phase.LOOKING, 400)
	await _frames(40)
	await _capture("searching", second.global_position)
	await _until(func() -> bool: return second.get_alert() == GuardAlert.Alert.UNAWARE, 400)
	_check(second.get_alert_rules().is_cautious(), "he walks on cautious")
	await _frames(90)
	await _capture("cautious", second.global_position)
	_check(not second.is_engaged(), "no fight from a body alone")


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(done: Callable, cap: int) -> void:
	var waited := 0
	while not bool(done.call()) and waited < cap:
		await get_tree().physics_frame
		waited += 1
	_check(bool(done.call()), "a wait ended in time (%d frames)" % waited)


func _capture(shot: String, centre: Vector2) -> void:
	_camera.position = Vector2(floorf(centre.x + 0.5), floorf(centre.y + 0.5))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_shot += 1
	var file := _out.path_join("aware_%d_%s.png" % [_shot, shot])
	var error := get_viewport().get_texture().get_image().save_png(file)
	_check(error == OK, "saved %s" % file)
	print("AWARE_CAPTURE %s" % file)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		push_error("aware_capture: not %s" % what)
