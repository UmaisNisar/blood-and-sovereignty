extends GdUnitTestSuite
## The debug menu's Night page (M9 plan D16; TDD §11): a fourth page in the same fixed 608×328 panel with the
## phase, night and clock (numbers fine here) and buttons to set the seconds left and force dawn; money, the
## Blood reserve and notoriety as numbers with set buttons; the Map room toggle; the HQ screen timer line.
## Uses a stand-in router, NightCycle, Headquarters, GameState and timer.

const MENU_SCENE := "res://ui/debug/debug_menu.tscn"
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const PANEL_SIZE := Vector2(608, 328)


class FakeRouter:
	extends Node
	signal transition_started

	func go_to(_location_id: StringName, _spawn_id: StringName) -> void:
		pass

	func is_transitioning() -> bool:
		return false


class FakeState:
	extends Node
	func get_night() -> int:
		return 4


class FakeClock:
	extends Node
	func describe() -> String:
		return "HQ screens 42 s of 300 s (14%)"


var _router: FakeRouter
var _cycle: Fakes.FakeNightCycle
var _hq: Fakes.FakeHeadquarters
var _state: FakeState
var _clock: FakeClock
var _menu: DebugMenu
var _section: DebugNightSection


func before_test() -> void:
	_router = FakeRouter.new()
	_cycle = Fakes.FakeNightCycle.new()
	_hq = Fakes.FakeHeadquarters.new()
	_state = FakeState.new()
	_clock = FakeClock.new()
	for node: Node in [_router, _cycle, _hq, _state, _clock]:
		add_child(node)
	_menu = (load(MENU_SCENE) as PackedScene).instantiate() as DebugMenu
	_menu.router = _router
	_menu.flag_registry = IdRegistry.new()
	_menu.item_registry = ItemRegistry.new()
	_menu.debug_build_check = func() -> bool: return true
	add_child(_menu)
	_section = _menu.get_night_section()
	_section.night_cycle = _cycle
	_section.headquarters = _hq
	_section.game_state = _state
	_section.clock = _clock


func after_test() -> void:
	if is_instance_valid(_menu):
		_menu.free()
	for node: Node in [_router, _cycle, _hq, _state, _clock]:
		node.free()


func _open_night() -> void:
	_menu.open()
	(_menu.get_node(^"NightPage") as Button).pressed.emit()


func _press(id: StringName) -> void:
	_section.get_button(id).pressed.emit()


func _status() -> String:
	return (_menu.get_node(^"Status") as Label).text


func test_the_night_page_is_a_fourth_page_in_the_same_panel() -> void:
	_menu.open()
	assert_bool(_section.visible).is_false()
	(_menu.get_node(^"NightPage") as Button).pressed.emit()
	assert_int(_menu.get_page()).is_equal(DebugMenu.Page.NIGHT)
	assert_bool(_section.visible).is_true()
	assert_bool(_menu.get_combat_section().visible).is_false()
	assert_str((_menu.get_node(^"NightPage") as Button).text).is_equal("> Night")
	assert_str((_menu.get_node(^"CombatPage") as Button).text).is_equal("Combat")
	assert_vector(_menu.size).is_equal(PANEL_SIZE)
	assert_vector(_section.size).is_equal(_menu.get_combat_section().size)
	var focused := get_viewport().gui_get_focus_owner()
	assert_bool(focused != null and _section.is_ancestor_of(focused)).is_true()


func test_the_title_row_has_four_pages_and_nothing_overlaps() -> void:
	var rects: Array[Rect2] = []
	for path: NodePath in [^"Title", ^"WorldPage", ^"QuestPage", ^"CombatPage", ^"NightPage", ^"Hint"]:
		rects.append((_menu.get_node(path) as Control).get_rect())
	for i: int in rects.size():
		assert_bool(Rect2(Vector2.ZERO, PANEL_SIZE).encloses(rects[i])).is_true()
		for j: int in range(i + 1, rects.size()):
			assert_bool(rects[i].intersects(rects[j])).override_failure_message("%d overlaps %d" % [i, j]).is_false()


func test_it_shows_the_night_the_hq_with_numbers_and_the_screen_timer() -> void:
	_cycle.start_night()
	_cycle.tick(123)
	_hq.notoriety = 35
	_open_night()
	assert_array(Array(_section.get_lines())).is_equal([
		"Phase night, night 4, 123 s left of %d (running)" % NightCycle.NIGHT_SECONDS,
		"Money 30, Blood reserve 20, notoriety 35",
		"HQ screens 42 s of 300 s (14%)",
	])
	_cycle.lit = true
	await get_tree().process_frame
	assert_str(_section.get_lines()[0]).is_equal(
			"Phase night, night 4, 123 s left of %d (running), first light" % NightCycle.NIGHT_SECONDS)


func test_the_clock_buttons_set_the_seconds_left_and_force_dawn() -> void:
	_open_night()
	_press(&"seconds_before_first_light")
	assert_int(_cycle.seconds_left).is_equal(DebugNightSection.BEFORE_FIRST_LIGHT)
	assert_str(_status()).is_equal("Seconds left set to %d" % DebugNightSection.BEFORE_FIRST_LIGHT)
	_press(&"seconds_nearly_dawn")
	_press(&"seconds_full")
	_press(&"force_dawn")
	assert_array(Array(_cycle.calls)).is_equal(["seconds %d" % DebugNightSection.BEFORE_FIRST_LIGHT,
			"seconds 5", "seconds %d" % NightCycle.NIGHT_SECONDS, "force dawn"])
	assert_str(_status()).is_equal("Dawn forced")


func test_the_hq_buttons_set_money_reserve_and_notoriety() -> void:
	_open_night()
	_press(&"money_add")
	assert_int(_hq.money).is_equal(80)
	assert_str(_status()).is_equal("Money: 80")
	_press(&"money_0")
	assert_int(_hq.money).is_equal(0)
	_press(&"reserve_add")
	assert_int(_hq.blood_reserve).is_equal(30)
	assert_str(_status()).is_equal("Blood Reserve: 30")
	_press(&"reserve_0")
	assert_int(_hq.blood_reserve).is_equal(0)
	_press(&"notoriety_add")
	assert_int(_hq.notoriety).is_equal(10)
	assert_str(_section.get_lines()[1]).is_equal("Money 0, Blood reserve 0, notoriety 10")
	_press(&"notoriety_0")
	assert_int(_hq.notoriety).is_equal(0)


func test_the_map_room_toggle_builds_and_removes_it_without_paying() -> void:
	_open_night()
	assert_str(_section.get_button(&"map_room").text).is_equal("[-] Map room built")
	_press(&"map_room")
	assert_bool(_hq.has_facility(&"facility_map_room")).is_true()
	assert_int(_hq.money).is_equal(30)
	assert_str(_section.get_button(&"map_room").text).is_equal("[x] Map room built")
	assert_str(_status()).is_equal("Map room built")
	_press(&"map_room")
	assert_bool(_hq.has_facility(&"facility_map_room")).is_false()


func test_with_the_real_autoloads_it_reads_them_and_finds_no_timer_outside_main() -> void:
	_section.night_cycle = null
	_section.headquarters = null
	_section.game_state = null
	_section.clock = null
	_open_night()
	var lines := _section.get_lines()
	assert_str(lines[0]).starts_with("Phase ")
	assert_str(lines[1]).starts_with("Money ")
	assert_str(lines[2]).is_equal("HQ screen timer: none")
