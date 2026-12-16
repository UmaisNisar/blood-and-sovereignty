extends GdUnitTestSuite
## The HUD's night row (M9 plan D3, D16; Q-18): inside UI/Hud/Box; the phase in words ("Dusk", "Night",
## "First light", "Dawn"); while the clock runs, the night left as a bar (no clock time, no numbers); in the
## opening night (clock stopped) only "Night"; nothing moves or resizes. Since M14 addendum 3 (G10) the first-light
## notice is a critical notice on the notice card, sent by the GuidanceDirector, gone after its reading time or when
## the night ends (`Hud.is_notice_shown` reports it). Fake NightCycle.

const HUD_SCENE := "res://ui/hud/hud.tscn"
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")

var _cycle: Fakes.FakeNightCycle
var _hud: Hud
var _card: GuidanceCard
var _director: GuidanceDirector


func before_test() -> void:
	_cycle = Fakes.FakeNightCycle.new()
	_cycle.phase = NightPhase.NIGHT  # the opening night: clock stopped
	add_child(_cycle)
	_hud = (load(HUD_SCENE) as PackedScene).instantiate() as Hud
	_hud.night_cycle = _cycle
	add_child(_hud)
	_card = (load("res://ui/notice/pickup_toast.tscn") as PackedScene).instantiate() as GuidanceCard
	add_child(_card)
	_card.set_process(false)
	_director = GuidanceDirector.new()
	_director.night_cycle = _cycle
	_director.toast = _card
	_director.hint_registry = HintRegistry.new()
	_director.loading_check = func() -> bool: return false
	add_child(_director)
	_director.set_process(false)


func after_test() -> void:
	for node: Node in [_director, _card, _hud, _cycle]:
		if is_instance_valid(node):
			node.free()


func _layout() -> Dictionary[String, Rect2]:
	var rects: Dictionary[String, Rect2] = {}
	for node: Node in _hud.find_children("*", "Control", true, false):
		if node.name != "Fill":
			rects[String(_hud.get_path_to(node))] = (node as Control).get_global_rect()
	return rects


func test_the_opening_night_shows_only_night_inside_the_panel() -> void:
	assert_str(_hud.get_night_word()).is_equal("Night")
	assert_bool(_hud.is_night_bar_shown()).is_false()
	assert_bool(_hud.is_notice_shown()).is_false()
	var box := _hud.get_node(^"Box") as Control
	assert_vector(box.size).is_equal(Hud.BOX_SIZE)
	for path: NodePath in [^"Box/NightLabel", ^"Box/NightTrack"]:
		var rect := (_hud.get_node(path) as Control).get_global_rect()
		assert_bool(box.get_global_rect().encloses(rect)).override_failure_message(String(path)).is_true()


func test_dusk_reads_dusk_with_no_bar() -> void:
	_cycle.phase = NightPhase.DUSK
	_cycle.phase_changed.emit(NightPhase.DUSK)
	assert_str(_hud.get_night_word()).is_equal("Dusk")
	assert_bool(_hud.is_night_bar_shown()).is_false()


func test_while_the_clock_runs_the_night_left_is_a_bar_that_empties() -> void:
	_cycle.start_night()
	assert_str(_hud.get_night_word()).is_equal("Night")
	assert_bool(_hud.is_night_bar_shown()).is_true()
	assert_int(_hud.get_night_fill_width()).is_equal(Hud.NIGHT_BAR_SIZE.x)
	_cycle.tick(floori(Fakes.NIGHT_SECONDS / 2.0))  # Half the night.
	assert_int(_hud.get_night_fill_width()).is_equal(Hud.NIGHT_BAR_SIZE.x / 2)
	_cycle.tick(1)
	assert_int(_hud.get_night_fill_width()).is_equal(1)
	_cycle.tick(0)
	assert_int(_hud.get_night_fill_width()).is_equal(0)


func test_first_light_changes_the_word_and_shows_a_notice_for_its_reading_time() -> void:
	_cycle.start_night()
	_cycle.lit = true
	_cycle.tick(NightCycle.FIRST_LIGHT_SECONDS)
	_cycle.first_light.emit()
	_card.advance(0.0)
	assert_str(_hud.get_night_word()).is_equal("First light")
	assert_bool(_hud.is_notice_shown()).is_true()
	assert_array(Array(_card.get_texts())).is_equal([GuidanceDirector.FIRST_LIGHT_TITLE,
			GuidanceDirector.FIRST_LIGHT_TEXT])
	_card.advance(_card.show_seconds)
	assert_bool(_hud.is_notice_shown()).is_false()
	assert_str(_hud.get_night_word()).is_equal("First light")  # the word stays until dawn


func test_the_notice_goes_when_the_night_ends() -> void:
	_cycle.start_night()
	_cycle.first_light.emit()
	_card.advance(0.0)
	assert_bool(_hud.is_notice_shown()).is_true()
	_cycle.phase = NightPhase.DAWN
	_cycle.running = false
	_cycle.phase_changed.emit(NightPhase.DAWN)
	assert_bool(_hud.is_notice_shown()).is_false()
	assert_str(_hud.get_night_word()).is_equal("Dawn")
	assert_bool(_hud.is_night_bar_shown()).is_false()


func test_no_numbers_or_times_and_nothing_moves_whatever_the_night() -> void:
	var before := _layout()
	_cycle.start_night()
	var light: int = NightCycle.FIRST_LIGHT_SECONDS
	for seconds: int in [NightCycle.NIGHT_SECONDS, 300, light, 12, 0]:
		_cycle.lit = seconds <= light
		_cycle.tick(seconds)
		_cycle.first_light.emit()
		await get_tree().process_frame
		assert_dict(_layout()).is_equal(before)
		for label: Node in _hud.find_children("*", "Label", true, false):
			var text: String = (label as Label).text
			assert_bool(RegEx.create_from_string("[0-9:]").search(text) == null).override_failure_message(
					text).is_true()


func test_the_health_row_then_the_night_row() -> void:
	# M14 addendum 3 (G3): Health on the first row, the night under it; no Blood row.
	assert_vector((_hud.get_node(^"Box/HealthTrack") as Control).position).is_equal(Vector2(10, 1))
	assert_object(_hud.get_node_or_null(^"Box/BloodTrack")).is_null()
	assert_float((_hud.get_node(^"Box/NightTrack") as Control).position.y).is_greater(
			(_hud.get_node(^"Box/HealthTrack") as Control).get_rect().end.y)
	var fills := _hud.find_children("Fill", "ColorRect", true, false)
	assert_int(fills.size()).is_equal(2)
	assert_that((fills[1] as ColorRect).color).is_equal(Hud.NIGHT_FILL)


func test_it_hides_with_the_rest_of_the_hud_under_a_menu() -> void:
	_cycle.start_night()
	EventBus.menu_opened.emit(OperationsBoard.MENU_ID)
	assert_bool(_hud.visible).is_false()
	EventBus.menu_closed.emit(OperationsBoard.MENU_ID)
	assert_bool(_hud.visible).is_true()
