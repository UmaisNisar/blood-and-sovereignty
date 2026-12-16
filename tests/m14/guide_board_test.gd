extends GdUnitTestSuite
## The operations board explains planning (M14 plan E5, R2): at dusk it says, in plain words, that choosing tonight's
## operation sets the night's objective and where to go (shown in the journal and the tracker) and that what Adrian
## does decides the result at dawn; at night it says the same of tonight's plan. No digits in it; it sits above the
## two columns inside the unchanged box. Fake NightCycle and Headquarters (the M9 fixtures).

const BOARD_SCENE := "res://ui/hq/operations_board.tscn"
const Fakes := preload("res://tests/m9/fixtures/ui_fakes.gd")

var _layer: CanvasLayer
var _cycle: Fakes.FakeNightCycle
var _board: OperationsBoard


func before_test() -> void:
	_cycle = Fakes.FakeNightCycle.new()
	_cycle.offered = Fakes.demo_operations()
	_cycle.operation_registry.operations = Fakes.demo_operations()
	var hq := Fakes.FakeHeadquarters.new()
	_layer = CanvasLayer.new()
	get_tree().root.add_child(_layer)
	for node: Node in [_cycle, hq]:
		_layer.add_child(node)
	_board = (load(BOARD_SCENE) as PackedScene).instantiate() as OperationsBoard
	_board.night_cycle = _cycle
	_board.headquarters = hq
	_board.location_registry = Fakes.locations()
	_layer.add_child(_board)


func after_test() -> void:
	_layer.free()
	get_tree().paused = false


func test_at_dusk_it_says_what_planning_does() -> void:
	_board.open()
	var text := _board.get_explanation()
	assert_str(text).is_equal(OperationsBoard.PLANNING_EXPLAINED)
	for words: String in ["Choose tonight's operation", "objective and where to go", "journal", "at dawn"]:
		assert_str(text).contains(words)
	assert_bool(RegEx.create_from_string("[0-9]").search(text) == null).is_true()


func test_at_night_it_explains_tonights_plan() -> void:
	_cycle.phase = NightPhase.NIGHT
	_cycle.planned = &"op_t_seal"
	_board.open()
	assert_str(_board.get_explanation()).is_equal(OperationsBoard.PLAN_EXPLAINED)
	assert_array(Array(_board.get_texts())).contains(["The broken seal"])
	assert_array(Array(_board.get_dossier())).contains(["Find out who broke the seal on the letter."])


func test_the_explanation_sits_above_the_columns_inside_the_box() -> void:
	_board.open()
	var box := _board.get_node(^"Box") as Control
	var explain := (_board.get_node(^"Box/Explain") as Control).get_global_rect()
	assert_vector(box.size).is_equal(Vector2(600, 340))
	assert_bool(box.get_global_rect().encloses(explain)).is_true()
	for path: NodePath in [^"Box/Title", ^"Box/Choices", ^"Box/Dossier"]:  # M14 G6: cards left, dossier right
		assert_bool(explain.intersects((_board.get_node(path) as Control).get_global_rect())) \
				.override_failure_message(String(path)).is_false()
	assert_int((_board.get_node(^"Box/Explain") as Label).get_line_count()).is_less_equal(3)
