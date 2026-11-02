extends Node2D
## Disposable M2 technical trial: a candlelit room built from placeholder shapes.
## Not game architecture. Delete this folder once M2's findings are recorded.
##
## User arguments (after `--`):
##   --capture=<abs path to .png>  measure, save a screenshot, print TRIAL_RESULT, quit
##   --stress                      add 32 extra candles to test light limits and cost
##   --smooth                      smooth light falloff instead of stepped bands
##   --shadow-filter=none|pcf5|pcf13
##   --pan                         slow camera pan with smoothing (for judging jitter by eye)
##   --walk                        a textured figure walks a loop and the camera follows it
##   --no-smoothing                with --walk: the camera follows without position smoothing
##   --pixel-camera                with --walk: smoothed follow done in whole pixels (camera = rounded
##                                 figure position minus the rounded smoothing lag)
##   --split-floor                 draw the floor as 64x64 chunks instead of one sprite
##   --snap                        snap 2D transforms and vertices to whole pixels (compare with --pan)
##   --snap=transforms             snap 2D transforms only
##   --snap=off                    force both off (overrides the project setting)
##   --record=<abs dir>            after warm-up, save each frame as a PNG plus record.jsonl (camera and
##                                 figure positions per frame), then quit. Freezes light flicker.
##                                 Use with --fixed-fps 60 so every frame advances exactly 1/60 s.
##   --frames=<n>                  frames to record (default 420)
##   --sprite=<png>                show this PNG (res:// or absolute path) as the figure, lit like everything
##                                 else, with its origin at the feet (bottom centre). Walks with --walk,
##                                 otherwise stands where the placeholder figure stands

const NIGHT := Color("#0B0E1A")
const STONE_DARK := Color("#2A2C33")
const STONE_MID := Color("#3F424C")
const STONE_LIGHT := Color("#5C606B")
const STONE_TOP := Color("#858A94")
const WOOD := Color("#4A3026")
const WAX := Color("#E8DCC4")
const FLAME := Color("#FFD27A")
const CANDLE_LIGHT := Color("#FFB050")
const MOON_LIGHT := Color("#8397B8")
const AMBIENT := Color("#2B3B5C")
const COAT := Color("#3D5278")
const SKIN := Color("#D49A73")

const ROOM := Rect2(-224.0, -112.0, 448.0, 240.0)
const WALL_HEIGHT := 40.0
const WARMUP_FRAMES := 60
const MEASURE_FRAMES := 300
const WALK_PATH: Array[Vector2] = [Vector2(-150.0, 80.0), Vector2(150.0, 80.0), Vector2(60.0, -40.0), Vector2(-150.0, -40.0)]
const WALK_SPEED := 76.0  # px/s: 1.27 px per frame at 60 FPS, deliberately not a whole number
const CAMERA_SMOOTHING_SPEED := 5.0  # Camera2D's default position_smoothing_speed

var _args: Dictionary = {}
var _t: float = 0.0
var _figure: Node2D
var _walk_distance: float = 0.0
var _cam_smoothed: Vector2 = Vector2.ZERO
var _drawn: int = 0
var _record_log: PackedStringArray = []
var _frame: int = 0
var _measure_start_usec: int = 0
var _cpu_ms_total: float = 0.0
var _gpu_ms_total: float = 0.0
var _lights: Array[PointLight2D] = []
var _phases: Array[float] = []
var _stress_points: Array[Vector2] = []
var _camera: Camera2D
var _done: bool = false


func _ready() -> void:
	_parse_args()
	if _args.has("snap"):
		get_viewport().snap_2d_transforms_to_pixel = str(_args["snap"]) != "off"
		get_viewport().snap_2d_vertices_to_pixel = str(_args["snap"]) == "true"
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if _args.has("record"):
		DirAccess.make_dir_recursive_absolute(str(_args["record"]))
	_build_room()
	if _args.has("record"):
		RenderingServer.frame_post_draw.connect(_on_frame_drawn)


