extends GdUnitTestSuite
## Main is unchanged by default (M13 plan H1; agent E): `start_slot` is -1 and the start trip goes to Main's own
## start location, loading nothing; a set `start_slot` loads that slot instead, and one SaveManager refuses (an
## empty slot) falls back to the start trip. Every existing test and harness relies on the defaults.

const Flow := preload("res://tests/m13/flow_fixtures.gd")
const MAIN := "res://core/main/main.tscn"

var _flow := Flow.new()
var _main: Node = null
var _loads: Array[Array] = []


func before_test() -> void:
	_flow.begin()
	_loads.clear()
	SaveManager.load_finished.connect(_on_load_finished)


func after_test() -> void:
	SaveManager.load_finished.disconnect(_on_load_finished)
	if is_instance_valid(_main):
		_main.free()
	_main = null
	_flow.end()


func test_by_default_main_starts_its_own_trip_and_loads_nothing() -> void:
	_main = (load(MAIN) as PackedScene).instantiate()
	assert_int(int(_main.get(&"start_slot"))).is_equal(-1)
	assert_str(String(_main.get(&"start_location"))).is_equal(String(Flow.STREET))
	assert_str(String(_main.get(&"start_spawn"))).is_equal("start")
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], Flow.TIMEOUT_MS)
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(Flow.STREET))
	assert_array(_loads).is_empty()
	assert_bool(SaveManager.is_busy()).is_false()


func test_a_start_slot_loads_that_save() -> void:
	GameState.set_flag(&"flag_m13_flow_saved")
	assert_int(SaveManager.save_checkpoint(3, Flow.HQ, Flow.HQ_SPAWN)).is_equal(OK)
	GameState.reset()
	_main = (load(MAIN) as PackedScene).instantiate()
	_main.set(&"start_slot", 3)
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], Flow.TIMEOUT_MS)
	assert_array(_loads).is_equal([[3, OK]])
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(Flow.HQ))
	assert_bool(GameState.has_flag(&"flag_m13_flow_saved")).is_true()


func test_a_refused_start_slot_falls_back_to_the_start_trip() -> void:
	_main = (load(MAIN) as PackedScene).instantiate()
	_main.set(&"start_slot", 1)  # Empty in the test folder.
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], Flow.TIMEOUT_MS)
	assert_array(_loads).is_equal([[1, ERR_FILE_NOT_FOUND]])
	assert_str(String(SceneRouter.current_location().location_id)).is_equal(String(Flow.STREET))


func test_a_refused_start_slot_with_a_handler_calls_it_instead_of_any_trip() -> void:
	var refused: Array[Error] = []
	_main = (load(MAIN) as PackedScene).instantiate()
	_main.set(&"start_slot", 1)  # Empty in the test folder.
	_main.set(&"start_slot_refused", func(error: Error) -> void: refused.append(error))
	add_child(_main)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_array(refused).is_equal([ERR_FILE_NOT_FOUND])
	assert_object(SceneRouter.current_location()).is_null()
	assert_bool(SceneRouter.is_transitioning()).is_false()


func test_the_title_built_main_carries_the_end_card_on_its_own_layer() -> void:
	_main = GameStart.make_main(Flow.data(), GameStart.NO_SLOT)
	var card := _main.get_node_or_null(^"SliceEndCard") as SliceEndCard
	assert_object(card).is_not_null()
	var ui := _main.get_node(^"UI") as CanvasLayer
	var fade := _main.get_node(^"Transition") as CanvasLayer
	assert_int(card.layer).is_greater(ui.layer)
	assert_int(card.layer).is_less(fade.layer)


func _on_load_finished(slot: int, error: Error) -> void:
	_loads.append([slot, error])
