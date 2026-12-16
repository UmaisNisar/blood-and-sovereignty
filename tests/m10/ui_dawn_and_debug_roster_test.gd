extends GdUnitTestSuite
## Two small M10 screens: the dawn report's roster lines (M10 plan E9: between the entries and the resources,
## as the Roster wrote them), and the debug menu's Roster page (each recruit's state, loyalty as a number, debug
## only, consent, a failed turning, nights left, with state and loyalty controls; a fifth page in the same
## fixed panel). Fake NightCycle, Roster and router.

const REPORT_SCENE := "res://ui/hq/dawn_report.tscn"
const MENU_SCENE := "res://ui/debug/debug_menu.tscn"
const Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const PANEL_SIZE := Vector2(608, 328)
const MARA := &"recruit_t_mara"


class FakeRouter:
	extends Node
	signal transition_started

	func go_to(_location_id: StringName, _spawn_id: StringName) -> void:
		pass

	func is_transitioning() -> bool:
		return false


var _layer: CanvasLayer
var _cycle: Fakes.FakeCycle
var _roster: Fakes.FakeRoster


func before_test() -> void:
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_cycle = Fakes.FakeCycle.new()
	_roster = Fakes.FakeRoster.new()
	_roster.put(Fakes.recruit(MARA), "Mara", RecruitState.TRANSITIONING, 47)
	_roster.entries[MARA]["consent"] = true
	_roster.entries[MARA]["nights"] = 2
	_layer.add_child(_cycle)
	_layer.add_child(_roster)


func after_test() -> void:
	_layer.free()


# --- Dawn report ------------------------------------------------------------------------------------------

func test_the_dawn_report_shows_the_roster_lines_after_the_entries() -> void:
	var screen := (load(REPORT_SCENE) as PackedScene).instantiate() as DawnReportScreen
	screen.night_cycle = _cycle
	_layer.add_child(screen)
	var report := DawnReport.new()
	report.night = 2
	report.entries = [{"operation": &"op_t", "title": "Copy a ledger", "result": OperationResult.SUCCESS,
			"text": "Done."}]
	report.roster_lines = PackedStringArray(["Mara is still in the transition."])
	_cycle.dawn_reported.emit(report)
	var lines := screen.get_lines()
	# M14 G12: the roster's lines under "Your people", after the operations.
	assert_array(Array(lines)).is_equal(["Dawn ends night 2.", "Tonight's operations", "Copy a ledger", "Success",
			"Done.", "Your people", "Mara is still in the transition.", "The HQ", "Money unchanged",
			"Your notoriety is unchanged.", "Next", DawnReportScreen.NEXT_STEP])
	screen.close()
	_cycle.dawn_reported.emit(DawnReport.new())
	assert_bool("Mara is still in the transition." in screen.get_lines()).is_false()


## An assignment's {who} is whoever went: the recruit's name, or "Your contacts" (M10 closure fix).
func test_the_dawn_report_names_whoever_took_the_assignment() -> void:
	var screen := (load(REPORT_SCENE) as PackedScene).instantiate() as DawnReportScreen
	screen.night_cycle = _cycle
	_layer.add_child(screen)
	var report := DawnReport.new()
	report.night = 2
	report.entries = [{"operation": &"op_t", "title": "Restock the reserve", "result": OperationResult.SUCCESS,
			"text": "{who} came back well stocked."}]
	report.assignee = &"recruit_mara"
	report.assignee_name = "Mara"
	_cycle.dawn_reported.emit(report)
	assert_bool("Mara came back well stocked." in screen.get_lines()).is_true()
	report.assignee = &""
	report.assignee_name = DawnReport.CONTACTS_NAME
	_cycle.dawn_reported.emit(report)
	assert_bool("Your contacts came back well stocked." in screen.get_lines()).is_true()
	for line: String in screen.get_lines():
		assert_str(line).not_contains("{who}")
	screen.close()


# --- Debug Roster page ------------------------------------------------------------------------------------

func _menu() -> DebugMenu:
	var router := FakeRouter.new()
	_layer.add_child(router)
	var menu := (load(MENU_SCENE) as PackedScene).instantiate() as DebugMenu
	menu.router = router
	menu.flag_registry = IdRegistry.new()
	menu.item_registry = ItemRegistry.new()
	menu.debug_build_check = func() -> bool: return true
	_layer.add_child(menu)
	menu.get_roster_section().roster = _roster
	return menu


func test_the_roster_page_shows_numbers_and_sets_state_and_loyalty() -> void:
	var menu := _menu()
	assert_bool(menu.open()).is_true()
	(menu.get_node(^"RosterPage") as Button).pressed.emit()
	assert_int(menu.get_page()).is_equal(DebugMenu.Page.ROSTER)
	assert_str((menu.get_node(^"RosterPage") as Button).text).is_equal("> Roster")
	var section := menu.get_roster_section()
	assert_bool(section.is_visible_in_tree()).is_true()
	assert_bool(menu.get_night_section().visible).is_false()
	assert_array(Array(section.get_lines())).is_equal([
		"recruit_t_mara: transitioning, loyalty 47 (steady), consent yes, turning failed no, nights left 2"])
	section.get_button(MARA, "state").pressed.emit()
	assert_str(_roster.get_state(MARA)).is_equal("active")
	assert_str((menu.get_node(^"Status") as Label).text).is_equal("recruit_t_mara: state active")
	section.get_button(MARA, "loyalty_up").pressed.emit()
	assert_int(_roster.get_loyalty(MARA)).is_equal(57)
	section.get_button(MARA, "loyalty_max").pressed.emit()
	section.get_button(MARA, "loyalty_down").pressed.emit()
	section.get_button(MARA, "loyalty_0").pressed.emit()
	assert_array(Array(_roster.calls)).is_equal(["state %s active" % MARA, "loyalty %s 57" % MARA,
			"loyalty %s 100" % MARA, "loyalty %s 90" % MARA, "loyalty %s 0" % MARA])
	assert_str(section.get_lines()[0]).starts_with("recruit_t_mara: active, loyalty 0 (wavering)")
	assert_vector(menu.size).is_equal(PANEL_SIZE)
	menu.close()


func test_the_title_row_has_five_pages_and_nothing_overlaps() -> void:
	var menu := _menu()
	var rects: Array[Rect2] = []
	for path: NodePath in [^"Title", ^"WorldPage", ^"QuestPage", ^"CombatPage", ^"NightPage", ^"RosterPage", ^"Hint"]:
		rects.append((menu.get_node(path) as Control).get_rect())
	for i: int in rects.size():
		assert_bool(Rect2(Vector2.ZERO, PANEL_SIZE).encloses(rects[i])).is_true()
		for j: int in range(i + 1, rects.size()):
			assert_bool(rects[i].intersects(rects[j])).override_failure_message("%d overlaps %d" % [i, j]).is_false()
