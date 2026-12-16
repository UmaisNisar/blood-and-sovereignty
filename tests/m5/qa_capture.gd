extends Node
## QA M5 screenshots (QA harness, not game code). Boots the real main scene and plays the demo scenario
## with injected key events (physical W/A/S/D and E), saving the 640×360 view at each beat: the yard before
## the Ferryman, the first conversation (first line, Adrian's portrait line, the responses), the yard with
## the Ferryman, the attitude-dependent repeat lines, the Ferryman's conversation, the four responses with
## the letter read, and Adrian in front of and behind the Lamplighter (y-sort by feet). `place_at` puts the player near a target between beats; locations change only
## through the real exit.
##
## Run with a window (headless can't render):
##   godot --path . --gpu-index 0 --fixed-fps 60 --scene res://tests/m5/qa_capture.tscn [-- --out=<abs dir>]
## Options:
##   --out=<abs dir>  where the PNGs go (default: reports/m5/qa in the project)
## Each shot is saved at 1× and as a ×3 nearest-neighbour copy (`<name>_x3.png`); the NPC beats also save
## a ×6 crop around the figure (`<name>_crop_x6.png`).
## Exit codes: 0 every shot saved, 1 a step timed out or a save failed.

const MAIN_SCENE: PackedScene = preload("res://core/main/main.tscn")
const TIMEOUT_FRAMES: int = 900
const ZOOM: int = 3
const CROP_ZOOM: int = 6
const CROP_SIZE := Vector2i(96, 64)

var _out: String = ProjectSettings.globalize_path("res://reports/m5/qa")
var _main: Node = null
var _failed: bool = false
var _transitions: int = 0


func _ready() -> void:
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		if parts[0] == "out" and parts.size() > 1:
			_out = parts[1]
	DirAccess.make_dir_recursive_absolute(_out)
	SceneRouter.transition_started.connect(func() -> void: _transitions += 1)
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	await _until(func() -> bool: return SceneRouter.current_location() != null and not SceneRouter.is_transitioning(), "the street")
	await _run()
	print("QA_CAPTURE_%s %s" % ["FAILED" if _failed else "DONE", _out])
	get_tree().quit(1 if _failed else 0)


func _run() -> void:
	# Into the yard through the real east exit.
	_player().place_at(Vector2(912, 248), Vector2i.RIGHT)
	var before: int = _transitions
	_key(KEY_D, true)
	await _until(func() -> bool: return _transitions > before, "the yard exit")
	_key(KEY_D, false)
	await _until(func() -> bool: return not SceneRouter.is_transitioning() and _here() == &"loc_demo_yard", "the yard")
	_player().place_at(Vector2(200, 200), Vector2i.RIGHT)
	await _frames(20)
	await _shot("01_yard_lamplighter_ferryman_absent", _npc(&"Lamplighter"))

	# Adrian behind (feet above) and in front of (feet below) the Lamplighter.
	_player().place_at(_npc(&"Lamplighter").position + Vector2(8, -7), Vector2i.DOWN)
	await _frames(4)
	await _shot("02_adrian_behind_lamplighter", _npc(&"Lamplighter"))
	_player().place_at(_npc(&"Lamplighter").position + Vector2(8, 8), Vector2i.UP)
	await _frames(4)
	await _shot("03_adrian_in_front_of_lamplighter", _npc(&"Lamplighter"))

	# The first conversation.
	await _face(&"Lamplighter")
	await _press(KEY_E)
	await _until(func() -> bool: return _box().is_open(), "the box opening")
	await _press(KEY_E)  # complete the first line
	await _shot("04_dialogue_first_line", null)
	await _press(KEY_E)
	await _until(func() -> bool: return _box().get_speaker_name() == "Adrian", "Adrian's line")
	await _press(KEY_E)
	await _shot("05_dialogue_adrian_portrait_line", null)
	await _press(KEY_E)
	await _until(func() -> bool: return _box().get_speaker_name() == "Lamplighter", "the choice line")
	await _press(KEY_E)
	await _until(func() -> bool: return not _box().get_response_texts().is_empty() and _box().is_line_complete(), "the responses")
	await _shot("06_dialogue_three_responses", null)
	await _press(KEY_E)  # the first response (empathetic)
	for i: int in 10:
		if not _box().is_open():
			break
		await _press(KEY_E)
	await _until(func() -> bool: return not _box().is_open(), "the conversation's end")

	# The Ferryman, present at once.
	_player().place_at(Vector2(520, 236), Vector2i.RIGHT)
	await _frames(20)
	await _shot("07_yard_ferryman_present", _npc(&"Ferryman"))

	# The attitude-dependent repeat line.
	await _face(&"Lamplighter")
	await _press(KEY_E)
	await _until(func() -> bool: return _box().is_open(), "the box reopening")
	await _press(KEY_E)
	await _shot("08_dialogue_repeat_line_cooperative", null)
	await _press(KEY_E)
	await _until(func() -> bool: return not _box().is_open(), "the repeat line's end")

	# The Ferryman's conversation: he stands at the bottom of the yard, next to the box's top edge.
	await _face(&"Ferryman")
	await _press(KEY_E)
	await _until(func() -> bool: return _box().is_open(), "the Ferryman's box")
	await _press(KEY_E)
	await _shot("09_dialogue_ferryman_line", _npc(&"Ferryman"))
	await _finish()

	# A new game's state with the letter read (the study inspect's own consequence, applied directly here:
	# the scenario suite covers reading it through the real door), then the intimidating response.
	GameState.reset()
	GameState.apply_consequence(&"csq_demo_read_letter", &"qa_capture")
	await _face(&"Lamplighter")
	await _press(KEY_E)
	await _until(func() -> bool: return _box().is_open(), "the box with the letter read")
	for i: int in 6:
		if not _box().get_response_texts().is_empty() and _box().is_line_complete():
			break
		await _press(KEY_E)
	await _shot("10_dialogue_four_responses", null)
	for i: int in 2:
		await _press(KEY_S)
	await _press(KEY_E)
	await _finish()
	await _face(&"Lamplighter")
	await _press(KEY_E)
	await _until(func() -> bool: return _box().is_open(), "the fearful repeat line")
	await _press(KEY_E)
	await _shot("11_dialogue_repeat_line_fearful", null)
	await _finish()