func _process(delta: float) -> void:
	if _camera == null:  # the room was not built (a --sprite failed to load); the scene is quitting
		return
	_t += delta
	if not _args.has("record"):
		_flicker()
	if _args.has("pan"):
		_camera.position = Vector2(sin(_t * 0.5) * 60.0, cos(_t * 0.35) * 24.0)
	if _args.has("walk"):
		_walk_distance += WALK_SPEED * delta
		_figure.position = _point_on_walk_path(_walk_distance)
		if _args.has("pixel-camera"):
			# Same formula as Camera2D smoothing, but the camera only ever sits on whole pixels and the
			# figure's offset from the screen centre changes only when the lag crosses a pixel.
			_cam_smoothed = _cam_smoothed.lerp(_figure.position, minf(1.0, CAMERA_SMOOTHING_SPEED * delta))
			# floor(x + 0.5), the renderer's rounding. round() goes half away from zero, which disagrees
			# with the renderer at negative .5 positions and makes the figure blip for one frame.
			var half := Vector2(0.5, 0.5)
			_camera.position = (_figure.position + half).floor() - (_figure.position - _cam_smoothed + half).floor()
		else:
			_camera.position = _figure.position
	if not _args.has("capture") or _done:
		return
	_frame += 1
	if _frame == WARMUP_FRAMES:
		_measure_start_usec = Time.get_ticks_usec()
	elif _frame > WARMUP_FRAMES and _frame <= WARMUP_FRAMES + MEASURE_FRAMES:
		var rid: RID = get_viewport().get_viewport_rid()
		_cpu_ms_total += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		_gpu_ms_total += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	elif _frame > WARMUP_FRAMES + MEASURE_FRAMES:
		_done = true
		_finish()


func _parse_args() -> void:
	for raw: String in OS.get_cmdline_user_args():
		var arg: String = raw.trim_prefix("--")
		var parts: PackedStringArray = arg.split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else true


# --- Building the room -----------------------------------------------------------------------

func _build_room() -> void:
	var modulate_node := CanvasModulate.new()
	modulate_node.color = AMBIENT
	add_child(modulate_node)

	_add_rect(Rect2(-400.0, -260.0, 800.0, 520.0), NIGHT)
	_add_floor()
	_add_walls()
	_add_pillar(Vector2(-120.0, 10.0))
	_add_pillar(Vector2(120.0, 10.0))
	_add_table_with_candles(Vector2(-40.0, 40.0))
	if _args.has("sprite"):
		if not _add_sprite_figure(str(_args["sprite"])):
			return
	elif _args.has("walk"):
		_add_walking_figure()
	else:
		_add_figure(Vector2(30.0, 50.0))
	_add_window(Vector2(150.0, ROOM.position.y - WALL_HEIGHT + 8.0))

	_add_light(Vector2(-188.0, -70.0), CANDLE_LIGHT, 0.9, 1.6)   # wall sconce, left
	_add_light(Vector2(188.0, -70.0), CANDLE_LIGHT, 0.9, 1.6)    # wall sconce, right
	_add_light(Vector2(170.0, 95.0), CANDLE_LIGHT, 1.0, 2.0)     # floor candelabra
	if _args.has("stress"):
		_add_stress_candles()

	_camera = Camera2D.new()
	_camera.position = _figure.position if _args.has("walk") else Vector2.ZERO
	_cam_smoothed = _camera.position
	_camera.position_smoothing_enabled = _args.has("pan") or (
			_args.has("walk") and not _args.has("no-smoothing") and not _args.has("pixel-camera"))
	add_child(_camera)
	_camera.make_current()


func _add_rect(rect: Rect2, color: Color, parent: Node = self) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	poly.color = color
	parent.add_child(poly)
	return poly


