extends GdUnitTestSuite
## The M9 demo operations behave as designed (plan D15): their consequences through the real GameState and
## Quests, and their authored conditions through OperationResolver against world views.
## - csq_demo_start_broken_seal starts the M7 quest; applied to a quest already started, it changes nothing
##   and reports nothing (QuestBook.start: starting a started quest is a silent no-op, M7).
## - csq_demo_guard_taken_down sets the operation's flag and M8's feeding flag, and records no choice.
## - op_demo_broken_seal: completed → success, failed → failure, a clue held → partial, nothing → failure;
##   on the board while the quest is inactive or active only. op_demo_quiet_guard: the flag → success.
## - M9's three assignments, with the demo assignee (NightCycle.DEMO_ASSIGNEE_RATING, steady): success, partial,
##   failure without the Map room, one step better with it.

const QUEST := &"quest_demo_broken_seal"
const GUARD_FLAG := &"flag_demo_guard_taken_down"
const FED_FLAG := &"flag_demo_fed_on_enemy"
const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
## M9's three assignments, in board order (M11 adds more; their content is tests/m11/content_demo_politics_test.gd).
const M9_ASSIGNMENTS: Array[StringName] = [&"op_demo_watch_quay", &"op_demo_restock_reserve", &"op_demo_copy_ledger"]

var _operations: OperationRegistry
var _game_state_changes: int = 0
var _quest_changes: int = 0


func before() -> void:
	_operations = load(OperationRegistry.PATH) as OperationRegistry


func before_test() -> void:
	GameState.reset()
	_game_state_changes = 0
	_quest_changes = 0
	GameState.changed.connect(_on_game_state_changed)
	Quests.changed.connect(_on_quests_changed)


func after_test() -> void:
	GameState.changed.disconnect(_on_game_state_changed)
	Quests.changed.disconnect(_on_quests_changed)
	GameState.reset()


func test_the_start_consequence_starts_the_quest() -> void:
	var seal := _operations.find(&"op_demo_broken_seal")
	assert_bool(GameState.apply_consequence(seal.start_consequence, &"test")).is_true()
	assert_str(String(Quests.book().status(QUEST))).is_equal(String(QuestStatus.ACTIVE))
	assert_int(_quest_changes).is_equal(1)


func test_starting_the_quest_again_changes_nothing_and_reports_nothing() -> void:
	var seal := _operations.find(&"op_demo_broken_seal")
	GameState.apply_consequence(seal.start_consequence, &"test")
	var book := Quests.book()
	book.complete_objective(QUEST, &"obj_demo_witness")
	var saved: Dictionary = book.to_dict()
	var revision: int = book.get_revision()
	_quest_changes = 0
	_game_state_changes = 0
	await assert_error(func() -> void: GameState.apply_consequence(seal.start_consequence, &"test")).is_success()
	assert_int(book.get_revision()).is_equal(revision)
	assert_dict(book.to_dict()).is_equal(saved)
	assert_int(_quest_changes).is_equal(0)
	assert_int(_game_state_changes).is_equal(0)


func test_the_guard_consequence_sets_both_flags_and_records_no_choice() -> void:
	assert_bool(GameState.apply_consequence(&"csq_demo_guard_taken_down", &"test")).is_true()
	assert_bool(GameState.has_flag(GUARD_FLAG)).is_true()
	assert_bool(GameState.has_flag(FED_FLAG)).is_true()
	assert_array(GameState.get_choices()).is_empty()
	var flags := load(IdRegistry.FLAGS_PATH) as IdRegistry
	assert_bool(flags.has(GUARD_FLAG)).is_true()


func test_the_seal_operation_resolves_from_the_quest_and_the_clues() -> void:
	var seal := _operations.find(&"op_demo_broken_seal")
	assert_str(String(_result(seal, _view([], {QUEST: QuestStatus.COMPLETED})))).is_equal("success")
	assert_str(String(_result(seal, _view([&"item_demo_notebook"], {QUEST: QuestStatus.FAILED})))).is_equal("failure")
	assert_str(String(_result(seal, _view([&"item_demo_torn_page"], {QUEST: QuestStatus.ACTIVE})))).is_equal("partial")
	assert_str(String(_result(seal, _view([&"item_demo_notebook"], {QUEST: QuestStatus.ACTIVE})))).is_equal("partial")
	assert_str(String(_result(seal, _view([&"item_demo_letter"], {QUEST: QuestStatus.ACTIVE})))).is_equal("failure")
	for status: StringName in QuestStatus.ALL:
		var on_board: bool = ConditionEvaluator.all_met(seal.requirements, _view([], {QUEST: status}))
		assert_bool(on_board).override_failure_message("on the board while %s" % status) \
				.is_equal(status in [QuestStatus.INACTIVE, QuestStatus.ACTIVE])


func test_the_guard_operation_succeeds_on_its_flag_and_then_leaves_the_board() -> void:
	var guard := _operations.find(&"op_demo_quiet_guard")
	var down := WorldView.of([GUARD_FLAG], {}, [])
	var not_down := WorldView.of([FED_FLAG], {}, [])
	assert_str(String(_result(guard, down))).is_equal("success")
	assert_str(String(_result(guard, not_down))).is_equal("failure")
	assert_bool(ConditionEvaluator.all_met(guard.requirements, not_down)).is_true()
	assert_bool(ConditionEvaluator.all_met(guard.requirements, down)).is_false()


func test_the_assignments_reach_every_result_and_the_map_room_lifts_each_a_step() -> void:
	var intel: int = (load(FacilityRegistry.PATH) as FacilityRegistry).find(&"facility_map_room").intel_bonus
	var without: Array[StringName] = []
	var with_map_room: Array[StringName] = []
	for operation: OperationData in _operations.operations:
		if not operation.id in M9_ASSIGNMENTS:
			continue
		without.append(OperationResolver.resolve_assignment(operation.difficulty,
				NightCycleScript.DEMO_ASSIGNEE_RATING, OperationResolver.BAND_STEADY, 0))
		with_map_room.append(OperationResolver.resolve_assignment(operation.difficulty,
				NightCycleScript.DEMO_ASSIGNEE_RATING, OperationResolver.BAND_STEADY, intel))
	assert_array(without).is_equal([OperationResult.SUCCESS, OperationResult.PARTIAL, OperationResult.FAILURE])
	assert_array(with_map_room).is_equal([OperationResult.SUCCESS, OperationResult.SUCCESS, OperationResult.PARTIAL])


# --- Helpers --------------------------------------------------------------------------------------------

static func _result(operation: OperationData, view: WorldView) -> StringName:
	return OperationResolver.resolve_playable(ConditionEvaluator.all_met(operation.success_conditions, view),
			ConditionEvaluator.any_met(operation.failure_conditions, view),
			ConditionEvaluator.any_met(operation.progress_conditions, view))


static func _view(items: Array[StringName], statuses: Dictionary) -> WorldView:
	var quests: Dictionary = {}
	for id: StringName in statuses:
		quests[id] = {WorldView.QUEST_STATUS: statuses[id]}
	return WorldView.of([], {}, [], items, quests)


func _on_game_state_changed() -> void:
	_game_state_changes += 1


func _on_quests_changed() -> void:
	_quest_changes += 1
