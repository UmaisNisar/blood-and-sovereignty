extends Node2D
## Disposable M3 art test scene: a night street and a candlelit interior built in code from the M3 test
## assets, with Adrian walking a scripted loop, rain, fog, Enhanced Senses on a timer and a portrait
## panel. Not game architecture; delete it once M3's findings are recorded.
##
## Default run: street ~20 s, fade, interior ~15 s, fade, repeat forever.
## User arguments (after `--`):
##   --location=street|interior  stay in one location
##   --falloff=smooth|stepped    light falloff (default smooth)
##   --capture=<abs dir>         deterministic captures (launch with --fixed-fps 60): per location saves
##                               <loc>_normal/_senses/_walk/_portrait.png, prints one READABILITY line per
##                               object and state, then CAPTURE_DONE, and quits 0
##   --perf                      per location, all effects on: 60 warm-up frames, then GPU/CPU render
##                               time averaged over 300 frames; prints PERF lines and quits 0

const ArtLocation := preload("res://tests/art_scene/art_location.gd")
const ArtSenses := preload("res://tests/art_scene/art_senses.gd")
const ArtPortrait := preload("res://tests/art_scene/art_portrait.gd")
const ADRIAN_IDLE: Texture2D = preload("res://assets/characters/adrian/adrian_idle.png")
const ADRIAN_WALK: Texture2D = preload("res://assets/characters/adrian/adrian_walk.png")

const ADRIAN_OUTLINE := Color("#0B0E1A")
const NIGHT_1 := Color("#0B0E1A")
const VIEW_HALF := Vector2(320.0, 180.0)
const LOCATION_ORIGINS: Dictionary[String, Vector2] = {"street": Vector2.ZERO, "interior": Vector2(0.0, 1200.0)}
const VISIT_SECONDS: Dictionary[String, float] = {"street": 20.0, "interior": 15.0}
const FADE_SECONDS := 0.6
const WALK_SPEED := 56.0  # px/s: 0.93 px per frame at 60 FPS, not a whole number on purpose
const CAMERA_SMOOTHING_SPEED := 5.0  # Camera2D's default position_smoothing_speed (TDD §2.2)
const SENSES_PERIOD := 10.0
const SENSES_START := 5.0  # seconds into each period
const SENSES_LENGTH := 4.0
const SENSES_FADE := 0.4
const PORTRAIT_START := 2.0  # seconds into each visit
const PORTRAIT_LENGTH := 4.0
const CAPTURE_WARMUP := 90
const PERF_WARMUP := 60
const PERF_FRAMES := 300

var _args: Dictionary = {}
var _order: Array[String] = []
var _locations: Dictionary[String, ArtLocation] = {}
var _current: ArtLocation
var _current_name: String = ""
var _ambient: CanvasModulate
var _adrian: AnimatedSprite2D
var _camera: Camera2D
var _cam_smoothed: Vector2 = Vector2.ZERO
var _senses: ArtSenses
var _portrait: ArtPortrait
var _fade: ColorRect
var _t: float = 0.0
var _visit_t: float = 0.0
var _walking: bool = true
var _route_index: int = 0
var _pause_left: float = 0.0
var _facing: String = "down"
var _transitioning: bool = false
var _scripted: bool = false  # capture/perf drive Senses and the portrait themselves