func _add_floor() -> void:
	# One sprite for the whole floor: a single canvas item, which is what the light-limit test needs.
	var tiles_x: int = int(ROOM.size.x / 16.0)
	var tiles_y: int = int(ROOM.size.y / 16.0)
	var img := Image.create_empty(tiles_x * 16, tiles_y * 16, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1888
	var shades: Array[Color] = [STONE_DARK, STONE_MID, STONE_MID, STONE_LIGHT]
	for ty: int in tiles_y:
		for tx: int in tiles_x:
			var base: Color = shades[rng.randi_range(0, shades.size() - 1)]
			img.fill_rect(Rect2i(tx * 16, ty * 16, 16, 16), base)
			img.fill_rect(Rect2i(tx * 16, ty * 16 + 15, 16, 1), STONE_DARK.darkened(0.3))
			img.fill_rect(Rect2i(tx * 16 + 15, ty * 16, 1, 16), STONE_DARK.darkened(0.3))
			img.set_pixel(tx * 16 + rng.randi_range(2, 12), ty * 16 + rng.randi_range(2, 12), base.lightened(0.12))
	var texture := ImageTexture.create_from_image(img)
	if not _args.has("split-floor"):
		var floor_sprite := Sprite2D.new()
		floor_sprite.texture = texture
		floor_sprite.centered = false
		floor_sprite.position = ROOM.position
		add_child(floor_sprite)
		return
	# --split-floor: 64x64 px chunks, each its own canvas item (like tilemap rendering quadrants).
	for cy: int in ceili(ROOM.size.y / 64.0):
		for cx: int in ceili(ROOM.size.x / 64.0):
			var chunk := Sprite2D.new()
			chunk.texture = texture
			chunk.centered = false
			chunk.region_enabled = true
			chunk.region_rect = Rect2(cx * 64, cy * 64, 64, 64).intersection(Rect2(Vector2.ZERO, ROOM.size))
			chunk.position = ROOM.position + Vector2(cx * 64, cy * 64)
			add_child(chunk)


func _add_walls() -> void:
	var top := ROOM.position.y
	# Back wall: front face (tall) with a lighter cap, drawn above the floor.
	_add_rect(Rect2(ROOM.position.x - 16.0, top - WALL_HEIGHT, ROOM.size.x + 32.0, WALL_HEIGHT), STONE_MID)
	_add_rect(Rect2(ROOM.position.x - 16.0, top - WALL_HEIGHT - 8.0, ROOM.size.x + 32.0, 8.0), STONE_TOP)
	# Side and front walls are seen from above: thin caps.
	_add_rect(Rect2(ROOM.position.x - 16.0, top - WALL_HEIGHT, 16.0, ROOM.size.y + WALL_HEIGHT + 16.0), STONE_TOP)
	_add_rect(Rect2(ROOM.end.x, top - WALL_HEIGHT, 16.0, ROOM.size.y + WALL_HEIGHT + 16.0), STONE_TOP)
	_add_rect(Rect2(ROOM.position.x - 16.0, ROOM.end.y, ROOM.size.x + 32.0, 16.0), STONE_TOP)


func _add_pillar(base_center: Vector2) -> void:
	# Front face 24x40 standing on a 24x12 footprint; the occluder sits on the footprint.
	_add_rect(Rect2(base_center.x - 12.0, base_center.y - 40.0, 24.0, 40.0), STONE_MID)
	_add_rect(Rect2(base_center.x - 12.0, base_center.y - 48.0, 24.0, 8.0), STONE_TOP)
	var occluder := LightOccluder2D.new()
	var shape := OccluderPolygon2D.new()
	shape.polygon = PackedVector2Array([
		Vector2(base_center.x - 12.0, base_center.y - 12.0),
		Vector2(base_center.x + 12.0, base_center.y - 12.0),
		Vector2(base_center.x + 12.0, base_center.y),
		Vector2(base_center.x - 12.0, base_center.y),
	])
	occluder.occluder = shape
	add_child(occluder)


func _add_table_with_candles(center: Vector2) -> void:
	_add_rect(Rect2(center.x - 28.0, center.y - 10.0, 56.0, 20.0), WOOD)
	for i: int in 3:
		var x: float = center.x - 14.0 + float(i) * 14.0
		_add_rect(Rect2(x - 2.0, center.y - 16.0, 4.0, 7.0), WAX)
		var flame := _add_rect(Rect2(x - 1.0, center.y - 19.0, 2.0, 3.0), FLAME)
		var unshaded := CanvasItemMaterial.new()
		unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		flame.material = unshaded
	_add_light(Vector2(center.x, center.y - 18.0), CANDLE_LIGHT, 1.2, 2.6)


func _add_figure(feet: Vector2) -> void:
	# A 14x28 stand-in for a character, to judge readability against the lit floor.
	_add_rect(Rect2(feet.x - 7.0, feet.y - 20.0, 14.0, 20.0), COAT)
	_add_rect(Rect2(feet.x - 4.0, feet.y - 28.0, 8.0, 8.0), SKIN)


func _add_walking_figure() -> void:
	# A 16x32 textured sprite with 1-pixel details (eyes, buttons), so lost or doubled texels are
	# measurable. Unshaded, so its rendered pixels must equal the texture exactly in every frame.
	var img := Image.create_empty(16, 32, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(4, 2, 8, 8), SKIN)
	img.set_pixel(6, 5, NIGHT)
	img.set_pixel(9, 5, NIGHT)
	img.fill_rect(Rect2i(2, 10, 12, 16), COAT)
	img.fill_rect(Rect2i(3, 10, 10, 2), Color("#8C2A3A"))
	for y: int in [14, 17, 20, 23]:
		img.set_pixel(7, y, FLAME)
	img.fill_rect(Rect2i(4, 26, 3, 6), STONE_DARK)
	img.fill_rect(Rect2i(9, 26, 3, 6), STONE_DARK)
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	sprite.material = unshaded
	_figure = sprite
	_figure.position = WALK_PATH[0]
	add_child(_figure)
	if _args.has("record"):
		img.save_png(str(_args["record"]).path_join("figure.png"))


func _add_sprite_figure(path: String) -> bool:
	# A supplied sprite (for example an M3 conversion), lit normally. Origin at the feet (Art Bible §5.1).
	var image := Image.new()
	var error := image.load(ProjectSettings.globalize_path(path))
	if error != OK:
		printerr("ERROR: --sprite could not load '%s' (%s)" % [path, error_string(error)])
		get_tree().quit(1)
		return false
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = false
	sprite.offset = Vector2(-floorf(image.get_width() / 2.0), -image.get_height())
	_figure = sprite
	_figure.position = WALK_PATH[0] if _args.has("walk") else Vector2(30.0, 50.0)
	add_child(_figure)
	return true


func _point_on_walk_path(distance: float) -> Vector2:
	var total: float = 0.0
	for i: int in WALK_PATH.size():
		total += WALK_PATH[i].distance_to(WALK_PATH[(i + 1) % WALK_PATH.size()])
	var d: float = fposmod(distance, total)
	for i: int in WALK_PATH.size():
		var a: Vector2 = WALK_PATH[i]
		var b: Vector2 = WALK_PATH[(i + 1) % WALK_PATH.size()]
		var length: float = a.distance_to(b)
		if d <= length:
			return a.lerp(b, d / length)
		d -= length
	return WALK_PATH[0]


func _add_window(pos: Vector2) -> void:
	_add_rect(Rect2(pos.x - 14.0, pos.y, 28.0, 22.0), Color("#5A7096"))
	_add_light(Vector2(pos.x, pos.y + 60.0), MOON_LIGHT, 0.45, 3.2)


func _add_stress_candles() -> void:
	# 32 small candles in a grid over open floor, away from pillars, so none are shadowed.
	for row: int in 4:
		for col: int in 8:
			var p := Vector2(-196.0 + float(col) * 56.0, -96.0 + float(row) * 22.0)
			_stress_points.append(p)
			_add_light(p, CANDLE_LIGHT, 0.8, 0.35)


func _add_light(pos: Vector2, color: Color, energy: float, scale_factor: float) -> void:
	var light := PointLight2D.new()
	light.position = pos
	light.color = color
	light.energy = energy
	light.texture = _light_texture()
	light.texture_scale = scale_factor
	light.shadow_enabled = true
	light.shadow_color = Color(NIGHT, 0.85)
	light.shadow_filter = _shadow_filter()
	add_child(light)
	_lights.append(light)
	_phases.append(randf() * TAU)


func _light_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 1.0])
	gradient.colors = PackedColorArray([
		Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0.0),
	])
	if not _args.has("smooth"):
		gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _shadow_filter() -> Light2D.ShadowFilter:
	match str(_args.get("shadow-filter", "none")):
		"pcf5":
			return Light2D.SHADOW_FILTER_PCF5
		"pcf13":
			return Light2D.SHADOW_FILTER_PCF13
		_:
			return Light2D.SHADOW_FILTER_NONE


