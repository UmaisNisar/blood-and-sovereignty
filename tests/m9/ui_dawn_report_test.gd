extends GdUnitTestSuite
## The dawn report screen (M9 plan D12, D16): opened by NightCycle.dawn_reported(report) without pausing; the
## night that ended, the forced retreat, each entry's title, result in words and text, money and Blood reserve
## changes as signed numbers, notoriety in words only, a failed autosave; closed by interact or back; menu
## signals once each. A fake NightCycle sends the report (tests/m9/fixtures/ui_fakes.gd).

const REPORT_SCENE := "res://ui/hq/dawn_report.tscn"
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _cycle: Fakes.FakeNightCycle
var _screen: DawnReportScreen
var _opened: Array[StringName] = []
var _closed: Array[StringName] = []


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_opened.clear()
	_closed.clear()
	EventBus.menu_opened.connect(_on_opened)
	EventBus.menu_closed.connect(_on_closed)
	_cycle = Fakes.FakeNightCycle.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_layer.add_child(_cycle)
	_screen = (load(REPORT_SCENE) as PackedScene).instantiate() as DawnReportScreen
	_screen.night_cycle = _cycle
	_layer.add_child(_screen)


func after_test() -> void:
	EventBus.menu_opened.disconnect(_on_opened)
	EventBus.menu_closed.disconnect(_on_closed)
	_layer.free()


func _on_opened(menu_id: StringName) -> void:
	_opened.append(menu_id)


func _on_closed(menu_id: StringName) -> void:
	_closed.append(menu_id)


func _report(night: int, forced: bool, money: int, reserve: int, notoriety: int,
		autosave: Error = OK) -> DawnReport:
	var report := DawnReport.new()
	report.night = night
	report.forced_retreat = forced
	report.entries = [
		{"operation": &"op_t_rumour", "title": "Spread a rumour", "result": OperationResult.SUCCESS,
				"text": "The rumour took hold in the market."},
		{"operation": &"op_t_seal", "title": "The broken seal", "result": OperationResult.PARTIAL,
				"text": "You found a clue, but not the culprit."},
	]
	report.money_change = money
	report.blood_reserve_change = reserve
	report.notoriety_change = notoriety
	report.autosave_error = autosave
	return report


func test_dawn_reported_opens_it_with_every_line_in_order() -> void:
	_cycle.dawn_reported.emit(_report(3, false, 12, -5, 7))
	assert_bool(_screen.is_open()).is_true()
	assert_bool(get_tree().paused).is_false()
	assert_array(_opened).is_equal([DawnReportScreen.MENU_ID])
	# M14 G12: grouped under headings, each title then its result word, the HQ's resources as small detail.
	assert_array(Array(_screen.get_lines())).is_equal([
		"Dawn ends night 3.",
		"Tonight's operations",
		"Spread a rumour", "Success",
		"The rumour took hold in the market.",
		"The broken seal", "Partial success",
		"You found a clue, but not the culprit.",
		"The HQ",
		"Money +12", "Blood reserve -5",
		"Your notoriety has risen.",
		"Next", DawnReportScreen.NEXT_STEP,
	])
	assert_str(_screen.get_hint()).is_equal("[E] Continue")


func test_a_forced_retreat_and_a_failed_autosave_each_get_a_line() -> void:
	_screen.show_report(_report(1, true, 0, 0, -3, ERR_FILE_CANT_WRITE))
	var lines := _screen.get_lines()
	assert_str(lines[0]).is_equal("Dawn ends night 1.")
	assert_str(lines[1]).is_equal("The sun forced you back to the HQ.")
	assert_bool("Money unchanged" in lines).is_true()
	# M14 §4D H8 (ReserveUse): an unmoved reserve nothing can use or change is left out of the report.
	assert_bool("Blood reserve unchanged" in lines).is_false()
	assert_bool("Your notoriety has fallen." in lines).is_true()
	# M14 G12: a failed autosave is important, so it comes first, under its own heading.
	assert_array(Array(_screen.get_section("Important"))).is_equal(
			["The dawn autosave failed. Save at a save point to keep this night."])
	assert_str(_screen.get_headings()[0]).is_equal("Important")


func test_the_opening_night_and_an_empty_night_read_in_words() -> void:
	var report := DawnReport.new()
	_screen.show_report(report)
	assert_array(Array(_screen.get_lines())).is_equal(["Dawn ends the opening night.", "Tonight's operations",
			"Nothing was planned for the night.", "The HQ", "Money unchanged",
			"Your notoriety is unchanged.", "Next", DawnReportScreen.NEXT_STEP])  # H8: no idle reserve line


func test_notoriety_is_never_a_number() -> void:
	# Money +3, reserve +4 and night 2 share no digits with these notoriety changes.
	for change: int in [7, -18, 55, 0]:
		_screen.show_report(_report(2, false, 3, 4, change))
		for text: String in _screen.get_texts():
			if change != 0:
				assert_bool(text.contains(str(absi(change)))).override_failure_message(text).is_false()
			if text.to_lower().contains("notoriety"):
				assert_bool(RegEx.create_from_string("[0-9]").search(text) == null).override_failure_message(
						text).is_true()
	assert_str(DawnReportScreen.notoriety_words(40)).is_equal("Your notoriety has risen.")
	assert_str(DawnReportScreen.notoriety_words(-1)).is_equal("Your notoriety has fallen.")


func test_interact_or_back_closes_it_once_and_the_opening_press_is_ignored() -> void:
	await _keys.next_frame()
	_cycle.dawn_reported.emit(_report(2, false, 1, 1, 0))
	_keys.press(&"interact")  # same frame: the press that ended the night
	assert_bool(_screen.is_open()).is_true()
	await _keys.press_later(&"interact")
	assert_bool(_screen.is_open()).is_false()
	assert_array(_closed).is_equal([DawnReportScreen.MENU_ID])
	_screen.show_report(_report(3, false, 1, 1, 0))
	await _keys.press_later(&"cancel")
	assert_bool(_screen.is_open()).is_false()
	assert_array(_closed).is_equal([DawnReportScreen.MENU_ID, DawnReportScreen.MENU_ID])


func test_the_box_stays_fixed_and_long_reports_scroll_inside_it() -> void:
	var report := _report(4, true, 1, 1, 1, ERR_FILE_CANT_WRITE)
	for i: int in 12:
		report.entries.append({"operation": &"op_t", "title": "Entry %d" % i, "result": OperationResult.FAILURE,
				"text": "A line of report text that is long enough to wrap onto a second line in the box."})
	_screen.show_report(report)
	var box := _screen.get_node(^"Box") as Control
	assert_vector(box.size).is_equal(Vector2(440, 300))
	var scroll := _screen.get_node(^"Box/Scroll") as ScrollContainer
	await _keys.wait_until(func() -> bool: return scroll.get_v_scroll_bar().max_value > scroll.size.y)
	await _keys.press_later(&"move_down")
	await _keys.press_later(&"move_down")
	assert_int(scroll.scroll_vertical).is_equal(2 * MenuStyle.ROW_PITCH)
	assert_vector(box.size).is_equal(Vector2(440, 300))
	assert_bool(_screen.is_open()).is_true()
