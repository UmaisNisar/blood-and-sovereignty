extends GdUnitTestSuite
## Two small M11 screens: the dawn report's political lines (M11 plan F10: after the operation entries, before
## the roster lines, each as Factions wrote it; none adds nothing), and the debug menu's Factions page (raw
## numbers, debug only; each control calls the Factions debug API, removing a figure or a head through
## apply_effects; a sixth page in the same fixed panel). Fake NightCycle, Factions and router.

const REPORT_SCENE := "res://ui/hq/dawn_report.tscn"
const MENU_SCENE := "res://ui/debug/debug_menu.tscn"
const Fakes := preload("res://tests/m11/fixtures/ui_factions_fakes.gd")
const M10Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const PANEL_SIZE := Vector2(608, 328)
const FIGURE := &"kf_t_lieutenant"
const EVENT := &"fe_t_retaliate"


class FakeRouter:
	extends Node
	signal transition_started

	func go_to(_location_id: StringName, _spawn_id: StringName) -> void:
		pass

	func is_transitioning() -> bool:
		return false


var _layer: CanvasLayer
var _cycle: M10Fakes.FakeCycle
var _factions: Fakes.FakeFactions


func before_test() -> void:
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_cycle = M10Fakes.FakeCycle.new()
	_factions = Fakes.FakeFactions.new()
	_factions.content = Fakes.content(FIGURE, [EVENT, &"fe_t_negotiate"])
	_factions.names[Politics.DRAVEN] = "House Draven"
	_factions.attributes["%s/%s" % [Politics.DRAVEN, Politics.MILITARY]] = 4
	_factions.harm = 3
	_factions.queued = 2
	_layer.add_child(_cycle)
	_layer.add_child(_factions)


func after_test() -> void:
	_layer.free()


# --- Dawn report ------------------------------------------------------------------------------------------

func test_the_dawn_report_shows_the_political_lines_after_the_entries_and_before_the_roster() -> void:
	var screen := _report_screen()
	var report := DawnReport.new()
	report.night = 3
	report.entries = [{"operation": &"op_t", "title": "Copy a ledger", "result": OperationResult.SUCCESS,
			"text": "Done."}]
	report.political_lines = PackedStringArray(["Draven blames Sable for the fire.",
			"In the Docks they say no one sees him come or go."])
	report.roster_lines = PackedStringArray(["Mara is still in the transition."])
	_cycle.dawn_reported.emit(report)
	# M14 G12: without the report by kind, the political lines go under "The families", between the operations
	# and the roster's "Your people".
	assert_array(Array(screen.get_lines())).is_equal(["Dawn ends night 3.", "Tonight's operations", "Copy a ledger",
			"Success", "Done.", "The families", "Draven blames Sable for the fire.",
			"In the Docks they say no one sees him come or go.", "Your people", "Mara is still in the transition.",
			"The HQ", "Money unchanged", "Your notoriety is unchanged.", "Next",
			DawnReportScreen.NEXT_STEP])
	screen.close()


func test_no_political_lines_add_nothing() -> void:
	var screen := _report_screen()
	var report := DawnReport.new()
	report.night = 3
	_cycle.dawn_reported.emit(report)
	assert_array(Array(screen.get_lines())).is_equal(["Dawn ends night 3.", "Tonight's operations",
			"Nothing was planned for the night.", "The HQ", "Money unchanged",
			"Your notoriety is unchanged.", "Next", DawnReportScreen.NEXT_STEP])
	assert_array(Array(screen.get_headings())).not_contains(["The families", "Blame and consequences", "Rumours"])
	screen.close()


# --- Debug menu: the Factions page ------------------------------------------------------------------------

func test_the_factions_page_shows_raw_numbers() -> void:
	var menu := _menu()
	assert_bool(menu.open()).is_true()
	(menu.get_node(^"FactionsPage") as Button).pressed.emit()
	assert_int(menu.get_page()).is_equal(DebugMenu.Page.FACTIONS)
	assert_str((menu.get_node(^"FactionsPage") as Button).text).is_equal("> Factions")
	var section := menu.get_factions_section()
	assert_bool(section.is_visible_in_tree()).is_true()
	assert_bool(menu.get_roster_section().visible).is_false()
	var lines := section.get_lines()
	assert_str(lines[1]).is_equal("family_draven (House Draven): military 4, influence 3, intelligence 3, "
			+ "resources 3, stability 3; standing unaware, head present, tier limited, crises none")
	assert_bool("family_draven|family_sable: neutral" in lines).is_true()
	assert_bool("butcher 0 (unknown)" in lines).is_true()
	assert_bool("Civilian Harm 3 (noticed)" in lines).is_true()
	assert_bool("Queued for dawn: 2" in lines).is_true()
	assert_bool("%s: present" % FIGURE in lines).is_true()
	assert_vector(menu.size).is_equal(PANEL_SIZE)
	menu.close()


