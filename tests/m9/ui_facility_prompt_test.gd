extends GdUnitTestSuite
## The build prompt (M9 plan D10, D16): opened by EventBus.facility_slot_used(facility_id) without pausing; the
## facility's name, description and cost and the money held; opens on "Not now"; "Build" builds through
## Headquarters and closes, or says "Not enough money." and spends nothing; built only at dusk; menu signals
## once each. Fake NightCycle and Headquarters (tests/m9/fixtures/ui_fakes.gd).

const PROMPT_SCENE := "res://ui/hq/facility_prompt.tscn"
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")
const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const MAP_ROOM := &"facility_map_room"

var _keys: Keys = Keys.new()
var _layer: CanvasLayer
var _cycle: Fakes.FakeNightCycle
var _hq: Fakes.FakeHeadquarters
var _prompt: FacilityPrompt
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
	_hq = Fakes.FakeHeadquarters.new()
	_hq.registry.facilities = [Fakes.map_room()]
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_cycle, _hq]:
		_layer.add_child(node)
	_prompt = (load(PROMPT_SCENE) as PackedScene).instantiate() as FacilityPrompt
	_prompt.night_cycle = _cycle
	_prompt.headquarters = _hq
	_layer.add_child(_prompt)


func after_test() -> void:
	EventBus.menu_opened.disconnect(_on_opened)
	EventBus.menu_closed.disconnect(_on_closed)
	_layer.free()


func _on_opened(menu_id: StringName) -> void:
	_opened.append(menu_id)


func _on_closed(menu_id: StringName) -> void:
	_closed.append(menu_id)


func test_the_slot_opens_it_with_name_description_cost_and_money_on_not_now() -> void:
	_hq.money = 55
	EventBus.facility_slot_used.emit(MAP_ROOM)
	assert_bool(_prompt.is_open()).is_true()
	assert_bool(get_tree().paused).is_false()
	assert_array(_opened).is_equal([FacilityPrompt.MENU_ID])
	assert_str(_prompt.get_facility_id()).is_equal(MAP_ROOM)
	var texts := _prompt.get_texts()
	for expected: String in ["Map room", "A table of maps and notes. Your contacts plan better.",
			"Cost 40   You have 55"]:
		assert_bool(expected in texts).override_failure_message(expected).is_true()
	assert_array(Array(_prompt.get_choices())).is_equal(["Build", "Not now"])
	assert_int(_prompt.get_selected()).is_equal(FacilityPrompt.Choice.NOT_NOW)
	assert_str(_prompt.get_message()).is_empty()


func test_build_when_affordable_spends_the_cost_and_closes() -> void:
	_hq.money = 55
	_prompt.open_for(MAP_ROOM)
	await _keys.press_later(&"move_up")
	assert_int(_prompt.get_selected()).is_equal(FacilityPrompt.Choice.BUILD)
	await _keys.press_later(&"interact")
	assert_array(Array(_hq.calls)).is_equal(["build facility_map_room"])
	assert_bool(_hq.has_facility(MAP_ROOM)).is_true()
	assert_int(_hq.money).is_equal(15)
	assert_bool(_prompt.is_open()).is_false()
	assert_array(_closed).is_equal([FacilityPrompt.MENU_ID])


func test_build_when_it_cannot_be_afforded_says_not_enough_money_and_spends_nothing() -> void:
	_hq.money = 30
	_prompt.open_for(MAP_ROOM)
	assert_str(_prompt.get_message()).is_equal("Not enough money.")  # said from the start
	await _keys.press_later(&"move_up")
	await _keys.press_later(&"interact")
	assert_array(Array(_hq.calls)).is_equal(["build facility_map_room"])
	assert_bool(_hq.has_facility(MAP_ROOM)).is_false()
	assert_int(_hq.money).is_equal(30)
	assert_bool(_prompt.is_open()).is_true()
	assert_str(_prompt.get_message()).is_equal("Not enough money.")


func test_not_now_and_back_close_without_building() -> void:
	_hq.money = 99
	_prompt.open_for(MAP_ROOM)
	await _keys.press_later(&"interact")  # on "Not now"
	assert_bool(_prompt.is_open()).is_false()
	_prompt.open_for(MAP_ROOM)
	await _keys.press_later(&"move_up")
	await _keys.press_later(&"cancel")
	assert_bool(_prompt.is_open()).is_false()
	assert_array(Array(_hq.calls)).is_empty()
	assert_array(_closed).is_equal([FacilityPrompt.MENU_ID, FacilityPrompt.MENU_ID])


func test_the_opening_press_never_builds() -> void:
	_hq.money = 99
	await _keys.next_frame()
	EventBus.facility_slot_used.emit(MAP_ROOM)
	_keys.press(&"move_up")
	_keys.press(&"interact")
	assert_bool(_prompt.is_open()).is_true()
	assert_array(Array(_hq.calls)).is_empty()


func test_at_night_or_when_built_only_not_now_is_offered() -> void:
	_hq.money = 99
	_cycle.phase = NightPhase.NIGHT
	_prompt.open_for(MAP_ROOM)
	assert_array(Array(_prompt.get_choices())).is_equal(["Not now"])
	assert_str(_prompt.get_message()).is_equal("Build at dusk, before the night begins.")
	await _keys.press_later(&"move_up")
	assert_int(_prompt.get_selected()).is_equal(FacilityPrompt.Choice.NOT_NOW)
	_prompt.build()
	assert_array(Array(_hq.calls)).is_empty()
	_prompt.close()
	_cycle.phase = NightPhase.DUSK
	_hq.facilities = [MAP_ROOM]
	_prompt.open_for(MAP_ROOM)
	assert_array(Array(_prompt.get_choices())).is_equal(["Not now"])
	assert_str(_prompt.get_message()).is_equal("Already built.")


func test_it_shows_no_political_number() -> void:
	_hq.money = 12
	_hq.notoriety = 77
	_prompt.open_for(MAP_ROOM)
	for text: String in _prompt.get_texts():
		assert_bool(text.contains("77")).override_failure_message(text).is_false()
		assert_bool(text.to_lower().contains("notoriety")).override_failure_message(text).is_false()
