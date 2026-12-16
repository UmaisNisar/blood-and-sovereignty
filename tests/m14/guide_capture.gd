extends Node
## Captures the M14 guidance UI for review (agent G): run only through tools/qa/hidden_run.py (hidden desktop,
## Dummy audio). Isolated: saves under user://test_saves/m14_guide_capture, settings at
## user://test_settings/m14_guide_capture.cfg, both set before Main exists. Boots Main on the quay with the slice
## flag, starts the quest, picks up the tally slip (tracker, toast, hint card), then shows each journal tab and
## the operations board, saving a PNG of each to `out_dir`, and prints CAPTURE_DONE.

const MAIN_SCENE := "res://core/main/main.tscn"

@export var out_dir: String = "res://reports/m14/guide"

var _main: Node


func _ready() -> void:
	SaveManager.save_dir = "user://test_saves/m14_guide_capture"
	Audio.settings_path = "user://test_settings/m14_guide_capture.cfg"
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
	GameState.apply_consequence(&"csq_slice_op_start", &"capture")
	GameState.apply_consequence(&"csq_slice_tally_slip", &"capture")
	await _frames(40)
	await _shot("1_hud_tracker_toast_hint")
	GameState.apply_consequence(&"csq_slice_intel_read", &"capture")
	var journal := _main.get_node(^"UI/Journal") as Journal
	journal.open()
	for tab: StringName in Journal.TABS:
		journal.set_tab(tab)
		await _frames(4)
		await _shot("2_journal_" + String(tab))
	journal.set_tab(Journal.NOTES)
	journal.call(&"_set_details", true)
	await _frames(2)
	await _shot("3_journal_notes_reading")
	journal.close()
	EventBus.operations_board_requested.emit()
	await _frames(4)
	await _shot("4_operations_board")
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
