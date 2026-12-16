extends Node
## M4 scripted playthrough (QA harness, not game code). Loads the real main scene and drives a fixed route
## with injected input events: keyboard (physical W/A/S/D, E, Space, Enter) for the first half, a joypad
## stick and button 0 for the second. Logs every drawn frame and saves captures for the jitter analysis.
##
## Route: street start -> diagonal walk (camera scrolls down while pinned at the left edge) -> along the
## street -> study door (Space) -> study -> inspect the desk (E, E, Enter) -> door back (E) -> [gamepad]
## east along the street (camera scrolls, then pins at the right edge) -> yard exit -> inspect the barrels
## (button 0 x3) -> west exit -> street -> stop.
##
## Run windowed at a fixed timestep (one physics tick per drawn frame):
##   godot --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m4_playthrough/playthrough.tscn -- <options>
## Options:
##   --capture=<abs dir>  write record.jsonl (one meta line, then one line per drawn frame), named screenshots
##                        in shots/, the two street camera stretches in stretch_keys/ and stretch_pad/,
##                        and Adrian's animation frames in sprites/
##   --frames=<n>         PNG frames per camera stretch (default 360, at least 300)
##   --gif-every=<n>      also save every n-th frame of the whole route in gif/ (default 0: none)
##   --measure            freeze light flicker and draw Adrian unshaded, for exact figure matching
## Exit codes: 0 route complete, 1 a step failed or timed out, 2 bad arguments.

const MAIN_SCENE: PackedScene = preload("res://core/main/main.tscn")
const STEP_TIMEOUT_FRAMES: int = 900
## Keys are released this close to a waypoint; the player slides about 2.6 px when stopping from 56 px/s.
const RELEASE_DISTANCE: float = 2.5
const ARRIVE_DISTANCE: float = 3.5

var _args: Dictionary = {}
var _capture: String = ""
var _main: Node = null
var _log: PackedStringArray = []
var _drawn: int = 0
var _device: String = "keyboard"
var _keys_down: Dictionary[Key, bool] = {}
var _stick: Vector2 = Vector2.ZERO
var _pending_shot: String = ""
var _stretch: String = ""
var _stretch_left: int = 0
var _failed: bool = false
## World rect (x, y, w, h) of animated tiles per location id, collected on arrival.
var _animated_tiles: Dictionary = {}


func _ready() -> void:
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else "true"
	_capture = str(_args.get("capture", ""))
	if (not _capture.is_empty() and not _capture.is_absolute_path()) or _frames_per_stretch() < 300:
		printerr("PLAYTHROUGH bad arguments: --capture must be absolute, --frames at least 300")
		get_tree().quit(2)
		return
	print("CONTROLLERS ", Input.get_connected_joypads())
	if not _capture.is_empty():
		for sub: String in ["shots", "sprites", "gif"]:
			DirAccess.make_dir_recursive_absolute(_capture.path_join(sub))
	SceneRouter.location_changed.connect(_on_location_changed)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	if _args.has("measure"):
		_player().get_node(^"Sprite").material = _unshaded()
	_export_sprites()
	RenderingServer.frame_post_draw.connect(_on_frame_drawn)
	await _route()
	_finish()


func _route() -> void:
	await _arrive(&"loc_demo_street", "01_street_start")
	_stretch_begin("stretch_keys")
	await _keys_to(Vector2(296, 224))
	await _keys_to(Vector2(456, 224))
	await _keys_to(Vector2(456, 120), true)
	await _shot("02_street_door_prompt")
	await _key(KEY_SPACE)
	await _arrive(&"loc_demo_study", "03_study_arrival")
	await _keys_to(Vector2(328, 150))
	await _keys_to(Vector2(232, 150))
	await _keys_to(Vector2(232, 100), true)
	await _key(KEY_E)
	await _shot("04_study_inspect_desk")
	await _key(KEY_E)
	await _key(KEY_ENTER)
	_expect(not _notice().is_open(), "the inspect notice did not close")
	await _keys_to(Vector2(232, 130))
	await _keys_to(Vector2(328, 130))
	await _keys_to(Vector2(328, 40), true)
	await _key(KEY_E)
	await _arrive(&"loc_demo_street", "05_street_from_study")
	_device = "joypad"
	_stretch_begin("stretch_pad")
	await _stick_to(Vector2(1000, 156), true)
	await _arrive(&"loc_demo_yard", "06_yard_arrival")
	await _stick_to(Vector2(48, 244))
	await _stick_to(Vector2(472, 244))
	await _stick_to(Vector2(472, 200), false, true)
	await _button(JOY_BUTTON_A)
	await _shot("07_yard_inspect_barrels")
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_A)
	_expect(not _notice().is_open(), "the inspect notice did not close")
	await _stick_to(Vector2(472, 244))
	await _stick_to(Vector2(400, 244))
	await _stick_to(Vector2(400, 200))
	await _stick_to(Vector2(-40, 200), true)
	await _arrive(&"loc_demo_street", "08_street_from_yard")
	await _stick_to(Vector2(860, 248))
	await _frames(30)
	await _shot("09_route_end")


