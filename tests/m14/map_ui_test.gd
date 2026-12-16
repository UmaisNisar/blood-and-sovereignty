extends GdUnitTestSuite
## The map control and the HQ's map screen (M14 plan E8, owner R20): `EventBus.map_requested` opens the screen
## only at the HQ, on the mission destination; keyboard and gamepad directions move the selection; the info
## panel names a district's holder only as Adrian knows it; `interact` asks for the family reports (the politics
## screen), over which the map dims and takes no input; `cancel` closes it. With the real map content, every
## target's words, the district names and the legend carry no digit (Q-51), and the info column fits every target
## without scrolling or clipping (F10, the UI agent's overflow check). A click selects the place or district under
## it (F6). Fakes for every autoload it reads.

const SCREEN_SCENE := "res://ui/map/map_screen.tscn"
const POLITICS_SCENE := "res://ui/hq/politics_screen.tscn"
const Fakes := preload("res://tests/m14/fixtures/map_fakes.gd")
const FactionFakes := preload("res://tests/m11/fixtures/ui_factions_fakes.gd")
const M10Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const UiOverflow := preload("res://tests/m14/fixtures/ui_overflow.gd")

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _state: Fakes.FakeState
var _quests: Fakes.FakeQuests
var _factions: FactionFakes.FakeFactions
var _cycle: M10Fakes.FakeCycle
var _screen: MapScreen
var _map: GravenholmMap


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_state = Fakes.FakeState.new()
	_quests = Fakes.FakeQuests.new()
	_quests.registry.quests.append(Fakes.quest())
	_quests.statuses[&"quest_test"] = QuestStatus.ACTIVE
	_factions = FactionFakes.FakeFactions.new()
	_factions.names = {Politics.SABLE: "House Sable", Politics.MORVANE: "House Morvane"}
	_cycle = M10Fakes.FakeCycle.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_state, _quests, _factions, _cycle]:
		_layer.add_child(node)
	_screen = (load(SCREEN_SCENE) as PackedScene).instantiate() as MapScreen
	_screen.night_cycle = _cycle
	_layer.add_child(_screen)
	_map = _screen.get_map()
	_map.data = Fakes.data()
	_inject(_map)


func after_test() -> void:
	_layer.free()


func test_the_request_opens_it_at_the_hq_on_the_mission_destination() -> void:
	var opened: Array[StringName] = []
	var on_opened := func(id: StringName) -> void: opened.append(id)
	EventBus.menu_opened.connect(on_opened)
	EventBus.map_requested.emit()
	EventBus.menu_opened.disconnect(on_opened)
	assert_bool(_screen.is_open()).is_true()
	assert_array(opened).is_equal([MapScreen.MENU_ID])
	assert_str(_map.get_context()).is_equal(GravenholmMap.CONTEXT_HQ)
	assert_str(_map.get_selected()).is_equal(&"place_warehouse")
	assert_array(Array(_map.get_info_lines())).is_equal(["The warehouse", "The West", "A plain test place.",
			"Not visited yet.", "Mission: Free them."])
	assert_bool("Gravenholm" in _screen.get_texts()).is_true()
	assert_str(_screen.get_hint()).is_equal("[W] [A] [S] [D] Move  [E] Family reports  [Esc] Back")
	await _keys.send_later(Keys.button(JOY_BUTTON_X, true))
	assert_str(_screen.get_hint()).is_equal("(LS) Move  (A) Family reports  (B) Back")


func test_away_from_the_hq_it_does_not_open() -> void:
	_cycle.location = &"loc_demo_street"
	EventBus.map_requested.emit()
	assert_bool(_screen.is_open()).is_false()


