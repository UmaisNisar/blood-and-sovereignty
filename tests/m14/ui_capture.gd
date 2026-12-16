extends Node
## Captures the M14 addendum-2 UI for review (UI agent, F1/F3): run only through tools/qa/hidden_run.py (hidden
## desktop, Dummy audio). Isolated: saves under user://test_saves/m14_ui_capture, settings at
## user://test_settings/m14_ui_capture.cfg, both set before Main exists. Boots Main on the quay with the slice flag,
## then saves a PNG of each to `out_dir` (`-- --out=<absolute dir>` overrides it):
## 1. the HUD in play (the tracker's objective notice, the pick-up toast, a hint card);
## 2. the same a few seconds later (the tracker settled to its subtle line), with the interaction prompt;
## 3. the ability bar with six fake abilities in mixed states, one refused;
## 4. a hint card alone, with a long text;
## 5. the dialogue box for a speaker with a portrait, then 6. one without (the quay contact);
## 7. the pause menu; 8. the HUD at low Health and Blood, mid-pulse after a restore.
## Prints CAPTURE_DONE.

const MAIN_SCENE := "res://core/main/main.tscn"
const Fakes := preload("res://tests/m14/fixtures/abilitybar_fakes.gd")

@export var out_dir: String = "res://reports/m14/ui"

var _main: Node


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	SaveManager.save_dir = "user://test_saves/m14_ui_capture"
	Audio.settings_path = "user://test_settings/m14_ui_capture.cfg"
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
	await _frames(10)
	GameState.apply_consequence(&"csq_slice_op_start", &"capture")
	await _frames(20)
	GameState.apply_consequence(&"csq_slice_tally_slip", &"capture")
	await _frames(30)
	await _shot("1_hud_play")
	await _seconds(4.5)
	EventBus.interaction_prompt_changed.emit("Inspect")
	await _frames(2)
	await _shot("2_hud_settled")
	EventBus.interaction_prompt_changed.emit("")
	await _ability_bar()
	var hint := _main.get_node(^"UI/HintCard") as GuidanceCard
	var toast := _main.get_node(^"UI/PickupToast") as GuidanceCard
	hint.clear()
	toast.clear()
	hint.push(&"capture_hint", "", "Press {interact} to read what you find. Kept papers wait in the journal, "
			+ "under Notes, until you need them again; nothing here is ever lost.")
	await _seconds(1.0)
	await _shot("4_hint_card")
	hint.clear()
	EventBus.npc_talk_requested.emit(&"char_slice_hanne", load("res://content/dialogue/slice_docks.dialogue"),
			"hanne")
	await _seconds(3.0)
	await _shot("5_dialogue_portrait")
	await _close_dialogue()
	EventBus.npc_talk_requested.emit(&"char_slice_contact", load("res://content/dialogue/slice_hq.dialogue"),
			"contact_packet")
	await _seconds(3.5)
	await _shot("6_dialogue_no_portrait")
	await _close_dialogue()
	var pause := _main.get_node(^"UI/PauseMenu") as PauseMenu
	pause.open()
	await _frames(4)
	await _shot("7_pause_menu")
	pause.close()
	await _frames(4)
	EventBus.player_health_changed.emit(18, 100)
	await _frames(4)
	EventBus.player_health_changed.emit(46, 100)
	await _seconds(0.12)
	await _shot("8_hud_restore_pulse")
	print("CAPTURE_DONE")
	get_tree().quit(0)


func _ability_bar() -> void:
	var real: Array[Node] = get_tree().get_nodes_in_group(AbilityStatus.GROUP)
	for node: Node in real:
		node.remove_from_group(AbilityStatus.GROUP)
	Fakes.install_actions()
	var fakes: Array[Fakes.FakeAbility] = Fakes.three()  # M14 addendum 3, G2
	for fake: Fakes.FakeAbility in fakes:
		add_child(fake)
	fakes[2].status.unavailable_reason = AbilityStatus.REASON_NO_TARGET
	fakes[0].status.cooldown_total = 1.6
	fakes[0].status.cooldown_left = 0.7
	fakes[0].status.unavailable_reason = AbilityStatus.REASON_COOLDOWN
	fakes[1].status.active = true
	await _frames(2)
	fakes[0].use_refused.emit(AbilityStatus.REASON_COOLDOWN)
	await _frames(2)
	await _shot("3_ability_bar")
	for fake: Fakes.FakeAbility in fakes:
		fake.queue_free()
	for node: Node in real:
		node.add_to_group(AbilityStatus.GROUP)
	Fakes.remove_actions()
	await _frames(2)


## Steps the open conversation to its end (interact presses, as the player would).
func _close_dialogue() -> void:
	var box := _main.get_node(^"UI/DialogueBox") as DialogueBox
	var guard: int = 0
	while box.is_open() and guard < 60:
		guard += 1
		var press := InputEventAction.new()
		press.action = &"interact"
		press.pressed = true
		Input.parse_input_event(press)
		await _frames(3)
		var release := InputEventAction.new()
		release.action = &"interact"
		Input.parse_input_event(release)
		await _frames(3)
	await _frames(4)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)  # what the screen shows: see-through UI leaves the framebuffer's alpha below 1
	var path := ProjectSettings.globalize_path(out_dir.path_join(name + ".png"))
	print("CAPTURE %s %s %dx%d" % [name, error_string(image.save_png(path)), image.get_width(), image.get_height()])
