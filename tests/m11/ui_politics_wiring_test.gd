extends GdUnitTestSuite
## The politics screen in the real main scene and the HQ's map table (M11 plan F10): the screen sits under UI with
## the other HQ screens (above the HUD, below the debug menu); in the generated HQ there is one MapTable, verb
## "Study", clear of the other stations, and using it opens the map (M14), whose family reports are the screen
## (the HUD hides, the HQ screen timer counts); in the street the request opens nothing; with the real Factions and politics content at each tier,
## over non-zero attributes, relations, reputations and harm, no digit reaches the screen (Q-51). Uses the real
## autoloads (Factions is reset afterwards); nothing is saved (SaveManager
## points at a test folder, removed afterwards). Reachability of the table is the M9 HQ test's and the M4
## lint's (every Interactable in every registered location).

const MAIN_SCENE := "res://core/main/main.tscn"
const SAVE_DIR := "user://test_saves/m11_ui_wiring"
const HQ := &"loc_demo_hq"
const TIMEOUT_MS := 4000
## Two stations closer than this could both be in reach from one spot (InteractionTargeting.DEFAULT_REACH × 2).
const MIN_STATION_GAP := 48.0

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


func test_the_screen_is_under_ui_between_the_hud_and_the_debug_menu() -> void:
	var ui := _main.get_node(^"UI")
	var screen := ui.get_node_or_null(^"PoliticsScreen") as PoliticsScreen
	assert_object(screen).is_not_null()
	assert_int(screen.get_index()).is_greater(ui.get_node(^"Hud").get_index())
	assert_int(screen.get_index()).is_less(ui.get_node(^"DebugMenu").get_index())
	assert_bool(screen.visible).is_false()


func test_in_the_street_the_request_opens_nothing() -> void:
	assert_str(SceneRouter.current_location().location_id).is_not_equal(HQ)
	EventBus.politics_requested.emit()
	assert_bool((_main.get_node(^"UI/PoliticsScreen") as PoliticsScreen).is_open()).is_false()


func test_the_hq_map_table_opens_the_screen() -> void:
	SceneRouter.go_to(HQ, &"rest")
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	var hq: Location = SceneRouter.current_location()
	assert_str(hq.location_id).is_equal(HQ)
	var tables: Array[Node] = hq.find_children("*", "MapTable", true, false)
	assert_int(tables.size()).is_equal(1)
	var table := tables[0] as MapTable
	assert_str(String(table.name)).is_equal("MapTableStation")
	assert_str(table.verb).is_equal("Study")
	for node: Node in hq.find_children("*", "Interactable", true, false):
		if node != table:
			var gap: float = (node as Node2D).global_position.distance_to(table.global_position)
			assert_float(gap).override_failure_message("%s is %d px from the map table" % [node.name, int(gap)]) \
					.is_greater_equal(MIN_STATION_GAP)
	var screen := _main.get_node(^"UI/PoliticsScreen") as PoliticsScreen
	var hud := _main.get_node(^"UI/Hud") as Control
	var clock := _main.get_node(^"HqScreenClock") as HqScreenClock
	# M14 (plan E8): the table opens the map of Gravenholm; its family reports are this screen.
	var map := _main.get_node(^"UI/MapScreen") as MapScreen
	table.interact(null)
	assert_bool(map.is_open()).is_true()
	assert_bool(screen.is_open()).is_false()
	EventBus.politics_requested.emit()  # what the map's "Family reports" sends
	assert_bool(screen.is_open()).is_true()
	assert_bool(hud.visible).is_false()
	assert_bool(clock.is_counting()).is_true()
	assert_int(screen.get_lines().size()).is_greater_equal(Politics.FAMILIES.size() * 2)
	screen.close()
	assert_bool(map.is_open()).is_true()
	map.close()
	assert_bool(hud.visible).is_true()
	assert_bool(clock.is_counting()).is_false()


## Q-51 with the real Factions and the authored phrases: informants make reliable intelligence, double agents
## excellent; every value is set away from zero; the screen still shows words only.
func test_with_the_real_factions_no_number_reaches_the_screen_at_any_tier() -> void:
	SceneRouter.go_to(HQ, &"rest")
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	var screen := _main.get_node(^"UI/PoliticsScreen") as PoliticsScreen
	for i: int in Politics.FAMILIES.size():
		for attribute: StringName in Politics.ATTRIBUTES:
			Factions.debug_set_attribute(Politics.FAMILIES[i], attribute, [1, 2, 4, 5][i])
	Factions.debug_shift_relation(Politics.DRAVEN, Politics.SABLE, -2)
	Factions.debug_add_reputation(Politics.BUTCHER, 7)
	var harm := HarmEventData.new()
	harm.severity = HarmEventData.Severity.SERIOUS
	harm.intent = HarmEventData.Intent.RECKLESS
	Factions.debug_add_harm(harm)
	assert_int(Factions.attribute(Politics.SABLE, Politics.MILITARY)).is_equal(5)
	assert_int(Factions.civilian_harm()).is_greater(0)
	screen.open()
	assert_bool("%s: Limited intelligence" % Factions.family_name(Politics.DRAVEN) in screen.get_lines()).is_true()
	_assert_no_digit(screen)
	screen.close()
	for type: PoliticalEffectData.Type in [PoliticalEffectData.Type.SET_INFORMANT,
			PoliticalEffectData.Type.SET_DOUBLE_AGENT]:
		var effects: Array[PoliticalEffectData] = []
		for family: StringName in Politics.FAMILIES:
			var effect := PoliticalEffectData.new()
			effect.type = type
			effect.family = family
			effect.amount = 1
			effects.append(effect)
		Factions.apply_effects(effects, &"test")
		screen.open()
		var tier: StringName = Politics.RELIABLE if type == PoliticalEffectData.Type.SET_INFORMANT else Politics.EXCELLENT
		var heading: String = "%s: %s" % [Factions.family_name(Politics.DRAVEN), PoliticsScreen.TIER_WORDS[tier]]
		assert_bool(heading in screen.get_lines()).override_failure_message(" | ".join(screen.get_lines())).is_true()
		_assert_no_digit(screen)
		screen.close()


func _assert_no_digit(screen: PoliticsScreen) -> void:
	var digits := RegEx.create_from_string("[0-9]")
	var texts := screen.get_texts()
	assert_int(texts.size()).is_greater(Politics.FAMILIES.size() * 2)
	for text: String in texts:
		assert_object(digits.search(text)).override_failure_message(text).is_null()