func test_keyboard_and_gamepad_move_the_selection() -> void:
	_screen.open()
	var start: StringName = _map.get_selected()
	var points: Dictionary[StringName, Vector2] = _map.get_knowledge().targets()
	var expected: StringName = MapKnowledge.step(points, start, Vector2.RIGHT)
	assert_str(expected).is_not_equal(start)
	var moves: Array[StringName] = []
	_map.selection_changed.connect(func(id: StringName) -> void: moves.append(id))
	await _keys.tap_key_later(KEY_D)
	assert_str(_map.get_selected()).is_equal(expected)
	var back: StringName = MapKnowledge.step(points, expected, Vector2.LEFT)
	await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_LEFT, true))
	await _keys.send_later(Keys.button(JOY_BUTTON_DPAD_LEFT, false))
	assert_str(_map.get_selected()).is_equal(back)
	var up: StringName = MapKnowledge.step(points, back, Vector2.UP)
	assert_str(up).is_not_equal(back)
	await _keys.press_later(&"move_up")
	assert_str(_map.get_selected()).is_equal(up)
	assert_array(moves).is_equal([expected, back, up])
	assert_bool(_screen.is_open()).is_true()


func test_the_info_panel_names_the_holder_only_as_adrian_knows_it() -> void:
	_screen.open()
	_map.select(&"dist_east")
	assert_str(_map.get_info_lines()[1]).is_equal("Unknown: no one can say who holds it.")
	for line: String in _map.get_info_lines():
		assert_bool("Morvane" in line).override_failure_message(line).is_false()
	assert_str(_map.get_map_canvas().selected_district()).is_equal(&"dist_east")
	_factions.tiers[Politics.MORVANE] = Politics.RELIABLE
	_map.refresh()
	assert_str(_map.get_selected()).is_equal(&"dist_east")
	assert_str(_map.get_info_lines()[1]).is_equal("Confirmed: House Morvane holds it.")
	_map.select(&"dist_west")
	assert_array(Array(_map.get_info_lines())).is_equal(["The West", "Rumoured: House Sable holds it.",
			"Limited intelligence on House Sable.", "A plain test district.", "Known buildings: Home; the warehouse.",
			"A mission waits here."])
	_state.flags[&"flag_visited_loc_home"] = true
	_map.refresh()
	_map.select(&"place_home")
	assert_bool("Visited." in _map.get_info_lines()).is_true()


func test_a_discovered_place_becomes_selectable_only_after_its_flag() -> void:
	_screen.open()
	_map.select(&"place_shed")
	assert_str(_map.get_selected()).is_not_equal(&"place_shed")
	_state.flags[&"flag_shed"] = true
	_map.refresh()
	_map.select(&"place_shed")
	assert_str(_map.get_selected()).is_equal(&"place_shed")


func test_interact_opens_the_family_reports_over_the_map() -> void:
	var politics := (load(POLITICS_SCENE) as PackedScene).instantiate() as PoliticsScreen
	politics.factions = _factions
	politics.night_cycle = _cycle
	_layer.add_child(politics)  # after the map, as in main.tscn: it draws over it and gets presses first
	_screen.open()
	await _keys.press_later(&"interact")
	assert_bool(politics.is_open()).is_true()
	assert_bool(_screen.is_showing_reports()).is_true()
	assert_object(_screen.get_node(^"Box").modulate).is_equal(MenuStyle.DIMMED)
	var selected: StringName = _map.get_selected()
	await _keys.tap_key_later(KEY_D)  # the reports' "next family"; the map must not move
	assert_str(_map.get_selected()).is_equal(selected)
	await _keys.press_later(&"cancel")
	assert_bool(politics.is_open()).is_false()
	assert_bool(_screen.is_open()).is_true()
	assert_object(_screen.get_node(^"Box").modulate).is_equal(Color.WHITE)
	await _keys.press_later(&"cancel")
	assert_bool(_screen.is_open()).is_false()


## The guard does not depend on the tree order: with the reports before the map (the map sees each press first)
## the map still ignores every press while they are up.
func test_under_the_reports_the_map_ignores_input_whatever_the_tree_order() -> void:
	var politics := (load(POLITICS_SCENE) as PackedScene).instantiate() as PoliticsScreen
	politics.factions = _factions
	politics.night_cycle = _cycle
	_layer.add_child(politics)
	_layer.move_child(politics, 0)
	_screen.open()
	EventBus.politics_requested.emit()
	assert_bool(_screen.is_showing_reports()).is_true()
	var selected: StringName = _map.get_selected()
	await _keys.tap_key_later(KEY_D)
	assert_str(_map.get_selected()).is_equal(selected)
	await _keys.press_later(&"cancel")
	assert_bool(politics.is_open()).is_false()
	assert_bool(_screen.is_open()).is_true()


