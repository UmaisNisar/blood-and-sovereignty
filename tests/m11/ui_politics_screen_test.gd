extends GdUnitTestSuite
## The politics screen (M11 plan F10; GDD §1A.5, §12.4.8; Q-51): opened by EventBus.politics_requested, only at
## the HQ; for each family in Politics.FAMILIES order its name, Adrian's tier in words and the assessment's
## lines; never a number, and never a raw value read; a fixed box that scrolls inside; left/right jump between
## families, up/down scroll, cancel closes; an HQ screen for the screen timer. Fake Factions and NightCycle.

const SCREEN_SCENE := "res://ui/hq/politics_screen.tscn"
const Fakes := preload("res://tests/m11/fixtures/ui_factions_fakes.gd")
const M10Fakes := preload("res://tests/m10/fixtures/ui_roster_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const BOX_SIZE := Vector2(400, 280)

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _factions: Fakes.FakeFactions
var _cycle: M10Fakes.FakeCycle
var _screen: PoliticsScreen


func before() -> void:
	_keys.install()


func after() -> void:
	_keys.restore()


func before_test() -> void:
	_factions = Fakes.FakeFactions.new()
	_factions.names = {Politics.VEYR: "House Veyr", Politics.DRAVEN: "House Draven", Politics.MORVANE: "House Morvane",
			Politics.SABLE: "House Sable"}
	_factions.tiers = {Politics.DRAVEN: Politics.RELIABLE, Politics.MORVANE: Politics.EXCELLENT}
	_factions.phrases = {
		Politics.VEYR: PackedStringArray(["Veyr seems strong."]),
		Politics.DRAVEN: PackedStringArray(["Draven's garrison is severely weakened.", "Draven distrusts Sable."]),
		Politics.MORVANE: PackedStringArray(["Morvane's forces are strong.", "Its lieutenant drinks alone.",
				"Morvane will likely look for whoever did this."]),
	}
	_cycle = M10Fakes.FakeCycle.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	_layer.add_child(_factions)
	_layer.add_child(_cycle)
	_screen = (load(SCREEN_SCENE) as PackedScene).instantiate() as PoliticsScreen
	_screen.factions = _factions
	_screen.night_cycle = _cycle
	_layer.add_child(_screen)


func after_test() -> void:
	_layer.free()


func test_the_request_opens_it_at_the_hq_with_each_family_in_words() -> void:
	var opened: Array[StringName] = []
	var on_opened := func(id: StringName) -> void: opened.append(id)
	EventBus.menu_opened.connect(on_opened)
	EventBus.politics_requested.emit()
	EventBus.menu_opened.disconnect(on_opened)
	assert_bool(_screen.is_open()).is_true()
	assert_array(opened).is_equal([PoliticsScreen.MENU_ID])
	assert_bool(get_tree().paused).is_false()
	assert_array(Array(_screen.get_lines())).is_equal([
		"House Veyr: Limited intelligence", "Veyr seems strong.",
		"House Draven: Reliable intelligence", "Draven's garrison is severely weakened.", "Draven distrusts Sable.",
		"House Morvane: Excellent intelligence", "Morvane's forces are strong.", "Its lieutenant drinks alone.",
		"Morvane will likely look for whoever did this.",
		"House Sable: Limited intelligence", "Nothing certain is known.",
	])
	assert_str(_screen.get_current_family()).is_equal(Politics.VEYR)
	assert_bool("Map table" in _screen.get_texts()).is_true()
	assert_str(_screen.get_hint()).is_equal("[A] [D] Family  [Esc] Back")
	await _keys.send_later(Keys.button(JOY_BUTTON_X, true))  # the gamepad: the stick's one glyph for both sides
	assert_str(_screen.get_hint()).is_equal("(LS) Family  (B) Back")


func test_each_tier_has_its_words() -> void:
	for tier: StringName in Politics.TIERS:
		_factions.tiers[Politics.SABLE] = tier
		_screen.open()
		assert_str(_screen.tier_words(Politics.SABLE)).is_equal(PoliticsScreen.TIER_WORDS[tier])
		assert_bool("House Sable: %s" % PoliticsScreen.TIER_WORDS[tier] in _screen.get_lines()).is_true()
		_screen.close()
	assert_array(PoliticsScreen.TIER_WORDS.values()).is_equal(["Limited intelligence", "Reliable intelligence",
			"Excellent intelligence"])


## Q-51: with non-zero attributes, relations, reputations and harm behind it, the screen shows no digit and
## never asks for a raw value.
func test_no_number_is_shown_and_no_raw_value_is_read() -> void:
	for family: StringName in Politics.FAMILIES:
		for attribute: StringName in Politics.ATTRIBUTES:
			_factions.attributes["%s/%s" % [family, attribute]] = 4
	_factions.reputations = {Politics.BUTCHER: 7, Politics.GHOST: 2}
	_factions.harm = 9
	_factions.relations[Politics.pair_key(Politics.DRAVEN, Politics.SABLE)] = Politics.HOSTILE
	for tier: StringName in Politics.TIERS:
		_factions.tiers[Politics.VEYR] = tier
		_screen.open()
		var texts := _screen.get_texts()
		assert_int(texts.size()).is_greater(10)
		var digits := RegEx.create_from_string("[0-9]")
		for text: String in texts:
			assert_object(digits.search(text)).override_failure_message(text).is_null()
		_screen.close()
	assert_array(Array(_factions.raw_reads)).is_empty()


func test_away_from_the_hq_it_does_not_open() -> void:
	var opened: Array[StringName] = []
	var on_opened := func(id: StringName) -> void: opened.append(id)
	EventBus.menu_opened.connect(on_opened)
	_cycle.location = &"loc_demo_street"
	EventBus.politics_requested.emit()
	assert_bool(_screen.can_open()).is_false()
	assert_bool(_screen.is_open()).is_false()
	_screen.night_cycle = Node.new()  # no get_location: not known to be at the HQ
	_screen.open()
	assert_bool(_screen.is_open()).is_false()
	_screen.night_cycle.free()
	EventBus.menu_opened.disconnect(on_opened)
	assert_array(opened).is_empty()


func test_left_and_right_jump_between_families_and_up_and_down_scroll() -> void:
	_add_lines(Politics.VEYR, 14)
	_screen.open()
	await _keys.next_frame()
	var scroll := _screen.get_scroll()
	await _keys.press_later(&"move_right")
	assert_str(_screen.get_current_family()).is_equal(Politics.DRAVEN)
	var draven_top: int = scroll.scroll_vertical
	assert_int(draven_top).is_greater(0)
	assert_str(_cursor(Politics.DRAVEN)).is_equal(">")
	assert_str(_cursor(Politics.VEYR)).is_empty()
	await _keys.press_later(&"move_up")
	assert_int(scroll.scroll_vertical).is_equal(draven_top - MenuStyle.ROW_PITCH)
	assert_str(_screen.get_current_family()).is_equal(Politics.DRAVEN)  # its heading is still in view
	for i: int in 12:  # Draven's heading leaves the bottom of the view: the cursor follows to Veyr
		await _keys.press_later(&"move_up")
	assert_int(scroll.scroll_vertical).is_equal(0)
	assert_str(_screen.get_current_family()).is_equal(Politics.VEYR)
	assert_str(_cursor(Politics.VEYR)).is_equal(">")
	await _keys.press_later(&"move_right")
	await _keys.press_later(&"move_left")
	assert_int(scroll.scroll_vertical).is_equal(0)
	await _keys.press_later(&"move_left")  # clamped at the first family
	assert_str(_screen.get_current_family()).is_equal(Politics.VEYR)
	await _keys.press_later(&"move_down")
	assert_int(scroll.scroll_vertical).is_equal(MenuStyle.ROW_PITCH)
	for i: int in 5:
		await _keys.press_later(&"move_right")
	assert_str(_screen.get_current_family()).is_equal(Politics.SABLE)
	await _keys.press_later(&"interact")  # nothing to choose
	assert_bool(_screen.is_open()).is_true()
	await _keys.press_later(&"cancel")
	assert_bool(_screen.is_open()).is_false()


func test_it_redraws_when_factions_change_and_the_box_never_changes_size() -> void:
	var box := _screen.get_node(^"Box") as Panel
	_screen.open()
	assert_vector(box.size).is_equal(BOX_SIZE)
	_add_lines(Politics.SABLE, 30)
	_factions.tiers[Politics.SABLE] = Politics.RELIABLE
	_factions.changed.emit()
	assert_bool("House Sable: Reliable intelligence" in _screen.get_lines()).is_true()
	assert_bool("Sable line 29." in _screen.get_lines()).is_true()
	await _keys.next_frame()
	assert_vector(box.size).is_equal(BOX_SIZE)
	assert_vector(_screen.get_scroll().size).is_equal(Vector2(384, 232))
	_screen.close()
	assert_bool(_factions.changed.is_connected(_screen.refresh)).is_false()


func test_it_counts_as_hq_screen_time_and_freed_it_still_sends_menu_closed() -> void:
	var clock := HqScreenClock.new()
	clock.debug_build_check = func() -> bool: return true
	clock.paused_check = func() -> bool: return false
	_layer.add_child(clock)
	clock.set_process(false)
	assert_bool(PoliticsScreen.MENU_ID in HqScreenClock.SCREENS).is_true()
	var closed: Array[StringName] = []
	var on_closed := func(id: StringName) -> void: closed.append(id)
	EventBus.menu_closed.connect(on_closed)
	_screen.open()
	assert_bool(clock.is_counting()).is_true()
	clock.advance(2.0)
	_screen.close()
	assert_bool(clock.is_counting()).is_false()
	clock.advance(1.0)
	assert_float(clock.hq_seconds).is_equal_approx(2.0, 0.0001)
	_screen.open()
	_screen.free()
	EventBus.menu_closed.disconnect(on_closed)
	assert_array(closed).is_equal([PoliticsScreen.MENU_ID, PoliticsScreen.MENU_ID])
	assert_bool(clock.is_counting()).is_false()


func _add_lines(family: StringName, count: int) -> void:
	var lines := PackedStringArray()
	for i: int in count:
		lines.append("%s line %s." % [String(family).trim_prefix("family_").capitalize(), str(i)])
	_factions.phrases[family] = lines


func _cursor(family: StringName) -> String:
	return (_screen.get_node(^"Box/Scroll/List").get_node(NodePath(String(family))).get_node(^"Cursor") as Label).text
