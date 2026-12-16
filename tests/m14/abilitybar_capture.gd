extends Node
## Captures the ability bar and the Abilities page for review (agent G2): run only through tools/qa/hidden_run.py
## (hidden desktop, Dummy audio). Isolated: saves under user://test_saves/m14_abilitybar_capture, settings at
## user://test_settings/m14_abilitybar_capture.cfg, both set before Main exists. Boots Main on the quay with the slice
## flag (the bar is Main's `UI/AbilityBar`). Shots, PNGs in `out_dir`:
## 1. the real player's abilities as they report themselves, the Veil just used (its cooldown);
## 3. the journal's Abilities tab with the real abilities (prints JOURNAL_PAGE with the hosted page's class);
## 2. the three abilities as fakes in mixed states (Feed's opening blink, the Veil cooling and refused, Senses on;
##    M14 addendum 3, G2). Prints CAPTURE_DONE.

const MAIN_SCENE := "res://core/main/main.tscn"
const Fakes := preload("res://tests/m14/fixtures/abilitybar_fakes.gd")

@export var out_dir: String = "res://reports/m14/abilitybar"

var _main: Node


func _ready() -> void:
	SaveManager.save_dir = "user://test_saves/m14_abilitybar_capture"
	Audio.settings_path = "user://test_settings/m14_abilitybar_capture.cfg"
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
	var bar := _main.get_node(^"UI/AbilityBar") as AbilityBar
	await _frames(20)
	var veil := get_tree().get_first_node_in_group(&"player").get_node_or_null(^"BloodVeil") as BloodVeil
	if veil != null:
		veil.press(true, Vector2.RIGHT)
	await _frames(3)
	print("REAL_SLOTS %d" % bar.get_slots().size())
	await _shot("1_bar_real_abilities")
	var journal := _main.get_node(^"UI/Journal") as Journal
	journal.open()
	journal.set_tab(Journal.ABILITIES)
	await _frames(3)
	var page := journal.get_abilities_host().get_page()
	print("JOURNAL_PAGE %s" % (page.get_script() as Script).get_global_name() if page != null else "JOURNAL_PAGE none")
	await _shot("3_journal_abilities_keyboard")
	journal.close()
	await _frames(2)
	var real: Array[Node] = get_tree().get_nodes_in_group(AbilityStatus.GROUP)
	for node: Node in real:
		node.remove_from_group(AbilityStatus.GROUP)
	Fakes.install_actions()
	var fakes: Array[Fakes.FakeAbility] = Fakes.three()
	for fake: Fakes.FakeAbility in fakes:
		add_child(fake)
	fakes[2].status.unavailable_reason = AbilityStatus.REASON_NO_TARGET
	fakes[0].status.cooldown_total = 1.6
	fakes[0].status.cooldown_left = 0.7
	fakes[0].status.unavailable_reason = AbilityStatus.REASON_COOLDOWN
	fakes[1].status.active = true
	await _frames(2)
	fakes[2].status.unavailable_reason = AbilityStatus.REASON_NONE  # a feeding opening: the blink
	await _frames(2)
	fakes[0].use_refused.emit(AbilityStatus.REASON_COOLDOWN)
	await _frames(2)
	await _shot("2_bar_three_states")
	Fakes.remove_actions()
	print("CAPTURE_DONE")
	get_tree().quit(0)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(out_dir.path_join(name + ".png"))
	print("CAPTURE %s %s %dx%d" % [name, error_string(image.save_png(path)), image.get_width(), image.get_height()])