## Q-51 with the real content: everything known, every tier, a mission and a plan; no digit anywhere. Each
## pass is drawn once, so the canvas draws confirmed, rumoured and unknown districts over the real art.
func test_no_digit_with_the_real_map() -> void:
	_map.data = null
	_map.quest_registry = load(QuestRegistry.PATH) as QuestRegistry
	_quests.registry = _map.quest_registry
	_quests.statuses[&"quest_slice_factors_books"] = QuestStatus.ACTIVE
	_cycle.planned = &"op_slice_warehouse"
	_map.operation_registry = load(OperationRegistry.PATH) as OperationRegistry
	_factions.names = {Politics.VEYR: "House Veyr", Politics.DRAVEN: "House Draven",
			Politics.MORVANE: "House Morvane", Politics.SABLE: "House Sable"}
	for family: StringName in Politics.FAMILIES:
		for attribute: StringName in Politics.ATTRIBUTES:
			_factions.attributes["%s/%s" % [family, attribute]] = 4
	var digits := RegEx.create_from_string("[0-9]")
	for tier: StringName in Politics.TIERS:
		for family: StringName in Politics.FAMILIES:
			_factions.tiers[family] = tier
		_state.flags = {}
		for pass_flags: int in 2:
			_screen.open()
			await _keys.next_frame()  # draw it: every state over the real art
			var targets: Array[StringName] = _map.get_knowledge().targets().keys()
			assert_int(targets.size()).is_greater_equal(10)
			for id: StringName in targets:
				_map.select(id)
				for text: String in _screen.get_texts():
					assert_object(digits.search(text)).override_failure_message(text).is_null()
				# F10: the info column's words fit without scrolling (the gamepad has no scroll), nothing clipped.
				assert_float(_map.get_info_height()).override_failure_message("%s: %d px" % [id,
						int(_map.get_info_height())]).is_less_equal(_map.get_info_view_height())
				await _keys.next_frame()
				var problems: PackedStringArray = UiOverflow.problems(_screen)
				assert_array(Array(problems)).override_failure_message("%s: %s" % [id, "; ".join(problems)]).is_empty()
			_screen.close()
			for flag: StringName in [&"flag_slice_active", &"flag_visited_loc_slice_docks",
					&"flag_visited_loc_slice_warehouse", &"flag_visited_loc_demo_hq"]:
				_state.flags[flag] = true
	assert_array(Array(_factions.raw_reads)).is_empty()


func test_the_legend_names_every_mark_in_one_row_that_fits() -> void:
	_screen.open()
	# M14 §4G (F3): the legend is also the filter row, one entry per category; what "confirmed", "rumoured" and
	# "home" look like is in each entry's own explanation (fun_ux_map_test).
	for word: String in ["You", "Missions", "Leads", "Places", "Territory", "Your people"]:
		assert_bool(word in _map.get_texts()).override_failure_message(word).is_true()
	assert_float(_map.get_legend_width()).is_less_equal(GravenholmMap.VIEW_SIZE.x)
	assert_object(_map.size).is_equal(GravenholmMap.MAP_SIZE)
	assert_object(_map.get_map_canvas().size).is_equal(Vector2(GravenholmMap.VIEW_SIZE))


## Words, never numbers: Adrian's intelligence on a family and the first thing he knows of it appear only once
## the district's holder is named to him (rumoured or confirmed), never for an unknown one.
func test_intelligence_on_the_holder_only_once_named() -> void:
	_factions.phrases[Politics.MORVANE] = PackedStringArray(["They keep to the hill."])
	_screen.open()
	_map.select(&"dist_east")
	for line: String in _map.get_info_lines():
		assert_bool("intelligence" in line or "hill" in line).override_failure_message(line).is_false()
	_state.flags[&"flag_heard_east"] = true
	_map.refresh()
	assert_array(Array(_map.get_info_lines()).slice(1, 4)).is_equal(["Rumoured: House Morvane holds it.",
			"Limited intelligence on House Morvane.", "They keep to the hill."])
	_factions.tiers[Politics.MORVANE] = Politics.EXCELLENT
	_map.refresh()
	assert_str(_map.get_info_lines()[2]).is_equal("Excellent intelligence on House Morvane.")


