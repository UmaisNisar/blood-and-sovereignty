extends GdUnitTestSuite
## The operation and facility content lint (tests/m9/content_operation_lint.gd) over the real registries, and
## the M9 demo content's shape (plan D10, D15). The planted-problem test builds broken registries here, one of
## each problem, and expects the lint to report each, so the lint is shown to fail when content is wrong.

const Lint := preload("res://tests/m9/content_operation_lint.gd")
const QuestLint := preload("res://tests/m7/content_quest_lint.gd")
const LOCATION_REGISTRY := "res://content/locations/location_registry.tres"
## M13 (plan H9): the slice's night operation follows the two demo playables.
const PLAYABLES: Array[StringName] = [&"op_demo_broken_seal", &"op_demo_quiet_guard", &"op_slice_warehouse"]
## M9's three assignments, of rising difficulty, all repeatable.
const M9_ASSIGNMENTS: Array[StringName] = [&"op_demo_watch_quay", &"op_demo_restock_reserve", &"op_demo_copy_ledger"]


func test_the_real_content_passes() -> void:
	var lint := _real_lint()
	# M9's five, and M11's six greybox assignments (the test lieutenant's three approaches, the framing, the
	# head strike and the intelligence operation on Draven). M13 (plan H9): plus the slice's night operation and
	# its two fail-forward assignments (the Factor's three approaches). M14 §4G (F5): plus the city's four assignments
	# (op_city_settle_debts, op_city_watchman_talks, op_city_watch_gate, op_city_count_lighters).
	assert_int(lint.operations.operations.size()).is_equal(18)
	assert_int(lint.facilities.facilities.size()).is_equal(1)
	var problems := lint.check_all()
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


## Since M11 the board holds more assignments: still the playables first, then every assignment in order
## of difficulty (never harder before easier), M9's three among them with their difficulties and repeating.
func test_the_board_lists_the_playables_first_then_the_assignments_by_rising_difficulty() -> void:
	var registry := load(OperationRegistry.PATH) as OperationRegistry
	var ids: Array[StringName] = []
	var difficulties: Array[int] = []
	var m9_difficulties: Array[int] = []
	for operation: OperationData in registry.operations:
		ids.append(operation.id)
		if not operation.is_playable():
			difficulties.append(operation.difficulty)
		if operation.id in M9_ASSIGNMENTS:
			m9_difficulties.append(operation.difficulty)
			assert_bool(operation.repeatable).override_failure_message("%s should repeat" % operation.id).is_true()
	assert_array(ids.slice(0, PLAYABLES.size())).is_equal(PLAYABLES)
	assert_int(difficulties.size()).is_equal(ids.size() - PLAYABLES.size())
	var sorted := difficulties.duplicate()
	sorted.sort()
	assert_array(difficulties).is_equal(sorted)
	assert_array(m9_difficulties).is_equal([2, 3, 4])
	var seal := registry.find(&"op_demo_broken_seal")
	assert_int(seal.template).is_equal(OperationData.Template.INVESTIGATION)
	assert_str(String(seal.location_id)).is_equal("loc_demo_street")
	assert_str(String(seal.start_consequence)).is_equal("csq_demo_start_broken_seal")
	var guard := registry.find(&"op_demo_quiet_guard")
	assert_int(guard.template).is_equal(OperationData.Template.INFILTRATION)
	assert_str(String(guard.objective)).is_equal("eliminate")
	assert_str(String(guard.location_id)).is_equal("loc_demo_corridor")
	assert_array(guard.progress_conditions).is_empty()


func test_one_assignment_adds_to_the_blood_reserve_and_every_operation_changes_a_resource() -> void:
	var reserve_givers: int = 0
	for operation: OperationData in (load(OperationRegistry.PATH) as OperationRegistry).operations:
		var changes: int = 0
		for outcome: OutcomeData in operation.outcomes:
			changes += absi(outcome.money) + absi(outcome.blood_reserve) + absi(outcome.notoriety)
			if outcome.blood_reserve > 0 and not operation.is_playable():
				reserve_givers += 1
		assert_int(changes).override_failure_message("%s changes nothing" % operation.id).is_greater(0)
	assert_int(reserve_givers).is_greater_equal(1)