func _flicker() -> void:
	var t: float = _t
	for i: int in _lights.size():
		var base: float = _lights[i].get_meta("base_energy", _lights[i].energy)
		_lights[i].set_meta("base_energy", base)
		_lights[i].energy = base * (1.0 + 0.06 * sin(t * 7.0 + _phases[i]) + 0.03 * sin(t * 13.0 + _phases[i]))


# --- Measuring --------------------------------------------------------------------------------

func _finish() -> void:
	await RenderingServer.frame_post_draw
	var elapsed_s: float = float(Time.get_ticks_usec() - _measure_start_usec) / 1_000_000.0
	var img: Image = get_viewport().get_texture().get_image()
	var path: String = str(_args["capture"])
	img.save_png(path)
	var big: Image = img.duplicate()
	big.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	big.save_png(path.get_basename() + "_x2.png")

	var to_screen: Transform2D = get_viewport().get_canvas_transform()
	var result: Dictionary = {
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"api": RenderingServer.get_video_adapter_api_version(),
		"lights": _lights.size(),
		"image_size": [img.get_width(), img.get_height()],
		"window_size": [get_window().size.x, get_window().size.y],
		"content_scale_size": [get_window().content_scale_size.x, get_window().content_scale_size.y],
		"final_scale": snappedf(get_viewport().get_final_transform().get_scale().x, 0.001),
		"avg_fps_unlocked": snappedf(float(MEASURE_FRAMES) / elapsed_s, 0.1),
		"avg_render_cpu_ms": snappedf(_cpu_ms_total / MEASURE_FRAMES, 0.001),
		"avg_render_gpu_ms": snappedf(_gpu_ms_total / MEASURE_FRAMES, 0.001),
		"lit_floor_luma": _luma_at(img, to_screen * Vector2(-40.0, 60.0)),
		"dark_floor_luma": _luma_at(img, to_screen * Vector2(-60.0, 120.0)),
		"behind_pillar_luma": _luma_at(img, to_screen * Vector2(-140.0, 30.0)),
		"beside_pillar_luma": _luma_at(img, to_screen * Vector2(-100.0, 30.0)),
	}
	if not _stress_points.is_empty():
		var reference: float = _luma_at(img, to_screen * Vector2(-60.0, 120.0))
		var lit: int = 0
		for p: Vector2 in _stress_points:
			if _luma_at(img, to_screen * p) > reference + 0.06:
				lit += 1
		result["stress_candles_visibly_lit"] = "%d/%d" % [lit, _stress_points.size()]
	print("TRIAL_RESULT ", JSON.stringify(result))
	get_tree().quit()