## A left click on the map selects the known place under it (or within reach of its footprint), else the district
## there (an unknown place is just its district); a click off the map changes nothing.
func test_a_click_selects_the_place_or_district_under_it() -> void:
	_screen.open()
	await _keys.next_frame()
	var moves: Array[StringName] = []
	_map.selection_changed.connect(func(id: StringName) -> void: moves.append(id))
	await _click(Vector2(150, 60))
	assert_str(_map.get_selected()).is_equal(&"dist_east")
	await _click(Vector2(21, 81))  # home, at (20, 80)
	assert_str(_map.get_selected()).is_equal(&"place_home")
	await _click(Vector2(170, 80))  # the shed: not known yet, so its district
	assert_str(_map.get_selected()).is_equal(&"dist_east")
	await _click(Vector2(198, 99))  # the same district again: no change
	assert_array(moves).is_equal([&"dist_east", &"place_home", &"dist_east"])
	_map.select_at(Vector2i(300, 300))  # off the map
	assert_str(_map.get_selected()).is_equal(&"dist_east")


## One ring only, on the destination (never home): with the quest's first step at the warehouse the canvas rings it
## and nothing else; once only "report home" is left, no ring at all, and the map opens on home.
func test_only_the_destination_is_ringed() -> void:
	_screen.open()
	var knowledge: MapKnowledge = _map.get_knowledge()
	assert_str(knowledge.destination).is_equal(&"place_warehouse")
	assert_int(knowledge.missions.size()).is_equal(2)  # both places still say what the quest wants there
	_quests.done["quest_test:obj_free"] = true
	_screen.close()
	_screen.open()
	assert_str(_map.get_knowledge().destination).is_empty()
	assert_str(_map.get_selected()).is_equal(&"place_home")


## F10: when the info column is taller than its view, Page Down and the right stick scroll it (named actions the map
## registers), Page Up scrolls back.
func test_page_keys_and_the_right_stick_scroll_the_info() -> void:
	_map.data.find_place(&"place_church").description = " ".join(PackedStringArray(range(80).map(
			func(_i: int) -> String: return "word")))
	_screen.open()
	_map.select(&"place_church")
	await _keys.next_frame()
	await _keys.next_frame()
	var scroll := _map.get_node(^"Info/Scroll") as ScrollContainer
	assert_float(_map.get_info_height()).is_greater(_map.get_info_view_height())
	assert_int(scroll.scroll_vertical).is_equal(0)
	await _keys.tap_key_later(KEY_PAGEDOWN)
	assert_int(scroll.scroll_vertical).is_equal(GravenholmMap.SCROLL_STEP)
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_RIGHT_Y
	stick.axis_value = 1.0
	await _keys.send_later(stick)
	assert_int(scroll.scroll_vertical).is_equal(GravenholmMap.SCROLL_STEP * 2)
	await _keys.tap_key_later(KEY_PAGEUP)
	assert_int(scroll.scroll_vertical).is_equal(GravenholmMap.SCROLL_STEP)


func _click(at: Vector2) -> void:
	var canvas: MapCanvas = _map.get_map_canvas()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = canvas.get_global_transform_with_canvas() * at
		event.global_position = event.position
		canvas.get_viewport().push_input(event)
	await _keys.next_frame()


func _inject(map: GravenholmMap) -> void:
	map.game_state = _state
	map.factions = _factions
	map.quests = _quests
	map.night_cycle = _cycle
	map.quest_registry = _quests.registry
	var registry := OperationRegistry.new()
	registry.operations.append(Fakes.operation())
	map.operation_registry = registry