func test_the_map_room_is_the_one_facility() -> void:
	var facility := (load(FacilityRegistry.PATH) as FacilityRegistry).find(&"facility_map_room")
	assert_object(facility).is_not_null()
	assert_str(facility.display_name).is_equal("Map room")
	assert_int(facility.cost).is_equal(40)
	assert_int(facility.intel_bonus).is_equal(1)


func test_the_lint_reports_every_planted_problem() -> void:
	var text := "\n".join(_broken_lint().check_all())
	for expected: String in [
		"operation registry: 'op_x_twice' is listed more than once",
		"operation registry: 'x_no_prefix' must start with op_",
		"facility registry: 'facility_x' is listed more than once",
		"facility registry: 'x_room' must start with facility_",
		"operation 'op_x_twice': needs a title and a briefing",
		"operation 'op_x_twice': has no objective",
		"operation 'op_x_twice': location 'loc_x_missing' is not registered",
		"operation 'op_x_twice': a playable operation needs success conditions",
		"operation 'op_x_twice': a playable operation uses no difficulty (it is 3)",
		"operation 'op_x_twice': unknown start consequence 'csq_x_missing'",
		"operation 'op_x_twice': outcome 'won' is not a result",
		"operation 'op_x_twice': outcome 'failure' is listed more than once",
		"operation 'op_x_twice': outcome 'partial' can never be reached",
		"operation 'op_x_twice': outcome 'failure' has no report text",
		"operation 'op_x_twice': outcome 'failure' has unknown consequence 'csq_x_missing'",
		"operation 'op_x_twice': no outcome for 'success', which it can reach",
		"operation 'op_x_twice' requirements: condition on unregistered flag 'flag_x_missing'",
		"operation 'op_x_twice' failure_conditions: 'done' is not a quest status",
		"operation 'x_no_prefix': an assignment has no location (it names 'loc_demo_street')",
		"operation 'x_no_prefix': an assignment needs a difficulty above 0",
		"operation 'x_no_prefix': an assignment has no playable conditions or start consequence",
		"operation 'x_no_prefix' success_conditions: condition on unknown item 'item_x_missing'",
		"operation 'x_no_prefix': no outcome for 'partial', which it can reach",
		"facility 'facility_x': needs a display name and a description",
		"facility 'facility_x': its cost must be above 0",
		"facility 'facility_x': its intel bonus must not be negative",
	]:
		assert_str(text).contains(expected)


func test_the_lint_accepts_well_formed_content() -> void:
	var lint := _broken_lint()
	var good := _operation(&"op_x_ok", OperationData.Template.ASSIGNMENT, [OperationResult.SUCCESS,
			OperationResult.PARTIAL, OperationResult.FAILURE])
	good.difficulty = 2
	lint.operations.operations = [good]
	var facility := FacilityData.new()
	facility.id = &"facility_x_ok"
	facility.display_name = "X"
	facility.description = "X."
	facility.cost = 5
	lint.facilities.facilities = [facility]
	var problems := lint.check_all()
	assert_array(Array(problems)).override_failure_message("\n".join(problems)).is_empty()


func _real_lint() -> Lint:
	var quest_lint := QuestLint.new(load(QuestRegistry.PATH) as QuestRegistry, load(ItemRegistry.PATH) as ItemRegistry,
			load(ConsequenceRegistry.PATH) as ConsequenceRegistry)
	quest_lint.flags = load(IdRegistry.FLAGS_PATH) as IdRegistry
	quest_lint.choice_tags = load(IdRegistry.CHOICE_TAGS_PATH) as IdRegistry
	quest_lint.characters = load(CharacterRegistry.PATH) as CharacterRegistry
	return Lint.new(load(OperationRegistry.PATH) as OperationRegistry, load(FacilityRegistry.PATH) as FacilityRegistry,
			quest_lint, load(LOCATION_REGISTRY) as LocationRegistry)


