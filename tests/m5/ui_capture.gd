extends Node
## M5 dialogue box screenshots (QA harness, not game code). Boots the real main scene, waits for the demo
## street, drives Main's own DialogueBox (UI/DialogueBox) and saves the 640×360 view for each scripted step.
## The texts are layout samples for the capture only, not game content.
##
## Run with a window (headless runs can't render):
##   godot --path . --scene res://tests/m5/ui_capture.tscn [-- --out=<abs dir>] [--zoom=<n>]
## Options:
##   --out=<abs dir>  where the PNGs go (default: reports/m5/ui in the project)
##   --zoom=<n>       also save an n× nearest-neighbour copy of each shot, for inspecting pixels
## Exit codes: 0 saved, 1 the street never loaded or a save failed.

const MAIN_SCENE: PackedScene = preload("res://core/main/main.tscn")
const PORTRAIT: Texture2D = preload("res://assets/portraits/portrait_adrian.png")
const TIMEOUT_FRAMES: int = 900
const LONG_LINE := "Every lamp from the chapel to the river went dark at the same hour, and the watch says the wind did it, though there was no wind, and the oil was full, and the wicks were trimmed that evening by my own hand. Someone wanted this street dark tonight, sir, and I would rather not know who."


## Hands the box one scripted step per call; the last call ends the conversation.
class ScriptedSession extends DialogueSession:
	var steps: Array[DialogueStep] = []

	func start(_dialogue: Resource, _start: String, _character_id: StringName) -> DialogueStep:
		return _next()

	func advance() -> DialogueStep:
		return _next()

	func choose(_index: int) -> DialogueStep:
		return _next()

	func _next() -> DialogueStep:
		if steps.is_empty():
			var end := DialogueStep.new()
			end.is_end = true
			return end
		return steps.pop_front() as DialogueStep


var _out: String = ProjectSettings.globalize_path("res://reports/m5/ui")
var _zoom: int = 1
var _session: ScriptedSession = null


func _ready() -> void:
	for raw: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = raw.trim_prefix("--").split("=", true, 1)
		if parts[0] == "out" and parts.size() > 1:
			_out = parts[1]
		elif parts[0] == "zoom" and parts.size() > 1:
			_zoom = maxi(1, parts[1].to_int())
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Node = MAIN_SCENE.instantiate()
	add_child(main)
	if not await _street_ready():
		printerr("UI_CAPTURE the demo street never loaded")
		get_tree().quit(1)
		return
	# Main's own box: a second one would also answer each request and open the null dialogue.
	var box := main.get_node(^"UI/DialogueBox") as DialogueBox
	box.characters_per_second = 0.0
	box.session_factory = _make_session
	var ok: bool = true
	ok = await _capture(box, _with_portrait_and_three_responses(), "dialogue_portrait_3_responses") and ok
	ok = await _capture(box, _without_portrait_long_line(), "dialogue_no_portrait_long_line") and ok
	ok = await _capture(box, _no_name_long_line_four_responses(), "dialogue_no_name_long_line_4_responses") and ok
	print("UI_CAPTURE_DONE ", _out)
	get_tree().quit(0 if ok else 1)


func _street_ready() -> bool:
	for i: int in TIMEOUT_FRAMES:
		var here: Location = SceneRouter.current_location()
		if here != null and not SceneRouter.is_transitioning():
			return true
		await get_tree().process_frame
	return false


func _make_session() -> DialogueSession:
	return _session


## Opens a conversation of one `step`, saves the view, then lets the box close.
func _capture(box: DialogueBox, step: DialogueStep, file_name: String) -> bool:
	_session = ScriptedSession.new()
	_session.steps = [step]
	EventBus.npc_talk_requested.emit(&"char_capture", null, "")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = _out.path_join(file_name + ".png")
	var ok: bool = image.save_png(path) == OK
	print("UI_CAPTURE %s %dx%d %s" % [path, image.get_width(), image.get_height(), "saved" if ok else "FAILED"])
	if ok and _zoom > 1:
		image.resize(image.get_width() * _zoom, image.get_height() * _zoom, Image.INTERPOLATE_NEAREST)
		ok = image.save_png(_out.path_join("%s_x%d.png" % [file_name, _zoom])) == OK
	await get_tree().process_frame
	var interact := InputEventAction.new()
	interact.action = &"interact"
	interact.pressed = true
	get_tree().root.push_input(interact)
	return ok and not box.is_open()


func _step(speaker: String, portrait: Texture2D, text: String, responses: PackedStringArray) -> DialogueStep:
	var step := DialogueStep.new()
	step.speaker_name = speaker
	step.portrait = portrait
	step.text = text
	for response_text: String in responses:
		var view := DialogueResponseView.new()
		view.text = response_text
		step.responses.append(view)
	return step


func _with_portrait_and_three_responses() -> DialogueStep:
	return _step("Adrian", PORTRAIT, "The lamps on this street were lit an hour ago. Somebody put them out again, one by one.",
			PackedStringArray([
				"You look cold. Come and stand by the light a moment.",
				"I could make the next hour very unpleasant for you.",
				"Your ladder is still wet. You were up there after the rain.",
			]))


func _without_portrait_long_line() -> DialogueStep:
	return _step("Lamplighter", null, LONG_LINE, PackedStringArray())


func _no_name_long_line_four_responses() -> DialogueStep:
	return _step("", null, LONG_LINE, PackedStringArray([
		"Who told you to light them early?",
		"Then we will find out together.",
		"The wind, of course. Wind is so very selective.",
		"A response written far too long for the single row it is given, to show where the ellipsis falls.",
	]))
