extends GdUnitTestSuite
## Quest path tests with the fixture quests (M7 plan D2, "Done when" 3–5; TDD §8.4.5): both approaches
## through to the shared convergence objective, a switch of approach midway, and failure followed by an
## authored recovery. They assert on the QuestBook only: applying the queued consequences is GameState's
## job (A2's integration tests), so the "recovery" here is the caller starting the follow-up quest that
## the queued on_fail would start.

const F := preload("res://tests/m7/fixtures/quest_fixtures.gd")


## Plays MAIN through `approach_id`, recording `outcome_id`, in the order a player would: start, choose,
## do the approach's objective, the common objective, then converge.
static func _play(approach_id: StringName, approach_objective: StringName, outcome_id: StringName,
		flags: Array[StringName]) -> QuestBook:
	var book := F.book()
	var view := F.view(flags)
	book.start(F.MAIN, view)
	book.record_approach(F.MAIN, approach_id)
	book.complete_objective(F.MAIN, approach_objective)
	book.complete_objective(F.MAIN, F.COMMON)
	book.record_outcome(F.MAIN, outcome_id)
	book.complete_objective(F.MAIN, F.CONVERGE)
	return book


func test_each_approach_reaches_the_convergence_objective() -> void:
	# [approach, its objective, outcome, flags, the approach's consequence]
	var paths: Array = [
		[F.TALK, F.OBJ_TALK, F.SPARED, [] as Array[StringName], F.CSQ_TALK],
		[F.SNEAK, F.OBJ_SNEAK, F.EXPOSED, [F.FLAG_SNEAK_OK] as Array[StringName], F.CSQ_SNEAK],
	]
	for path: Array in paths:
		var name := String(path[0])
		var quest := F.registry().find(F.MAIN)
		var open: Array[StringName] = []
		for approach: ApproachData in QuestRules.available_approaches(quest, F.view(path[3])):
			open.append(approach.id)
		assert_bool(path[0] in open).override_failure_message("%s: not available" % name).is_true()

		var book := _play(path[0], path[1], path[2], path[3])
		assert_str(String(book.status(F.MAIN))).override_failure_message(name).is_equal("completed")
		assert_bool(book.is_objective_done(F.MAIN, F.CONVERGE)).override_failure_message(name).is_true()
		assert_str(String(book.approach(F.MAIN))).override_failure_message(name).is_equal(name)
		assert_str(String(book.outcome(F.MAIN))).override_failure_message(name).is_equal(String(path[2]))
		assert_array(book.take_pending_consequences()).override_failure_message(name).is_equal([
			{"id": path[4], "source": &"quest_test_main/approach"},
			{"id": F.CSQ_DONE, "source": &"quest_test_main/completed"},
		] as Array[Dictionary])


func test_the_two_approaches_converge_but_leave_different_state() -> void:
	var talk := _play(F.TALK, F.OBJ_TALK, F.SPARED, [])
	var sneak := _play(F.SNEAK, F.OBJ_SNEAK, F.EXPOSED, [F.FLAG_SNEAK_OK])
	assert_dict(talk.to_dict()).is_equal({"quest_test_main": {"status": "completed",
			"objectives": ["obj_test_common", "obj_test_converge", "obj_test_talk"], "approach": "talk",
			"outcome": "spared"}})
	assert_dict(sneak.to_dict()).is_equal({"quest_test_main": {"status": "completed",
			"objectives": ["obj_test_common", "obj_test_converge", "obj_test_sneak"], "approach": "sneak",
			"outcome": "exposed"}})
	assert_str(String(talk.take_pending_consequences()[0]["id"])) \
			.is_not_equal(String(sneak.take_pending_consequences()[0]["id"]))


func test_the_same_path_twice_gives_the_same_state() -> void:
	var first := _play(F.SNEAK, F.OBJ_SNEAK, F.EXPOSED, [F.FLAG_SNEAK_OK])
	var second := _play(F.SNEAK, F.OBJ_SNEAK, F.EXPOSED, [F.FLAG_SNEAK_OK])
	assert_str(JSON.stringify(second.to_dict(), "", false)).is_equal(JSON.stringify(first.to_dict(), "", false))
	assert_array(second.take_pending_consequences()).is_equal(first.take_pending_consequences())


func test_switching_approach_midway_applies_only_the_final_one() -> void:
	var book := F.book()
	book.start(F.MAIN, F.view())
	book.record_approach(F.MAIN, F.TALK)
	book.complete_objective(F.MAIN, F.COMMON)
	book.complete_objective(F.MAIN, F.CONVERGE)
	assert_str(String(book.status(F.MAIN))).is_equal("active")
	book.record_approach(F.MAIN, F.SNEAK)
	book.complete_objective(F.MAIN, F.OBJ_SNEAK)
	assert_str(String(book.status(F.MAIN))).is_equal("completed")
	assert_bool(book.is_objective_done(F.MAIN, F.OBJ_TALK)).is_false()
	assert_array(book.take_pending_consequences()).is_equal([
		{"id": F.CSQ_SNEAK, "source": &"quest_test_main/approach"},
		{"id": F.CSQ_DONE, "source": &"quest_test_main/completed"},
	] as Array[Dictionary])


