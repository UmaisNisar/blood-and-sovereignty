extends Node
## Captures M14 §4G (F4) in the real game for review: run only through tools/qa/hidden_run.py (hidden desktop, Dummy
## audio). Isolated: saves under user://test_saves/m14_fun_explore_capture and settings at
## user://test_settings/m14_fun_explore_capture.cfg, both set before Main exists. Boots Main on the quay at night 2
## after the slice's dawn (captives free, Lowtown disturbed twice on night 1, so the quay is watchful), shows the quay
## with the night-2 event, the boat lead's pieces and the yard guards, then opens the journal on a lead and saves PNGs
## to `out_dir`; prints CAPTURE_DONE. With the user argument `--night4`: night 4 instead, the mission open as F5's
## safehouse, the coal lad asked after and both quay guards down, so the warden, F5's door and the lookouts show;
## `--night3`: night 3, Sable's collector at the fishwife's stall.

const MAIN_SCENE := "res://core/main/main.tscn"

@export var out_dir: String = "res://reports/m14/fun_explore"

var _main: Node


func _ready() -> void:
	SaveManager.save_dir = "user://test_saves/m14_fun_explore_capture"
	Audio.settings_path = "user://test_settings/m14_fun_explore_capture.cfg"
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	GameState.reset()
	GameState.set_flag(&"flag_slice_active")
	GameState.set_night(1)
	GuardWariness.record(GuardWariness.LOWTOWN, GuardWariness.Kind.ALARM)
	GuardWariness.record(GuardWariness.LOWTOWN, GuardWariness.Kind.BODY)
	var night4: bool = "--night4" in OS.get_cmdline_user_args()
	var night3: bool = "--night3" in OS.get_cmdline_user_args()
	GameState.set_night(4 if night4 else (3 if night3 else 2))
	if night4:
		GameState.set_flag(&"flag_contact_hanne_mission")
		for id: StringName in [&"csq_event_lad_asked", &"csq_slice_quay_guard_a_fought", &"csq_slice_quay_guard_b_fed"]:
			GameState.apply_consequence(id, &"capture")
	for id: StringName in [&"csq_slice_op_start", &"csq_slice_captives_freed", &"csq_lead_coin_heard",
			&"csq_lead_cart_looked", &"csq_lead_cart_chalk"]:
		GameState.apply_consequence(id, &"capture")
	GameState.set_flag(&"flag_slice_dawn_passed")
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_main.set(&"start_location", &"loc_slice_docks")
	_main.set(&"start_spawn", &"rest")
	add_child(_main)
	await SceneRouter.transition_finished
	await _frames(30)
	var event := get_tree().root.find_child("EventCartWithoutLamps", true, false) as CanvasItem
	var guards: Array[String] = []
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		if node is Guard:
			guards.append("%s:%s" % [node.name, GuardWariness.Level.keys()[(node as Guard).get_wariness()]])
	print("CHECK event_night2_shown=%s guards=%s" % [event != null and event.is_visible_in_tree(), guards])
	if night3:
		var collector := get_tree().root.find_child("Collector", true, false) as CanvasItem
		print("CHECK night3 collector_shown=%s" % [collector != null and collector.is_visible_in_tree()])
		await _shot("4_quay_night3_collector")
		print("CAPTURE_DONE")
		get_tree().quit(0)
		return
	if night4:
		var points: Array[String] = []
		for name: String in ["Warden", "WardenHook", "MissionRoom", "CoalLadHook"]:
			var node := get_tree().root.find_child(name, true, false) as Node2D
			points.append("%s:%s:%s" % [name, node.position if node != null else "none",
					node != null and node.is_visible_in_tree()])
		print("CHECK night4=%s" % [points])
		await _shot("3_quay_night4_warden_lookouts")
		print("CAPTURE_DONE")
		get_tree().quit(0)
		return
	await _shot("1_quay_night2_event")
	var journal := _main.get_node(^"UI/Journal") as Journal
	journal.open()
	journal.set_tab(Journal.OBJECTIVES)
	await _frames(4)
	var listed := journal.get_listed()
	print("CHECK journal_listed=%s" % [listed])
	journal.set(&"_selected", &"quest_lead_grey_cart")
	journal.refresh()
	await _frames(4)
	print("CHECK lead_page=%s" % [" | ".join(journal.get_detail_texts())])
	print("CHECK ledger=%s" % [" | ".join(journal.get_quest_texts())])
	await _shot("2_journal_lead_page")
	journal.close()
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