func test_every_control_calls_the_factions_debug_api() -> void:
	var menu := _menu()
	menu.open()
	menu.show_page(DebugMenu.Page.FACTIONS)
	var section := menu.get_factions_section()
	var status := menu.get_node(^"Status") as Label
	var draven := String(Politics.DRAVEN)
	section.get_button("%s/military+" % draven).pressed.emit()
	assert_str(status.text).is_equal("family_draven military 5")
	section.get_button("%s/stability-" % draven).pressed.emit()
	section.get_button("%s/standing" % draven).pressed.emit()
	assert_str(status.text).is_equal("family_draven standing watchful")
	var pair := "pair/%s" % Politics.pair_key(Politics.DRAVEN, Politics.SABLE)
	section.get_button("%s/worse" % pair).pressed.emit()
	assert_str(status.text).is_equal("family_draven|family_sable: distrustful")
	section.get_button("%s/better" % pair).pressed.emit()
	section.get_button("reputation/%s" % Politics.BUTCHER).pressed.emit()
	assert_str(status.text).is_equal("butcher 1")
	for i: int in DebugFactionsSection.HARM_PRESETS.size():
		section.get_button("harm/%d" % i).pressed.emit()
	assert_str(status.text).is_equal("Civilian Harm 17")  # 3 + 1×1 + 2×2 + 3×3
	assert_int(_factions.last_harm.intent).is_equal(HarmEventData.Intent.DELIBERATE)
	assert_int(_factions.last_harm.severity).is_equal(HarmEventData.Severity.GRAVE)
	section.get_button("event/%s" % EVENT).pressed.emit()
	assert_object(section.get_button("event/fe_t_negotiate")).is_not_null()
	section.get_button("figure/%s" % FIGURE).pressed.emit()
	assert_str(status.text).is_equal("%s removed" % FIGURE)
	section.get_button("%s/head" % draven).pressed.emit()
	assert_array(Array(_factions.calls)).is_equal([
		"set family_draven military 5", "set family_draven stability 2", "standing family_draven watchful",
		"shift family_draven|family_sable -1", "shift family_draven|family_sable 1", "reputation butcher 1",
		"harm 1 1", "harm 2 2", "harm 3 3", "force %s" % EVENT,
		"apply REMOVE_FIGURE  %s debug_menu" % FIGURE, "apply REMOVE_HEAD family_draven  debug_menu"])
	var lines := section.get_lines()
	assert_bool("%s: vacant" % FIGURE in lines).is_true()
	assert_str(lines[1]).contains("military 5").contains("stability 2").contains("standing watchful") \
			.contains("head succession")
	menu.close()


func test_the_standing_control_cycles_through_every_standing() -> void:
	var section := _menu().get_factions_section()
	section.refresh()
	var seen: Array[StringName] = []
	for i: int in Politics.STANDINGS.size():
		section.get_button("%s/standing" % Politics.VEYR).pressed.emit()
		seen.append(_factions.standing(Politics.VEYR))
	var expected: Array[StringName] = Politics.STANDINGS.slice(1)
	expected.append(Politics.UNAWARE)
	assert_array(seen).is_equal(expected)  # one step at a time, in Politics.STANDINGS order, wrapping


func test_the_title_row_has_six_pages_and_nothing_overlaps() -> void:
	var menu := _menu()
	menu.open()
	menu.show_page(DebugMenu.Page.FACTIONS)
	var rects: Array[Rect2] = []
	for path: NodePath in [^"Title", ^"WorldPage", ^"QuestPage", ^"CombatPage", ^"NightPage", ^"RosterPage",
			^"FactionsPage", ^"Hint"]:
		rects.append((menu.get_node(path) as Control).get_rect())
	for i: int in rects.size():
		assert_bool(Rect2(Vector2.ZERO, PANEL_SIZE).encloses(rects[i])).is_true()
		for j: int in range(i + 1, rects.size()):
			assert_bool(rects[i].intersects(rects[j])).override_failure_message("%d overlaps %d" % [i, j]).is_false()
	menu.close()


func _report_screen() -> DawnReportScreen:
	var screen := (load(REPORT_SCENE) as PackedScene).instantiate() as DawnReportScreen
	screen.night_cycle = _cycle
	_layer.add_child(screen)
	return screen


func _menu() -> DebugMenu:
	var menu := (load(MENU_SCENE) as PackedScene).instantiate() as DebugMenu
	var router := FakeRouter.new()
	_layer.add_child(router)
	menu.router = router
	menu.flag_registry = IdRegistry.new()
	menu.item_registry = ItemRegistry.new()
	menu.debug_build_check = func() -> bool: return true
	_layer.add_child(menu)
	menu.get_factions_section().factions = _factions
	return menu