# --- Steps ----------------------------------------------------------------------------------------------

## Waits for the arrival in `location_id` and the end of the fade, then takes a named screenshot.
func _arrive(location_id: StringName, shot: String) -> void:
	if _failed:
		return
	for i: int in STEP_TIMEOUT_FRAMES:
		var here: Location = SceneRouter.current_location()
		if here != null and here.location_id == location_id and not SceneRouter.is_transitioning():
			await _shot(shot)
			return
		await get_tree().physics_frame
	_fail("never arrived in %s" % location_id)


## Steers with W/A/S/D (8 directions) to `target`. With `push`, walks on until blocked by a wall (the
## target is past it); with `until_transition`, until SceneRouter starts a transition.
func _keys_to(target: Vector2, push: bool = false) -> void:
	await _steer(target, push, false, true)


func _stick_to(target: Vector2, until_transition: bool = false, push: bool = false) -> void:
	await _steer(target, push, until_transition, false)


func _steer(target: Vector2, push: bool, until_transition: bool, keys: bool) -> void:
	if _failed:
		return
	var still_frames: int = 0
	var last: Vector2 = _player().global_position
	for i: int in STEP_TIMEOUT_FRAMES:
		var player: Player = _player()
		var offset: Vector2 = target - player.global_position
		if until_transition and SceneRouter.is_transitioning():
			_drive(Vector2.ZERO, keys)
			return
		still_frames = still_frames + 1 if player.global_position.distance_to(last) < 0.05 else 0
		last = player.global_position
		if push and still_frames >= 8:
			_drive(Vector2.ZERO, keys)
			return
		if not push and not until_transition and offset.length() <= ARRIVE_DISTANCE and still_frames >= 2:
			return
		var direction: Vector2 = Vector2(
				signf(offset.x) if absf(offset.x) > RELEASE_DISTANCE else 0.0,
				signf(offset.y) if absf(offset.y) > RELEASE_DISTANCE else 0.0)
		if not keys and direction != Vector2.ZERO:
			direction = offset.normalized() if offset.length() > 12.0 else direction.normalized()
		_drive(direction, keys)
		await get_tree().physics_frame
	_drive(Vector2.ZERO, keys)
	_fail("did not reach %s (at %s)" % [target, _player().global_position])


func _drive(direction: Vector2, keys: bool) -> void:
	if keys:
		_set_key(KEY_A, direction.x < 0.0)
		_set_key(KEY_D, direction.x > 0.0)
		_set_key(KEY_W, direction.y < 0.0)
		_set_key(KEY_S, direction.y > 0.0)
		return
	if direction.is_equal_approx(_stick):
		return
	_stick = direction
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var motion := InputEventJoypadMotion.new()
		motion.device = 0
		motion.axis = axis
		motion.axis_value = direction.x if axis == JOY_AXIS_LEFT_X else direction.y
		Input.parse_input_event(motion)


func _set_key(key: Key, down: bool) -> void:
	if _keys_down.get(key, false) == down:
		return
	_keys_down[key] = down
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)


func _key(key: Key) -> void:
	_set_key(key, true)
	await _frames(3)
	_set_key(key, false)
	await _frames(10)


