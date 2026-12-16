extends Node
## Captures agent UI2's M14 addendum-3 screens for review (G3, G6, G9, G10, G12): run only through
## tools/qa/hidden_run.py (hidden desktop, Dummy audio). Isolated: saves under user://test_saves/m14_screens_capture,
## settings at user://test_settings/m14_screens_capture.cfg, both set before Main exists. Boots Main on the quay with
## the slice flag, then saves PNGs to `out_dir` (`-- --out=<absolute dir>` overrides it):
## 1. the HUD in play: Health and the night, the three abilities, no objective drawn over play;
## 2. an objective change: the "New objective" notice (top right), the only notice on screen;
## 3. a pick-up notice with its dismiss key, while a hint waits its turn;
## 4. the operations board at dusk with the slice's real operations (the warehouse selected), then 5. the seal
##    selected with a plan; 6. the board with a briefing written to the dossier convention;
## 7. the dawn report with a full night (every section), 8. scrolled to its end.
## Prints CAPTURE_DONE.

const MAIN_SCENE := "res://core/main/main.tscn"
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const CONVENTION := "Sable's warehouse at the east end of the Lowtown quay.\nWhy: Hanne's contact says the people " \
		+ "taken from the quay are held there tonight.\nKnown: Two guards on the gate; a grate at the back of the " \
		+ "yard.\nRisk: If the alarm goes up, the captives may be moved before dawn.\nChanges: Freeing them may turn " \
		+ "the quay against Sable."

@export var out_dir: String = "res://reports/m14/screens"

var _main: Node


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	SaveManager.save_dir = "user://test_saves/m14_screens_capture"
	Audio.settings_path = "user://test_settings/m14_screens_capture.cfg"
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
	var ui := _main.get_node(^"UI")
	var toast := ui.get_node(^"PickupToast") as GuidanceCard
	var hint := ui.get_node(^"HintCard") as GuidanceCard
	toast.clear()
	hint.clear()
	EventBus.player_health_changed.emit(64, 100)
	await _seconds(0.5)
	await _shot("1_hud_in_play")
	var tracker := ui.get_node(^"ObjectiveTracker") as ObjectiveTracker
	tracker.set_line("Free the people held in Sable's warehouse, then deal with the Factor.")
	await _seconds(1.0)
	await _shot("2_objective_notice")
	toast.clear()
	toast.push(&"capture_item", "Picked up: Tally slip", "Sable's count of the people taken. Proof of the trade.",
			"{journal} Journal › Notes")
	hint.push(&"capture_hint", "", "Kept papers wait in the journal, under Notes.")
	await _seconds(1.0)
	await _shot("3_pickup_notice_hint_waiting")
	toast.clear()
	hint.clear()
	await _board()
	await _dawn()
	print("CAPTURE_DONE")
	get_tree().quit(0)


func _board() -> void:
	var cycle := Fakes.FakeNightCycle.new()
	add_child(cycle)
	var registry := load(OperationRegistry.PATH) as OperationRegistry
	var offered: Array[OperationData] = []
	for id: StringName in [&"op_slice_warehouse", &"op_slice_factor_squeeze", &"op_slice_factor_removal"]:
		var operation: OperationData = registry.find(id)
		if operation != null:
			offered.append(operation)
	cycle.offered = offered
	cycle.operation_registry = registry
	cycle.expectations = {&"op_slice_factor_squeeze": OperationResult.PARTIAL,
			&"op_slice_factor_removal": OperationResult.FAILURE}
	var board := (load("res://ui/hq/operations_board.tscn") as PackedScene).instantiate() as OperationsBoard
	board.night_cycle = cycle
	board.headquarters = Fakes.FakeHeadquarters.new()
	add_child(board.headquarters)
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	layer.add_child(board)
	board.open()
	await _seconds(0.3)
	await _shot("4_board_dusk")
	board.choose()  # plan the warehouse
	board.select_note(&"op_slice_factor_squeeze")
	board.choose()
	board.call(&"_select", 99)  # the seal
	await _seconds(0.3)
	await _shot("5_board_seal_selected")
	board.close()
	var copy := offered[0].duplicate() as OperationData
	copy.briefing = CONVENTION
	offered[0] = copy
	cycle.offered = offered
	cycle.planned = &""
	board.open()
	await _seconds(0.3)
	await _shot("6_board_dossier_convention")
	board.close()
	layer.queue_free()


func _dawn() -> void:
	var report := DawnReport.new()
	report.night = 3
	report.forced_retreat = false
	report.entries = [{"operation": &"op_slice_warehouse", "title": "The Sable warehouse",
			"result": OperationResult.SUCCESS, "text": "The people held in the warehouse are free. The Factor's men "
			+ "will be counting empty cages by morning."}, {"operation": &"op_slice_factor_squeeze",
			"title": "Squeeze the Factor", "result": OperationResult.PARTIAL,
			"text": "{who} reached the counting-house; the Factor listened, but promised nothing."}]
	report.assignee_name = "Your contacts"
	var politics := PoliticsReport.new()
	politics.attribution_lines = PackedStringArray(["Sable blames the dockhands for the open cages."])
	politics.event_lines = PackedStringArray(["House Draven doubles the watch on its cellars (greybox)."])
	politics.recovery_lines = PackedStringArray(["House Morvane fills an empty post (greybox)."])
	politics.rumours = PackedStringArray(["They say something hunts Sable's men after dark."])
	report.politics = politics
	report.political_lines = politics.all_lines()
	report.roster_lines = PackedStringArray(["Ivo is still changing."])
	report.money_change = 25
	report.blood_reserve_change = -10
	report.notoriety_change = 1
	var dawn := _main.get_node(^"UI/DawnReport") as DawnReportScreen
	dawn.show_report(report)
	await _seconds(0.4)
	await _shot("7_dawn_report")
	for i: int in 12:
		(dawn.get_node(^"Box/Scroll") as ScrollContainer).scroll_vertical += MenuStyle.ROW_PITCH
	await _seconds(0.3)
	await _shot("8_dawn_report_end")
	dawn.close()


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _seconds(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(out_dir.path_join(name + ".png"))
	print("CAPTURE %s %s %dx%d" % [name, error_string(image.save_png(path)), image.get_width(), image.get_height()])
