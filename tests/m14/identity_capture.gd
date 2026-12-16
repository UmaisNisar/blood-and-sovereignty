extends Node
## Captures the M14 identity pass in the real game for review (agent V, plan §4D): run only through
## tools/qa/hidden_run.py (hidden desktop, Dummy audio). Isolated: saves under user://test_saves/m14_identity_capture,
## settings at user://test_settings/m14_identity_capture.cfg, both set before Main exists. Boots Main on the quay with
## the slice flag, then saves to `out_dir` (`-- --out=<absolute dir>` overrides it):
## 1. the quay with its townsfolk as drawn; 2. the same mid-gesture (Npc.play_action(GESTURE)) and 3. mid-startle;
## 4. a conversation whose lines carry `[#face=…]` tags, one shot per line (Hanne and the Factor: base, tagged, and a
## face they have no art for, which falls back to the base). Prints CAPTURE per shot and CAPTURE_DONE.

const MAIN_SCENE := "res://core/main/main.tscn"
const LINES: Array[String] = [
	"char_slice_hanne: No tag: the base portrait.",
	"char_slice_hanne: Grim. [#face=grim]",
	"char_slice_hanne: Afraid. [#face=afraid]",
	"char_slice_hanne: Warm. [#face=warm]",
	"char_slice_hanne: Sly: no art, so the base. [#face=sly]",
	"char_slice_factor: Sly. [#face=sly]",
	"char_slice_factor: Grim. [#face=grim]",
	"char_slice_factor: Angry. [#face=angry]",
	"char_slice_factor: Startled. [#face=startled]",
	"char_slice_bram: Afraid. [#face=afraid]",
	"char_slice_bram: Warm. [#face=warm]",
]

@export var out_dir: String = "res://reports/m14/identity/game"

var _main: Node


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	SaveManager.save_dir = "user://test_saves/m14_identity_capture"
	Audio.settings_path = "user://test_settings/m14_identity_capture.cfg"
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	GameState.reset()
	GameState.set_flag(&"flag_slice_active")
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_main.set(&"start_location", &"loc_slice_docks")
	_main.set(&"start_spawn", &"rest")
	add_child(_main)
	await SceneRouter.transition_finished
	await _seconds(1.0)
	await _shot("1_quay_townsfolk")
	var npcs: Array[Npc] = []
	_collect(_main, npcs)
	print("NPCS %d" % npcs.size())
	for npc: Npc in npcs:
		npc.play_action(Npc.GESTURE)
	await _seconds(0.35)
	await _shot("2_quay_gesture")
	await _seconds(1.0)
	for npc: Npc in npcs:
		npc.play_action(Npc.STARTLE)
	await _seconds(0.1)
	await _shot("3_quay_startle")
	await _seconds(1.0)
	var text := "~ faces\n%s\n=> END\n" % "\n".join(LINES)
	EventBus.npc_talk_requested.emit(&"char_slice_hanne", DialogueManager.create_resource_from_text(text), "faces")
	for i: int in LINES.size():
		await _seconds(2.0)
		await _shot("4_face_%02d" % i)
		await _press()
	print("CAPTURE_DONE")
	get_tree().quit(0)


func _collect(node: Node, into: Array[Npc]) -> void:
	if node is Npc:
		into.append(node as Npc)
	for child: Node in node.get_children():
		_collect(child, into)


func _press() -> void:
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(3)
	var release := InputEventAction.new()
	release.action = &"interact"
	Input.parse_input_event(release)
	await _frames(3)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var path := ProjectSettings.globalize_path(out_dir.path_join(name + ".png"))
	print("CAPTURE %s %s %dx%d" % [name, error_string(image.save_png(path)), image.get_width(), image.get_height()])