## Report text names whoever went only through DawnReport.WHO (M10 closure fix): an assignment that names
## "your contacts" outright, or a playable operation (no one is assigned) that uses WHO, is reported.
func test_report_text_names_the_assignee_only_through_the_placeholder() -> void:
	var lint := _real_lint()
	var playable := _operation(&"op_x_playable", OperationData.Template.INFILTRATION,
			[OperationResult.SUCCESS, OperationResult.FAILURE])
	playable.location_id = &"loc_demo_street"
	playable.success_conditions = [_condition(ConditionData.Type.FLAG_SET, &"flag_demo_seal_found")]
	playable.outcomes[0].report_text = "{who} did it."
	var named := _operation(&"op_x_named", OperationData.Template.ASSIGNMENT,
			[OperationResult.SUCCESS, OperationResult.PARTIAL, OperationResult.FAILURE])
	named.difficulty = 2
	named.outcomes[1].report_text = "Your contacts did some of it."
	var placeholder := _operation(&"op_x_placeholder", OperationData.Template.ASSIGNMENT,
			[OperationResult.SUCCESS, OperationResult.PARTIAL, OperationResult.FAILURE])
	placeholder.difficulty = 2
	placeholder.outcomes[0].report_text = "{who} did it."
	lint.operations = OperationRegistry.new()
	lint.operations.operations = [playable, named, placeholder]
	var problems := lint.check_all()
	var joined := "\n".join(problems)
	assert_str(joined).contains("operation 'op_x_playable': outcome 'success' names {who}, but no one is assigned")
	assert_str(joined).contains("operation 'op_x_named': outcome 'partial' names your contacts; use {who}")
	assert_str(joined).not_contains("op_x_placeholder")


## One of each problem, in registries built here (the real flag, item, quest and location registries).
func _broken_lint() -> Lint:
	var lint := _real_lint()
	# A playable: no title, objective or success; unregistered location; a difficulty; unknown consequences;
	# an invalid, a repeated, an unreachable and a textless outcome; bad conditions.
	var twice := _operation(&"op_x_twice", OperationData.Template.INFILTRATION, [&"won", OperationResult.FAILURE,
			OperationResult.FAILURE, OperationResult.PARTIAL])
	twice.title = ""
	twice.objective = &""
	twice.location_id = &"loc_x_missing"
	twice.difficulty = 3
	twice.start_consequence = &"csq_x_missing"
	twice.outcomes[1].report_text = ""
	twice.outcomes[1].consequence = &"csq_x_missing"
	twice.requirements = [_condition(ConditionData.Type.FLAG_SET, &"flag_x_missing")]
	twice.failure_conditions = [_condition(ConditionData.Type.QUEST_STATUS_IN, &"quest_demo_broken_seal", [&"done"])]
	# An assignment with a location, no difficulty, playable conditions and a missing partial outcome.
	var unprefixed := _operation(&"x_no_prefix", OperationData.Template.ASSIGNMENT, [OperationResult.SUCCESS,
			OperationResult.FAILURE])
	unprefixed.location_id = &"loc_demo_street"
	unprefixed.difficulty = 0
	unprefixed.success_conditions = [_condition(ConditionData.Type.ITEM_HELD, &"item_x_missing")]
	lint.operations = OperationRegistry.new()
	lint.operations.operations = [twice, _operation(&"op_x_twice", OperationData.Template.MEETING, []), unprefixed]
	var bare := FacilityData.new()
	bare.id = &"facility_x"
	bare.cost = 0
	bare.intel_bonus = -1
	var unprefixed_room := FacilityData.new()
	unprefixed_room.id = &"x_room"
	unprefixed_room.display_name = "X"
	unprefixed_room.description = "X."
	lint.facilities = FacilityRegistry.new()
	lint.facilities.facilities = [bare, bare, unprefixed_room]
	return lint


static func _operation(id: StringName, template: OperationData.Template, results: Array[StringName]) -> OperationData:
	var operation := OperationData.new()
	operation.id = id
	operation.title = "X"
	operation.briefing = "X."
	operation.objective = &"x"
	operation.template = template
	for result: StringName in results:
		var outcome := OutcomeData.new()
		outcome.result = result
		outcome.report_text = "X."
		operation.outcomes.append(outcome)
	return operation


static func _condition(type: ConditionData.Type, subject: StringName, values: Array[StringName] = []) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = type
	condition.subject = subject
	condition.values = values
	return condition
