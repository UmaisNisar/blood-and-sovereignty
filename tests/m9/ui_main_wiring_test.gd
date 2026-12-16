extends GdUnitTestSuite
## The M9 screens in the real main scene (M9 plan D16): the board, the build prompt and the dawn report sit under
## UI beside the other menus (above the HUD, below the debug menu); the HQ screen timer sits beside the combat
## clock; the EventBus requests and NightCycle.dawn_reported open them, the HUD hides under them and the timer
## counts while they are open. Uses the real autoloads.

const MAIN_SCENE := "res://core/main/main.tscn"
const TIMEOUT_MS := 4000

var _main: Node = null
var _saved_fades: Array[float] = []


func before_test() -> void:
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)


func after_test() -> void:
	_main.free()
	_main = null
	SceneRouter.setup(null, null, null, null)
	SceneRouter.fade_out_seconds = _saved_fades[0]
	SceneRouter.fade_in_seconds = _saved_fades[1]
	SceneRouter.first_fade_in_seconds = _saved_fades[2]
	GameState.reset()


func test_the_screens_are_under_ui_between_the_hud_and_the_debug_menu() -> void:
	var ui := _main.get_node(^"UI")
	var debug_index: int = ui.get_node(^"DebugMenu").get_index()
	for path: NodePath in [^"OperationsBoard", ^"FacilityPrompt", ^"DawnReport"]:
		var screen := ui.get_node_or_null(path) as HqScreen
		assert_object(screen).override_failure_message(String(path)).is_not_null()
		assert_int(screen.get_index()).is_greater(ui.get_node(^"Hud").get_index())
		assert_int(screen.get_index()).is_less(debug_index)
		assert_bool(screen.visible).is_false()
	assert_object(_main.get_node_or_null(^"UI/OperationsBoard") as OperationsBoard).is_not_null()
	assert_object(_main.get_node_or_null(^"UI/FacilityPrompt") as FacilityPrompt).is_not_null()
	assert_object(_main.get_node_or_null(^"UI/DawnReport") as DawnReportScreen).is_not_null()
	var clock := _main.get_node_or_null(^"HqScreenClock") as HqScreenClock
	assert_object(clock).is_not_null()
	assert_object(get_tree().get_first_node_in_group(HqScreenClock.GROUP)).is_same(clock)


func test_the_requests_open_the_screens_and_the_hud_hides_and_the_timer_counts() -> void:
	var hud := _main.get_node(^"UI/Hud") as Hud
	var clock := _main.get_node(^"HqScreenClock") as HqScreenClock
	var board := _main.get_node(^"UI/OperationsBoard") as OperationsBoard
	EventBus.operations_board_requested.emit()
	assert_bool(board.is_open()).is_true()
	assert_bool(hud.visible).is_false()
	var before: float = clock.hq_seconds
	var started: int = Time.get_ticks_msec()
	while clock.hq_seconds - before < 0.05 and Time.get_ticks_msec() - started < 3000:
		await get_tree().process_frame
	assert_float(clock.hq_seconds - before).is_greater_equal(0.05)
	board.close()
	assert_bool(hud.visible).is_true()
	var prompt := _main.get_node(^"UI/FacilityPrompt") as FacilityPrompt
	EventBus.facility_slot_used.emit(&"facility_map_room")
	assert_bool(prompt.is_open()).is_true()
	prompt.close()
	var report := _main.get_node(^"UI/DawnReport") as DawnReportScreen
	NightCycle.dawn_reported.emit(DawnReport.new())
	assert_bool(report.is_open()).is_true()
	assert_bool(hud.visible).is_false()
	report.close()
	assert_bool(hud.visible).is_true()
	assert_bool(clock.is_counting()).is_false()