func _ready() -> void:
	_parse_args()
	var only: String = str(_args.get("location", ""))
	if only != "" and not LOCATION_ORIGINS.has(only):
		printerr("ERROR: --location must be street or interior, got '%s'" % only)
		get_tree().quit(2)
		return
	if only != "":
		_order.append(only)
	else:
		_order.append_array(["street", "interior"])
	var stepped: bool = str(_args.get("falloff", "smooth")) == "stepped"
	_ambient = CanvasModulate.new()
	_ambient.name = "Ambient"
	add_child(_ambient)
	_senses = ArtSenses.new()
	_senses.name = "Senses"
	add_child(_senses)
	for loc_name: String in _order:
		var loc := ArtLocation.new()
		loc.name = loc_name.capitalize()
		loc.position = LOCATION_ORIGINS[loc_name]
		add_child(loc)
		loc.build(loc_name, stepped)
		_locations[loc_name] = loc
		_senses.add_items(loc.interactables, loc.clues)
	_adrian = _build_adrian()
	_camera = Camera2D.new()
	_camera.name = "Camera"
	_camera.position_smoothing_enabled = false  # never: TDD §2.2
	add_child(_camera)
	_camera.make_current()
	_portrait = ArtPortrait.new()
	_portrait.name = "Portrait"
	add_child(_portrait)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 20
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(NIGHT_1, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(_fade)
	_activate(_order[0])
	if _args.has("capture"):
		_scripted = true
		await _run_capture(str(_args["capture"]))
	elif _args.has("perf"):
		_scripted = true
		await _run_perf()


func _process(delta: float) -> void:
	if _current == null:
		return
	_t += delta
	_visit_t += delta
	_current.flicker(_t)
	if _walking:
		_advance_walk(delta)
	_update_camera(delta)
	if _scripted:
		return
	_senses.strength = _senses_strength(fposmod(_t, SENSES_PERIOD))
	_portrait.show_panel(_visit_t >= PORTRAIT_START and _visit_t < PORTRAIT_START + PORTRAIT_LENGTH)
	if _order.size() > 1 and not _transitioning and _visit_t >= VISIT_SECONDS[_current_name]:
		_go_to(_order[(_order.find(_current_name) + 1) % _order.size()])


func _parse_args() -> void:
	for raw: String in OS.get_cmdline_user_args():
		var arg: String = raw.trim_prefix("--")
		var parts: PackedStringArray = arg.split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else "true"


# --- Locations, Adrian and the camera ------------------------------------------------------------

func _activate(loc_name: String) -> void:
	for key: String in _locations:
		var loc: ArtLocation = _locations[key]
		loc.visible = key == loc_name
		loc.process_mode = Node.PROCESS_MODE_INHERIT if key == loc_name else Node.PROCESS_MODE_DISABLED
	_current = _locations[loc_name]
	_current_name = loc_name
	_ambient.color = _current.ambient
	if _adrian.get_parent() != null:
		_adrian.get_parent().remove_child(_adrian)
	_current.sorted.add_child(_adrian)
	_route_index = 0
	_pause_left = 0.0
	_adrian.position = _current.route_points[_current.route_points.size() - 1]
	_walking = true
	_visit_t = 0.0
	_portrait.show_panel(false)
	_snap_camera()


func _go_to(loc_name: String) -> void:
	_transitioning = true
	var out := create_tween()
	out.tween_property(_fade, "color:a", 1.0, FADE_SECONDS)
	await out.finished
	_activate(loc_name)
	var back := create_tween()
	back.tween_property(_fade, "color:a", 0.0, FADE_SECONDS)
	await back.finished
	_transitioning = false


func _build_adrian() -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var rows: Dictionary[String, int] = {"down": 0, "up": 1, "right": 2}
	for dir: String in rows:
		_add_animation(frames, "idle_" + dir, ADRIAN_IDLE, 4, rows[dir], 6.0)
		_add_animation(frames, "walk_" + dir, ADRIAN_WALK, 6, rows[dir], 10.0)
	var sprite := AnimatedSprite2D.new()
	sprite.name = "Adrian"
	sprite.sprite_frames = frames
	sprite.centered = false
	sprite.offset = Vector2(-16.0, -32.0)  # origin at the feet (frame row 31)
	sprite.play(&"idle_down")
	return sprite


func _add_animation(frames: SpriteFrames, anim: String, sheet: Texture2D, columns: int, row: int, fps: float) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, true)
	for col: int in columns:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(col * 32, row * 32, 32, 32)
		frames.add_frame(anim, atlas)


## Walks the location's route: straight segments, a short idle pause at each corner.
func _advance_walk(delta: float) -> void:
	if _pause_left > 0.0:
		_pause_left -= delta
		_set_animation(false)
		return
	var target: Vector2 = _current.route_points[_route_index]
	var to_target: Vector2 = target - _adrian.position
	var step: float = WALK_SPEED * delta
	if to_target.length() <= step:
		_adrian.position = target
		_pause_left = _current.route_pauses[_route_index]
		_route_index = (_route_index + 1) % _current.route_points.size()
		_set_animation(false)
		return
	if absf(to_target.x) > absf(to_target.y):
		_facing = "right" if to_target.x > 0.0 else "left"
	else:
		_facing = "down" if to_target.y > 0.0 else "up"
	_adrian.position += to_target.normalized() * step
	_set_animation(true)


func _set_animation(moving: bool) -> void:
	_adrian.flip_h = _facing == "left"
	var anim: String = ("walk_" if moving else "idle_") + ("right" if _facing == "left" else _facing)
	if _adrian.animation != anim:
		_adrian.play(anim)


## Whole-pixel follow (TDD §2.2): smoothed in floats, but the camera only ever sits on whole pixels and
## Adrian's offset from the screen centre changes only when the lag crosses a pixel. floor(v + 0.5)
## matches the renderer's rounding. Then clamped to the location's bounds (all whole numbers).
func _update_camera(delta: float) -> void:
	var target: Vector2 = _adrian.global_position
	_cam_smoothed = _cam_smoothed.lerp(target, minf(1.0, CAMERA_SMOOTHING_SPEED * delta))
	var half := Vector2(0.5, 0.5)
	_camera.position = _clamp_camera((target + half).floor() - (target - _cam_smoothed + half).floor())


func _snap_camera() -> void:
	_cam_smoothed = _adrian.global_position
	_camera.position = _clamp_camera((_cam_smoothed + Vector2(0.5, 0.5)).floor())


