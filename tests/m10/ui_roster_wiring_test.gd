extends GdUnitTestSuite
## The M10 screens in the real main scene and the HQ's roster station (M10 plan §3): the roster panel and the
## recruitment flow sit under UI with the other HQ screens (above the HUD, below the debug menu), the panel's
## flow screen is the flow; the station's verb is "Roster" and using it sends EventBus.roster_requested, which
## opens the panel. Uses the real autoloads; the demo roster is whatever the content holds.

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


func test_the_panel_and_the_flow_are_under_ui_and_wired_together() -> void:
	var ui := _main.get_node(^"UI")
	var panel := ui.get_node_or_null(^"RosterPanel") as RosterPanel
	var flow := ui.get_node_or_null(^"RecruitmentFlow") as RecruitmentFlowScreen
	assert_object(panel).is_not_null()
	assert_object(flow).is_not_null()
	assert_object(panel.flow_screen).is_same(flow)
	for screen: Control in [panel, flow]:
		assert_int(screen.get_index()).is_greater(ui.get_node(^"Hud").get_index())
		assert_int(screen.get_index()).is_less(ui.get_node(^"DebugMenu").get_index())
		assert_bool(screen.visible).is_false()


func test_the_station_sends_the_request_and_the_panel_opens() -> void:
	var station := RosterStation.new()
	assert_str(station.verb).is_equal("Roster")
	_main.add_child(station)
	var panel := _main.get_node(^"UI/RosterPanel") as RosterPanel
	var hud := _main.get_node(^"UI/Hud") as Control
	station.interact(null)
	assert_bool(panel.is_open()).is_true()
	assert_bool(hud.visible).is_false()
	panel.close()
	assert_bool(hud.visible).is_true()
	station.queue_free()
