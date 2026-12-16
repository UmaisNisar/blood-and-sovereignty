extends GdUnitTestSuite
## The map screen in the real main scene (M14 plan E8, owner R20): it sits under UI after the HUD and before the
## politics screen (so the family reports draw over it and get each press first); the HQ's chart table opens it
## (the HUD hides, the HQ screen timer counts); the real map content
## reads the real autoloads; `interact` opens the family reports over it; in the street the request opens
## nothing. Nothing is saved: SaveManager points at a test folder, removed afterwards; GameState and Factions
## are reset.

const MAIN_SCENE := "res://core/main/main.tscn"
const SAVE_DIR := "user://test_saves/m14_map_wiring"
const HQ := &"loc_demo_hq"
const TIMEOUT_MS := 4000
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")

var _keys: Keys = Keys.new()
var _main: Node = null
var _saved_fades: Array[float] = []
var _saved_dir: String = ""


func before_test() -> void:
	_saved_dir = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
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
	Factions.reset()
	SaveManager.save_dir = _saved_dir
	var dir := DirAccess.open(SAVE_DIR)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(SAVE_DIR)


func test_the_screen_sits_after_the_hud_and_before_the_family_reports() -> void:
	var ui := _main.get_node(^"UI")
	var map := ui.get_node_or_null(^"MapScreen") as MapScreen
	assert_object(map).is_not_null()
	assert_int(map.get_index()).is_greater(ui.get_node(^"Hud").get_index())
	assert_int(map.get_index()).is_less(ui.get_node(^"PoliticsScreen").get_index())
	assert_bool(map.visible).is_false()
	assert_bool(MapScreen.MENU_ID in HqScreenClock.SCREENS).is_true()


func test_in_the_street_the_request_opens_nothing() -> void:
	assert_str(SceneRouter.current_location().location_id).is_not_equal(HQ)
	EventBus.map_requested.emit()
	assert_bool((_main.get_node(^"UI/MapScreen") as MapScreen).is_open()).is_false()


func test_the_chart_table_opens_the_map_and_its_family_reports() -> void:
	GameState.set_flag(&"flag_slice_active")
	SceneRouter.go_to(HQ, &"rest")
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	var tables: Array[Node] = SceneRouter.current_location().find_children("*", "MapTable", true, false)
	assert_int(tables.size()).is_equal(1)
	var map := _main.get_node(^"UI/MapScreen") as MapScreen
	var politics := _main.get_node(^"UI/PoliticsScreen") as PoliticsScreen
	var hud := _main.get_node(^"UI/Hud") as Control
	var clock := _main.get_node(^"HqScreenClock") as HqScreenClock
	(tables[0] as MapTable).interact(null)
	assert_bool(map.is_open()).is_true()
	assert_bool(hud.visible).is_false()
	assert_bool(clock.is_counting()).is_true()
	# The real content and autoloads: home is known in the slice, and it is where the map opens.
	assert_str(map.get_map().get_selected()).is_equal(&"place_hq")
	assert_str(map.get_map().get_info_lines()[0]).is_equal("Home, above the chandler's")
	await _keys.press_later(&"interact")
	assert_bool(politics.is_open()).is_true()
	assert_bool(map.is_showing_reports()).is_true()
	await _keys.press_later(&"cancel")
	assert_bool(politics.is_open()).is_false()
	assert_bool(map.is_open()).is_true()
	await _keys.press_later(&"cancel")
	assert_bool(map.is_open()).is_false()
	assert_bool(hud.visible).is_true()
