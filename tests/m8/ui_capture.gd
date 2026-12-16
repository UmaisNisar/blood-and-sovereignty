extends Node
## Screenshots of the M8 presentation at 640×360, in a real window (headless can't render), in the real Main:
## the HUD at several values, the HUD hidden under the pause menu, the debug menu's Combat page, and a hit's
## feedback (flash, sparks) with the hitbox overlay on, on a test-only greybox target. Nothing is saved.
##
##   & $env:GODOT_BIN --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m8/ui_capture.tscn -- --capture=<absolute dir>
##
## Each shot is saved at 1× and as a ×3 nearest-neighbour copy (`<name>_x3.png`). Prints `CAPTURE <path>` per
## shot, `HUD_CHECK` lines (the bar pixels have their palette colours and lengths, and the HUD
## is gone under the pause menu), then `CAPTURE_DONE`. Exit 0 done, 1 a shot or a check failed, 2 bad
## arguments.

const MAIN_SCENE := "res://core/main/main.tscn"
const ZOOM := 3
const TIMEOUT_FRAMES := 600
## Where the Health and Blood fills start (Box (8, 8) + track (10, 1) or (10, 11) + fill (1, 1)).
const HEALTH_FILL_AT := Vector2i(19, 10)
const NIGHT_1 := Color("#0B0E1A")

var _dir: String = ""
var _failed: bool = false
var _main: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_dir = arg.trim_prefix("--capture=")
	if _dir.is_empty() or not _dir.is_absolute_path():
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
	add_child(_main)
	await _settled()
	var hud := _main.get_node_or_null(^"UI/Hud") as Hud
	if hud == null:
		_fail("no UI/Hud in main.tscn")
		get_tree().quit(1)
		return

	# The HUD: full, then low Health and part Blood, then nearly empty.
	EventBus.player_health_changed.emit(100, 100)
	await _shot("m8_hud_full.png")
	_hud_check("full", true, Vector2i(64, 64))
	EventBus.player_health_changed.emit(18, 100)
	await _shot("m8_hud_low_health.png")
	_hud_check("low health", true, Vector2i(11, 28))
	EventBus.player_health_changed.emit(1, 100)
	await _shot("m8_hud_nearly_empty.png")
	_hud_check("nearly empty", true, Vector2i(1, 0))

	# Under the pause menu the HUD is hidden.
	await _act(&"pause")
	await _frames(4)
	await _shot("m8_hud_hidden_under_pause.png")
	_hud_check("under pause", false, Vector2i.ZERO)
	await _act(&"cancel")
	await _frames(4)

	# The debug menu's Combat page.
	EventBus.player_health_changed.emit(62, 100)
	var debug := _main.get_node_or_null(^"UI/DebugMenu") as DebugMenu
	if debug != null:
		await _act(DebugMenu.TOGGLE_ACTION)
		debug.show_page(DebugMenu.Page.COMBAT)
		await _shot("m8_debug_combat.png")
		debug.get_combat_section().toggle_overlay()
		await _act(DebugMenu.TOGGLE_ACTION)
		await _frames(2)
	else:
		_fail("no UI/DebugMenu")

	# A hit on a greybox target beside Adrian, with the overlay on. The feedback's clock is frozen so the
	# flash is still showing when the frame is grabbed; hit-stop is ended before the shot.
	await _hit_shot()
	print("CAPTURE_DONE")
	get_tree().quit(1 if _failed else 0)


func _hit_shot() -> void:
	var player := _player()
	var feedback := _main.get_node_or_null(^"CombatFeedback") as CombatFeedback
	if player == null or feedback == null:
		_fail("no player or no CombatFeedback")
		return
	var target := Node2D.new()
	target.name = "CaptureTarget"
	var health := Health.new()
	health.name = "Health"
	target.add_child(health)
	var image := Image.create(12, 24, false, Image.FORMAT_RGBA8)
	image.fill(Color("#5C606B"))
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.offset = Vector2(0, -12)
	target.add_child(sprite)
	var hurtbox := Hurtbox.new()
	hurtbox.hit_mask = CombatLayers.PLAYER_HIT
	hurtbox.flash_visual = ^"../Sprite"
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 20)
	shape.shape = rect
	shape.position = Vector2(0, -10)
	hurtbox.add_child(shape)
	target.add_child(hurtbox)
	var hitbox := Hitbox.new()
	var hit_shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	hit_shape.shape = circle
	hitbox.add_child(hit_shape)
	target.add_child(hitbox)
	player.get_parent().add_child(target)
	target.global_position = player.global_position + Vector2(28, 0)
	hitbox.position = Vector2(-14, -10)
	hitbox.activate(Vector2.LEFT)  # drawn by the overlay; it can't hit anyone (no enemy hurtbox overlaps)
	await _frames(2)
	var frozen: int = Time.get_ticks_usec()
	feedback.now_usec = func() -> int: return frozen
	var info := DamageInfo.make(10, Vector2.RIGHT, 0.0, DamageInfo.MELEE, false)
	info.position = target.global_position + Vector2(0, -12)
	EventBus.hit_landed.emit(info, hurtbox)
	feedback.hit_stop.end()
	await _shot("m8_hit_flash_sparks_overlay.png")
	feedback.now_usec = Callable()
	feedback.update()
	await _frames(30)
	await _shot("m8_after_hit_overlay.png")
	target.queue_free()


## The Health fill is `widths.x` long (since M14 addendum 2 the HUD has no panel: an icon-led bar whose fill starts at
## HEALTH_FILL_AT; since §4C, G3, there is no Blood bar, so `widths.y` is unused); or, when not `shown`, the Health
## fill's first pixel is gone.
func _hud_check(step: String, shown: bool, widths: Vector2i) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var ok: bool
	if shown:
		var health_width := _run_length(image, HEALTH_FILL_AT, Hud.HEALTH_FILL)
		ok = health_width == widths.x
		print("HUD_CHECK %s health_px=%d expected=%d ok=%s" % [step, health_width, widths.x, ok])
	else:
		var pixel: Color = image.get_pixel(HEALTH_FILL_AT.x, HEALTH_FILL_AT.y)
		ok = not _same(pixel, Hud.HEALTH_FILL)
		print("HUD_CHECK %s hidden pixel=%s ok=%s" % [step, pixel.to_html(false), ok])
	if not ok:
		_failed = true


## How many pixels of `colour` run rightwards from `from`.
func _run_length(image: Image, from: Vector2i, colour: Color) -> int:
	var length: int = 0
	while from.x + length < image.get_width() and _same(image.get_pixel(from.x + length, from.y), colour):
		length += 1
	return length


func _same(a: Color, b: Color) -> bool:
	return a.r8 == b.r8 and a.g8 == b.g8 and a.b8 == b.b8


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D if get_tree().has_group(&"player") \
			else _player_by_class()


func _player_by_class() -> Node2D:
	var location: Location = SceneRouter.current_location()
	if location == null:
		return null
	for child: Node in location.get_sorted_root().get_children():
		if child is Player:
			return child as Node2D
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


func _fail(why: String) -> void:
	printerr("ui_capture: " + why)
	_failed = true


func _shot(file_name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = _dir.path_join(file_name)
	var big: Image = image.duplicate()
	big.resize(image.get_width() * ZOOM, image.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	var ok: bool = image.save_png(path) == OK
	ok = big.save_png(path.get_basename() + "_x%d.png" % ZOOM) == OK and ok
	if not ok:
		_fail("could not save %s" % path)
		return
	print("CAPTURE %s %dx%d" % [path, image.get_width(), image.get_height()])
