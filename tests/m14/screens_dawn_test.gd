extends GdUnitTestSuite
## M14 addendum 3, G12 (agent UI2): the dawn report as Adrian reviewing the night. A hierarchy in a fixed order:
## the night, what is important, the operations, blame and consequences, the families, rumours, his people, the
## HQ's resources, what next; empty sections are left out. Important items stand out (Primary titles, a Warning
## heading), supporting detail is small and Secondary. No political number anywhere; money and the Blood reserve
## stay numbers (resources). Nothing clips. Fake NightCycle.

const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const UiOverflow := preload("res://tests/m14/fixtures/ui_overflow.gd")
const ORDER: Array[String] = ["Important", "Tonight's operations", "Blame and consequences", "The families",
		"Rumours", "Your people", "The HQ", "Next"]

var _layer: CanvasLayer
var _cycle: Fakes.FakeNightCycle
var _screen: DawnReportScreen


func before_test() -> void:
	_cycle = Fakes.FakeNightCycle.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_layer.add_child(_cycle)
	_screen = (load("res://ui/hq/dawn_report.tscn") as PackedScene).instantiate() as DawnReportScreen
	_screen.night_cycle = _cycle
	_layer.add_child(_screen)


func after_test() -> void:
	_layer.free()


func _full_report() -> DawnReport:
	var report := DawnReport.new()
	report.night = 4
	report.forced_retreat = true
	report.autosave_error = ERR_FILE_CANT_WRITE
	report.entries = [{"operation": &"op_t_guard", "title": "A quiet guard", "result": OperationResult.SUCCESS,
			"text": "The corridor is clear."}, {"operation": &"op_t_ledger", "title": "Copy a ledger",
			"result": OperationResult.FAILURE, "text": "{who} came back empty-handed."}]
	report.assignee_name = "Mara"
	var politics := PoliticsReport.new()
	politics.attribution_lines = PackedStringArray(["House Draven blames House Morvane."])
	politics.event_lines = PackedStringArray(["Draven doubles the watch on its cellars."])
	politics.recovery_lines = PackedStringArray(["Morvane fills its empty post."])
	politics.harm_lines = PackedStringArray(["The town is growing afraid of the night."])
	politics.rumours = PackedStringArray(["They say the quay has a new master."])
	report.politics = politics
	report.political_lines = politics.all_lines()
	report.roster_lines = PackedStringArray(["Ivo is still changing."])
	report.money_change = 25
	report.blood_reserve_change = -10
	report.notoriety_change = 12
	return report


func test_sections_come_in_the_reviewing_order_and_group_their_lines() -> void:
	_screen.show_report(_full_report())
	assert_array(Array(_screen.get_headings())).is_equal(ORDER)
	var lines := _screen.get_lines()
	assert_str(lines[0]).is_equal("Dawn ends night 4.")
	assert_str(lines[1]).is_equal("The sun forced you back to the HQ.")
	assert_array(Array(_screen.get_section("Important"))).is_equal(
			["The dawn autosave failed. Save at a save point to keep this night.",
			"The town is growing afraid of the night."])
	assert_array(Array(_screen.get_section("Tonight's operations"))).is_equal(["A quiet guard", "Success",
			"The corridor is clear.", "Copy a ledger", "Failure", "Mara came back empty-handed."])
	assert_array(Array(_screen.get_section("Blame and consequences"))).is_equal(["House Draven blames House Morvane."])
	assert_array(Array(_screen.get_section("The families"))).is_equal(["Draven doubles the watch on its cellars.",
			"Morvane fills its empty post."])
	assert_array(Array(_screen.get_section("Rumours"))).is_equal(["They say the quay has a new master."])
	assert_array(Array(_screen.get_section("Your people"))).is_equal(["Ivo is still changing."])
	assert_array(Array(_screen.get_section("The HQ"))).is_equal(["Money +25", "Blood reserve -10",
			"Your notoriety has risen."])
	assert_array(Array(_screen.get_section("Next"))).is_equal([DawnReportScreen.NEXT_STEP])


func test_empty_sections_are_left_out_and_without_politics_by_kind_the_lines_go_under_the_families() -> void:
	var report := DawnReport.new()
	report.night = 2
	report.political_lines = PackedStringArray(["House Veyr hosts a quiet dinner."])
	_screen.show_report(report)
	assert_array(Array(_screen.get_headings())).is_equal(["Tonight's operations", "The families", "The HQ", "Next"])
	assert_array(Array(_screen.get_section("The families"))).is_equal(["House Veyr hosts a quiet dinner."])


func test_important_items_stand_out_and_detail_is_secondary() -> void:
	_screen.show_report(_full_report())
	await get_tree().process_frame
	var by_text: Dictionary[String, Label] = {}
	for node: Node in _screen.find_children("*", "Label", true, false):
		by_text[(node as Label).text] = node as Label
	var color := func(text: String) -> Color: return by_text[text].get_theme_color(&"font_color")
	var size := func(text: String) -> int: return by_text[text].get_theme_font_size(&"font_size")
	assert_that(color.call("Important")).is_equal(PixelUi.role_color(PixelUi.Role.WARNING))
	assert_that(color.call("A quiet guard")).is_equal(PixelUi.role_color(PixelUi.Role.PRIMARY))
	assert_that(color.call("The corridor is clear.")).is_equal(PixelUi.role_color(PixelUi.Role.BODY))
	assert_that(color.call("Success")).is_equal(PixelUi.role_color(PixelUi.Role.COMPLETED))
	assert_that(color.call("Failure")).is_equal(PixelUi.role_color(PixelUi.Role.WARNING))
	assert_that(color.call("Money +25")).is_equal(PixelUi.role_color(PixelUi.Role.SECONDARY))
	assert_int(size.call("Money +25")).is_less(size.call("A quiet guard"))
	assert_int(size.call("Dawn")).is_greater(size.call("A quiet guard"))
	# The operation's text is indented under its title.
	assert_float(by_text["The corridor is clear."].get_global_rect().position.x).is_greater(
			by_text["A quiet guard"].get_global_rect().position.x)


func test_no_political_number_only_the_resources_are_numbers() -> void:
	_screen.show_report(_full_report())
	var digits := RegEx.create_from_string("[0-9]")
	for text: String in _screen.get_lines():
		if text in ["Money +25", "Blood reserve -10", "Dawn ends night 4."]:
			continue
		assert_object(digits.search(text)).override_failure_message(text).is_null()


func test_nothing_clips_with_a_long_report() -> void:
	var report := _full_report()
	var long := "A long line of the night's account that wraps over more than one line inside the report box."
	for i: int in 6:
		report.entries.append({"operation": &"op_t", "title": "An operation with a rather long title, number %s" %
				["one", "two", "three", "four", "five", "six"][i], "result": OperationResult.PARTIAL, "text": long})
	report.politics.rumours.append(long)
	_screen.show_report(report)
	await get_tree().process_frame
	assert_array(Array(UiOverflow.problems(_screen))).override_failure_message(
			"\n".join(UiOverflow.problems(_screen))).is_empty()
	assert_vector((_screen.get_node(^"Box") as Control).size).is_equal(Vector2(440, 300))
