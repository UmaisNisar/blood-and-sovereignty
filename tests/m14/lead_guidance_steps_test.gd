extends GdUnitTestSuite
## M14 QA B1 (lead): once tonight's operation's success conditions hold, it is done, so the tracker's fallback stops
## pointing at it and can say "go home". A fast unit check of GuidanceSteps.is_done (QA's mutation run found only the
## slow real-game opening test caught a broken is_done).

const DONE_FLAG := &"flag_test_op_done"


func _operation() -> OperationData:
	var operation := OperationData.new()
	operation.id = &"op_test"
	var condition := ConditionData.new()
	condition.subject = DONE_FLAG
	operation.success_conditions = [condition]
	return operation


func _view(flags: Array[StringName]) -> WorldView:
	var none: Dictionary[StringName, StringName] = {}
	return WorldView.of(flags, none, [])


func test_done_only_when_its_success_conditions_hold() -> void:
	var operation := _operation()
	assert_bool(GuidanceSteps.is_done(operation, _view([]))).is_false()
	assert_bool(GuidanceSteps.is_done(operation, _view([DONE_FLAG]))).is_true()


func test_never_done_without_a_view_an_operation_or_any_success_condition() -> void:
	assert_bool(GuidanceSteps.is_done(_operation(), null)).is_false()
	assert_bool(GuidanceSteps.is_done(null, _view([DONE_FLAG]))).is_false()
	var open_ended := OperationData.new()
	assert_bool(GuidanceSteps.is_done(open_ended, _view([DONE_FLAG]))).is_false()