func _clamp_camera(pos: Vector2) -> Vector2:
	var area := Rect2(_current.bounds.position + _current.position, _current.bounds.size)
	var result := pos
	for axis: int in 2:
		if area.size[axis] <= VIEW_HALF[axis] * 2.0:
			result[axis] = floorf(area.get_center()[axis] + 0.5)
		else:
			result[axis] = clampf(pos[axis], area.position[axis] + VIEW_HALF[axis], area.end[axis] - VIEW_HALF[axis])
	return result


func _senses_strength(phase: float) -> float:
	var into: float = phase - SENSES_START
	if into < 0.0 or into > SENSES_LENGTH:
		return 0.0
	return clampf(minf(into, SENSES_LENGTH - into) / SENSES_FADE, 0.0, 1.0)


# --- Capture and performance ---------------------------------------------------------------------

func _run_capture(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for loc_name: String in _order:
		_activate(loc_name)
		_senses.strength = 0.0
		await _frames(CAPTURE_WARMUP)
		_hold_adrian(_current.capture_spot)
		await _frames(6)
		var normal: Image = await _grab(dir, loc_name + "_normal.png")
		_measure_all(normal, loc_name, "normal")
		_senses.strength = 1.0
		await _frames(60)  # rims settle and clue particles rise
		var senses: Image = await _grab(dir, loc_name + "_senses.png")
		_measure_all(senses, loc_name, "senses")
		_senses.strength = 0.0
		_adrian.position = _current.route_points[0] + Vector2(0.0, 40.0)  # mid-walk, heading down
		_route_index = 1
		_pause_left = 0.0
		_walking = true
		_snap_camera()
		await _frames(24)
		await _grab(dir, loc_name + "_walk.png")
		_hold_adrian(_current.capture_spot)
		_portrait.show_panel(true)
		await _frames(6)
		await _grab(dir, loc_name + "_portrait.png")
		_portrait.show_panel(false)
	print("CAPTURE_DONE")
	get_tree().quit(0)


## Stands Adrian idle, facing down, at a whole-pixel spot, with the camera already settled on him.
func _hold_adrian(spot: Vector2) -> void:
	_walking = false
	_facing = "down"
	_adrian.position = spot.floor()
	_adrian.flip_h = false
	_adrian.play(&"idle_down")
	_adrian.frame = 0
	_snap_camera()


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _grab(dir: String, file: String) -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(file))
	return img


func _measure_all(capture: Image, loc_name: String, state: String) -> void:
	var adrian_frame: Texture2D = _adrian.sprite_frames.get_frame_texture(_adrian.animation, _adrian.frame)
	_report(capture, loc_name, state, "adrian", ArtLocation.frame_image(adrian_frame, _adrian.flip_h),
			_screen_top_left(_adrian, _adrian.offset), ADRIAN_OUTLINE)
	for sprite: Sprite2D in _current.interactables:
		_report(capture, loc_name, state, str(sprite.name), ArtLocation.frame_image(sprite.texture, sprite.flip_h),
				_screen_top_left(sprite, sprite.offset), null)


func _screen_top_left(item: Node2D, offset: Vector2) -> Vector2i:
	var p: Vector2 = item.get_global_transform_with_canvas() * offset
	return Vector2i((p + Vector2(0.5, 0.5)).floor())


func _report(capture: Image, loc_name: String, state: String, object: String, sprite: Image, offset: Vector2i,
		outline: Variant) -> void:
	var r: Dictionary = ArtReadability.measure(capture, sprite, offset, outline)
	print("READABILITY ", JSON.stringify({
		"location": loc_name, "state": state, "object": object,
		"edge_fraction": snappedf(float(r["edge_fraction"]), 0.001),
		"body_contrast": snappedf(float(r["body_contrast"]), 0.1),
		"pass": bool(r["pass"]),
	}, "", false))


func _run_perf() -> void:
	var rid: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for loc_name: String in _order:
		_activate(loc_name)
		_senses.strength = 1.0
		await _frames(PERF_WARMUP)
		var cpu_total: float = 0.0
		var gpu_total: float = 0.0
		var start_usec: int = Time.get_ticks_usec()
		for i: int in PERF_FRAMES:
			await get_tree().process_frame
			cpu_total += RenderingServer.viewport_get_measured_render_time_cpu(rid)
			gpu_total += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var elapsed_s: float = float(Time.get_ticks_usec() - start_usec) / 1_000_000.0
		print("PERF ", JSON.stringify({
			"location": loc_name,
			"adapter": RenderingServer.get_video_adapter_name(),
			"avg_render_gpu_ms": snappedf(gpu_total / PERF_FRAMES, 0.001),
			"avg_render_cpu_ms": snappedf(cpu_total / PERF_FRAMES, 0.001),
			"fps": snappedf(PERF_FRAMES / elapsed_s, 0.1),
		}, "", false))
	get_tree().quit(0)