func _button(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = 0
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(3 if pressed else 10)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _shot(shot_name: String) -> void:
	if _capture.is_empty() or _failed:
		return
	_pending_shot = shot_name
	await RenderingServer.frame_post_draw


func _stretch_begin(dir_name: String) -> void:
	if _capture.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(_capture.path_join(dir_name))
	_stretch = dir_name
	_stretch_left = _frames_per_stretch()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	if not _failed:
		_failed = true
		printerr("PLAYTHROUGH_FAILED ", message)


func _finish() -> void:
	if not _capture.is_empty():
		var file := FileAccess.open(_capture.path_join("record.jsonl"), FileAccess.WRITE)
		file.store_string(JSON.stringify(_meta()) + "\n" + "\n".join(_log) + "\n")
		file.close()
	print("PLAYTHROUGH_%s frames=%d" % ["FAILED" if _failed else "DONE", _drawn])
	get_tree().quit(1 if _failed else 0)


# --- Recording ------------------------------------------------------------------------------------------

## Runs after each frame is drawn, so the state logged is the state that frame showed.
func _on_frame_drawn() -> void:
	if _capture.is_empty() or _main == null:
		return
	var player: Player = _player()
	var sprite := player.get_node(^"Sprite") as AnimatedSprite2D
	var camera := _main.get_node(^"World/WorldCamera") as WorldCamera
	var pixel: PixelCamera = camera.get(&"_pixel") as PixelCamera
	var origin: Vector2 = get_viewport().get_canvas_transform().origin
	var here: Location = SceneRouter.current_location()
	var row: Dictionary = {
		"f": _drawn, "loc": String(here.location_id) if here != null else "",
		"player": [player.global_position.x, player.global_position.y],
		"camera": [camera.global_position.x, camera.global_position.y],
		"smoothed": [pixel.smoothed.x, pixel.smoothed.y], "origin": [origin.x, origin.y],
		"anim": String(sprite.animation), "frame": sprite.frame, "flip": sprite.flip_h,
		"offset": [sprite.offset.x, sprite.offset.y], "facing": [player.facing.x, player.facing.y],
		"device": _device, "fade": (_main.get_node(^"Transition/ScreenFade") as ScreenFade).color.a,
		"prompt": (_main.get_node(^"UI/InteractionPrompt") as Control).visible,
		"notice": _notice().is_open(),
	}
	var image: Image = null
	if not _stretch.is_empty() and _stretch_left > 0:
		image = get_viewport().get_texture().get_image()
		row["png"] = "%s/f%04d.png" % [_stretch, _frames_per_stretch() - _stretch_left]
		image.save_png(_capture.path_join(row["png"]))
		_stretch_left -= 1
	if not _pending_shot.is_empty():
		image = image if image != null else get_viewport().get_texture().get_image()
		image.save_png(_capture.path_join("shots/%s.png" % _pending_shot))
		row["shot"] = _pending_shot
		_pending_shot = ""
	var every: int = int(_args.get("gif-every", "0"))
	if every > 0 and _drawn % every == 0:
		image = image if image != null else get_viewport().get_texture().get_image()
		image.save_png(_capture.path_join("gif/g%05d.png" % _drawn))
	_log.append(JSON.stringify(row))
	_drawn += 1


func _meta() -> Dictionary:
	var prompt := _main.get_node(^"UI/InteractionPrompt") as Control
	# M8: the HUD panel is static UI over the world, masked like the prompt (its fill animates on change).
	var hud := _main.get_node_or_null(^"UI/Hud/Box") as Control
	return {
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"viewport": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
		"snap_transforms": get_viewport().snap_2d_transforms_to_pixel,
		"physics_ticks": Engine.physics_ticks_per_second, "measure": _args.has("measure"),
		"controllers": Input.get_connected_joypads(), "args": OS.get_cmdline_user_args(),
		"prompt_rect": [prompt.global_position.x, prompt.global_position.y, prompt.size.x, prompt.size.y],
		"hud_rect": [] if hud == null else [hud.global_position.x, hud.global_position.y, hud.size.x, hud.size.y],
		"animated_tiles": _animated_tiles,
	}


func _on_location_changed(location_id: StringName) -> void:
	var location: Location = SceneRouter.current_location()
	var box := Rect2()
	for node: Node in location.find_children("*", "", true, false):
		if node is FlickerLight and _args.has("measure"):
			node.set_process(false)
		var layer := node as TileMapLayer
		if layer == null or layer.tile_set == null:
			continue
		for cell: Vector2i in layer.get_used_cells():
			var source := layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
			if source != null and source.get_tile_animation_frames_count(layer.get_cell_atlas_coords(cell)) > 1:
				var rect := Rect2(layer.to_global(layer.map_to_local(cell)) - Vector2(8, 8), Vector2(16, 16))
				box = rect if not box.has_area() else box.merge(rect)
	_animated_tiles[String(location_id)] = [box.position.x, box.position.y, box.size.x, box.size.y]


## Each animation frame of Adrian as a PNG, for the figure match in the analysis.
func _export_sprites() -> void:
	if _capture.is_empty():
		return
	var frames: SpriteFrames = (_player().get_node(^"Sprite") as AnimatedSprite2D).sprite_frames
	for animation: StringName in frames.get_animation_names():
		for i: int in frames.get_frame_count(animation):
			var image: Image = frames.get_frame_texture(animation, i).get_image()
			image.save_png(_capture.path_join("sprites/%s_%d.png" % [animation, i]))


func _unshaded() -> CanvasItemMaterial:
	var material := CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return material


func _frames_per_stretch() -> int:
	return int(_args.get("frames", "360"))


func _player() -> Player:
	return _main.get(&"_player") as Player


func _notice() -> InspectNotice:
	return _main.get_node(^"UI/InspectNotice") as InspectNotice