## Presses `interact` until the box closes.
func _finish() -> void:
	for i: int in 12:
		if not _box().is_open():
			return
		await _press(KEY_E)
	await _until(func() -> bool: return not _box().is_open(), "the conversation's end")


func _face(npc_name: StringName) -> void:
	_player().place_at(_npc(npc_name).position + Vector2(-20, 0), Vector2i.RIGHT)
	_key(KEY_D, true)
	await _frames(20)
	_key(KEY_D, false)
	await _frames(4)
	var interactor := _player().get_node(^"Interactor") as Interactor
	await _until(func() -> bool: return interactor.target != null and interactor.target.get_parent() == _npc(npc_name), "facing " + npc_name)


func _shot(shot_name: String, crop_around: Node2D) -> void:
	if _failed:
		return
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var ok: bool = image.save_png(_out.path_join(shot_name + ".png")) == OK
	var big: Image = image.duplicate() as Image
	big.resize(image.get_width() * ZOOM, image.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	ok = big.save_png(_out.path_join("%s_x%d.png" % [shot_name, ZOOM])) == OK and ok
	if crop_around != null:
		var screen: Vector2 = get_viewport().get_canvas_transform() * crop_around.global_position
		var corner := Vector2i(screen) - Vector2i(floori(CROP_SIZE.x / 2.0), CROP_SIZE.y - 16)
		corner = corner.clamp(Vector2i.ZERO, Vector2i(image.get_width(), image.get_height()) - CROP_SIZE)
		var crop: Image = image.get_region(Rect2i(corner, CROP_SIZE))
		crop.resize(CROP_SIZE.x * CROP_ZOOM, CROP_SIZE.y * CROP_ZOOM, Image.INTERPOLATE_NEAREST)
		ok = crop.save_png(_out.path_join("%s_crop_x%d.png" % [shot_name, CROP_ZOOM])) == OK and ok
	print("QA_CAPTURE %s %dx%d %s" % [shot_name, image.get_width(), image.get_height(), "saved" if ok else "FAILED"])
	if not ok:
		_failed = true


func _press(key: Key) -> void:
	_key(key, true)
	await _frames(3)
	_key(key, false)
	await _frames(6)


func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _until(done: Callable, what: String) -> void:
	if _failed:
		return
	for i: int in TIMEOUT_FRAMES:
		if done.call():
			return
		await get_tree().physics_frame
	_failed = true
	printerr("QA_CAPTURE timed out waiting for ", what)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _here() -> StringName:
	var here: Location = SceneRouter.current_location()
	return here.location_id if here != null else &""


func _npc(npc_name: StringName) -> Npc:
	return SceneRouter.current_location().get_sorted_root().get_node_or_null(NodePath(String(npc_name))) as Npc


func _player() -> Player:
	return _main.get(&"_player") as Player


func _box() -> DialogueBox:
	return _main.get_node(^"UI/DialogueBox") as DialogueBox