func _on_frame_drawn() -> void:
	# Runs after each frame is drawn, so the canvas transform read here is the one that frame used.
	_drawn += 1
	if _drawn <= WARMUP_FRAMES:
		return
	var dir: String = str(_args["record"])
	var index: int = _drawn - WARMUP_FRAMES - 1
	var frames: int = int(_args.get("frames", "420"))
	if index == 0:
		_record_log.append(JSON.stringify({
			"renderer": RenderingServer.get_current_rendering_method(),
			"adapter": RenderingServer.get_video_adapter_name(),
			"refresh_hz": DisplayServer.screen_get_refresh_rate(),
			"snap_transforms": get_viewport().snap_2d_transforms_to_pixel,
			"snap_vertices": get_viewport().snap_2d_vertices_to_pixel,
			"smoothing": _camera.position_smoothing_enabled,
			"args": OS.get_cmdline_user_args(),
		}))
	get_viewport().get_texture().get_image().save_png(dir.path_join("f%04d.png" % index))
	var origin: Vector2 = get_viewport().get_canvas_transform().origin
	var entry: Dictionary = {"i": index, "t": _t, "origin": [origin.x, origin.y]}
	if _figure != null:
		entry["figure"] = [_figure.position.x, _figure.position.y]
	_record_log.append(JSON.stringify(entry))
	if index + 1 >= frames:
		RenderingServer.frame_post_draw.disconnect(_on_frame_drawn)
		var file := FileAccess.open(dir.path_join("record.jsonl"), FileAccess.WRITE)
		file.store_string("\n".join(_record_log) + "\n")
		file.close()
		print("RECORD_DONE ", dir, " frames=", frames)
		get_tree().quit()


func _luma_at(img: Image, screen_pos: Vector2) -> float:
	var x: int = clampi(int(screen_pos.x), 0, img.get_width() - 1)
	var y: int = clampi(int(screen_pos.y), 0, img.get_height() - 1)
	var c: Color = img.get_pixel(x, y)
	return snappedf(0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b, 0.001)