func test_failure_by_condition_then_recovery_through_a_follow_up() -> void:
	var book := F.book()
	book.start(F.MAIN, F.view())
	book.record_approach(F.MAIN, F.TALK)
	book.complete_objective(F.MAIN, F.OBJ_TALK)
	book.check_fail_conditions(F.view())
	assert_str(String(book.status(F.MAIN))).is_equal("active")

	book.check_fail_conditions(F.view([F.FLAG_DOOMED]))
	assert_str(String(book.status(F.MAIN))).is_equal("failed")
	var pending := book.take_pending_consequences()
	assert_array(pending).is_equal([{"id": F.CSQ_FAILED, "source": &"quest_test_main/failed"}] as Array[Dictionary])
	# The failed quest is final: the rest of the path is refused.
	await assert_error(func() -> void: book.complete_objective(F.MAIN, F.COMMON)) \
			.is_push_error("QuestBook.complete_objective(quest_test_main): the quest is failed, not active; nothing changed.")
	book.check_fail_conditions(F.view([F.FLAG_DOOMED]))
	assert_array(book.take_pending_consequences()).is_empty()

	# The recovery: content's on_fail starts the follow-up; here the caller does it, as GameState would.
	assert_str(String(pending[0]["id"])).is_equal(String(F.CSQ_FAILED))
	book.start(F.FOLLOWUP, F.view([F.FLAG_DOOMED]))
	assert_str(String(book.status(F.FOLLOWUP))).is_equal("active")
	book.complete_objective(F.FOLLOWUP, F.OBJ_FOLLOWUP)
	assert_str(String(book.status(F.FOLLOWUP))).is_equal("completed")
	assert_array(book.take_pending_consequences()).is_equal(
			[{"id": F.CSQ_FOLLOWUP_DONE, "source": &"quest_test_followup/completed"}] as Array[Dictionary])
	# The failed quest keeps what the player did before it failed, and survives a save.
	var reloaded := F.book()
	reloaded.load_dict(JSON.parse_string(JSON.stringify(book.to_dict())))
	assert_dict(reloaded.to_dict()).is_equal({
		"quest_test_main": {"status": "failed", "objectives": ["obj_test_talk"], "approach": "talk", "outcome": ""},
		"quest_test_followup": {"status": "completed", "objectives": ["obj_test_followup"], "approach": "",
				"outcome": ""},
	})


func test_failure_by_effect_records_an_outcome_afterwards() -> void:
	var book := F.book()
	book.start(F.MAIN, F.view())
	book.fail(F.MAIN)
	book.record_outcome(F.MAIN, F.EXPOSED)
	assert_str(String(book.status(F.MAIN))).is_equal("failed")
	assert_str(String(book.outcome(F.MAIN))).is_equal("exposed")
	assert_array(book.take_pending_consequences()).is_equal(
			[{"id": F.CSQ_FAILED, "source": &"quest_test_main/failed"}] as Array[Dictionary])


func test_the_approach_recorded_at_the_end_completes_the_quest() -> void:
	var book := F.book()
	book.start(F.MAIN, F.view())
	book.complete_objective(F.MAIN, F.OBJ_TALK)
	book.complete_objective(F.MAIN, F.COMMON)
	book.complete_objective(F.MAIN, F.CONVERGE)
	assert_str(String(book.status(F.MAIN))).is_equal("active")
	assert_array(book.take_pending_consequences()).is_empty()
	book.record_approach(F.MAIN, F.TALK)
	assert_str(String(book.status(F.MAIN))).is_equal("completed")
	assert_array(book.take_pending_consequences()).is_equal([
		{"id": F.CSQ_TALK, "source": &"quest_test_main/approach"},
		{"id": F.CSQ_DONE, "source": &"quest_test_main/completed"},
	] as Array[Dictionary])


func test_rules_need_an_approach_only_when_the_quest_declares_some() -> void:
	var registry := F.registry()
	var progress := QuestProgress.new()
	progress.status = QuestStatus.ACTIVE
	for id: StringName in [F.COMMON, F.CONVERGE, F.OBJ_TALK, F.OBJ_FOLLOWUP]:
		progress.objectives[id] = true
	assert_bool(QuestRules.declares_approaches(registry.find(F.MAIN))).is_true()
	assert_bool(QuestRules.declares_approaches(registry.find(F.FOLLOWUP))).is_false()
	assert_bool(QuestRules.is_complete(registry.find(F.MAIN), progress)).is_false()
	assert_bool(QuestRules.is_complete(registry.find(F.FOLLOWUP), progress)).is_true()
	progress.approach = F.TALK
	assert_bool(QuestRules.is_complete(registry.find(F.MAIN), progress)).is_true()
