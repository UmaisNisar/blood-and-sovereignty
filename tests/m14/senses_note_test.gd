extends GdUnitTestSuite
## SensesNote (M14 plan E12; agent B3): a contextual line shows only while Enhanced Senses is on, Adrian is
## within its radius and its conditions hold (re-checked when story state changes); never while off; the first
## allowed note on a parent wins; it sits on the rim layer above the parent.

const FLAG := &"flag_slice_found_hatch"

var _senses: EnhancedSenses
var _world: Node2D
var _player: Node2D
var _target: Node2D


func before_test() -> void:
	GameState.reset()
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	get_tree().root.add_child(_senses)
	_world = Node2D.new()
	get_tree().root.add_child(_world)
	_player = Node2D.new()
	_player.add_to_group(&"player")
	_world.add_child(_player)
	_target = Node2D.new()
	_target.name = "Factor"
	_target.position = Vector2(100, 100)
	_world.add_child(_target)


func after_test() -> void:
	_world.free()
	_senses.free()
	GameState.reset()


func _note(line: String, flag: StringName = &"", negate: bool = false) -> SensesNote:
	var note := SensesNote.new()
	note.senses_note = line
	if flag != &"":
		var condition := ConditionData.new()
		condition.type = ConditionData.Type.FLAG_SET
		condition.subject = flag
		condition.negate = negate
		note.conditions = [condition]
	_target.add_child(note)
	return note


func _step(senses_on: bool) -> void:
	_senses.set_active(senses_on, true)
	_senses._process(0.0)
	await get_tree().process_frame


func test_a_note_shows_only_while_on_and_close() -> void:
	var note := _note("Fear on his breath.")
	_player.position = _target.position + Vector2(20, 0)
	await _step(false)
	assert_bool(note.is_shown()).override_failure_message("never while off").is_false()
	await _step(true)
	assert_bool(note.is_shown()).is_true()
	_player.position = _target.position + Vector2(41, 0)
	await _step(true)
	assert_bool(note.is_shown()).override_failure_message("too far").is_false()
	_player.position = _target.position + Vector2(0, 39)
	await _step(true)
	assert_bool(note.is_shown()).is_true()
	await _step(false)
	assert_bool(note.is_shown()).is_false()


func test_a_note_waits_for_its_conditions() -> void:
	var note := _note("Ink still wet.", FLAG)
	_player.position = _target.position
	await _step(true)
	assert_bool(note.is_shown()).override_failure_message("before Adrian learned it").is_false()
	GameState.set_flag(FLAG)
	await _step(true)
	assert_bool(note.is_shown()).is_true()


func test_the_first_allowed_note_on_a_parent_wins() -> void:
	var later := _note("Later line.", FLAG)
	var early := _note("Early line.", FLAG, true)
	_player.position = _target.position
	await _step(true)
	assert_bool(later.is_shown()).is_false()
	assert_bool(early.is_shown()).is_true()
	GameState.set_flag(FLAG)
	await _step(true)
	assert_bool(later.is_shown()).is_true()
	assert_bool(early.is_shown()).is_false()


func test_a_hidden_parent_says_nothing() -> void:
	var note := _note("Fear on his breath.")
	_player.position = _target.position
	_target.hide()
	await _step(true)
	assert_bool(note.is_shown()).is_false()


func test_the_line_sits_above_the_parent_on_the_rim_layer() -> void:
	var note := _note("Fear on his breath.")
	_player.position = _target.position
	await _step(true)
	var label := _senses.get_rim_layer().get_node(^"FactorNote") as Label
	assert_str(label.text).is_equal("Fear on his breath.")
	var centre: Vector2 = label.position + label.size / 2.0
	assert_float(centre.x).is_equal_approx(_target.position.x + note.offset.x, 1.0)
	assert_float(centre.y).is_equal_approx(_target.position.y + note.offset.y, 1.0)
	note.free()
	assert_bool(label.is_queued_for_deletion()).is_true()
