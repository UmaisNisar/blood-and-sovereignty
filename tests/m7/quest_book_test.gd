extends GdUnitTestSuite
## QuestBook rule tables (M7 plan D2; TDD §8.4.5): start, objectives, completion, approaches, outcomes and
## failure, each with cases the rule allows and cases it refuses. A refused case must report exactly the
## expected warning or error and change nothing (neither the revision nor the save section); an allowed
## case must report nothing. Pending consequences and the revision are checked here too.
##
## Every case gets a fresh book over the fixture quests (tests/m7/fixtures/quest_fixtures.gd), so no case
## depends on another, and nothing here touches the Quests or GameState autoloads.

const F := preload("res://tests/m7/fixtures/quest_fixtures.gd")
const NOPE := &"quest_test_nope"


static func _noop(_book: QuestBook) -> void:
	pass


static func _start_main(book: QuestBook) -> void:
	book.start(F.MAIN, F.view())


## MAIN completed through TALK.
static func _complete_main(book: QuestBook) -> void:
	book.start(F.MAIN, F.view())
	book.record_approach(F.MAIN, F.TALK)
	book.complete_objective(F.MAIN, F.OBJ_TALK)
	book.complete_objective(F.MAIN, F.COMMON)
	book.complete_objective(F.MAIN, F.CONVERGE)


## MAIN with every objective of both approaches done and no approach recorded: complete but for the approach.
static func _main_done_but_no_approach(book: QuestBook) -> void:
	book.start(F.MAIN, F.view())
	book.complete_objective(F.MAIN, F.OBJ_TALK)
	book.complete_objective(F.MAIN, F.OBJ_SNEAK)
	book.complete_objective(F.MAIN, F.COMMON)
	book.complete_objective(F.MAIN, F.CONVERGE)


static func _complete_main_by_recording_sneak_last(book: QuestBook) -> void:
	_main_done_but_no_approach(book)
	book.record_approach(F.MAIN, F.SNEAK)


static func _complete_followup(book: QuestBook) -> void:
	book.start(F.FOLLOWUP, F.view())
	book.complete_objective(F.FOLLOWUP, F.OBJ_FOLLOWUP)


static func _fail_main(book: QuestBook) -> void:
	book.start(F.MAIN, F.view())
	book.fail(F.MAIN)


static func _doom_main(book: QuestBook) -> void:
	book.start(F.MAIN, F.view())
	book.check_fail_conditions(F.view([F.FLAG_DOOMED]))


static func _complete_gated(book: QuestBook) -> void:
	book.start(F.GATED, F.view([F.FLAG_GATE]))
	book.complete_objective(F.GATED, F.OBJ_GATED)


static func _fail_main_then_complete_followup(book: QuestBook) -> void:
	_fail_main(book)
	book.start(F.FOLLOWUP, F.view())
	book.complete_objective(F.FOLLOWUP, F.OBJ_FOLLOWUP)


## A setup: start MAIN, then each [method, value] on MAIN, for example ["complete_objective", F.COMMON].
static func _main_then(steps: Array) -> Callable:
	return func(book: QuestBook) -> void:
		book.start(F.MAIN, F.view())
		for step: Array in steps:
			book.call(StringName(step[0]), F.MAIN, step[1])


## Runs `action`, expecting a push_error ("error") or push_warning ("warning") with `message`, or nothing
## at all ("").
func _run(action: Callable, kind: String, message: String, case_name: String) -> void:
	var check := assert_error(action).append_failure_message("case '%s'" % case_name)
	match kind:
		"error":
			await check.is_push_error(message)
		"warning":
			await check.is_push_warning(message)
		_:
			await check.is_success()


## Each case: {name, setup: Callable(QuestBook) (optional, must be silent), act: Callable(QuestBook),
## kind and message (optional: what `act` must report), quest, status, changes: bool}, and optionally
## objective + done, approach, outcome. A fresh book per case.
func _check(cases: Array[Dictionary]) -> void:
	for case: Dictionary in cases:
		var name: String = case["name"]
		var book := F.book()
		var setup: Callable = case.get("setup", _noop)
		await _run(setup.bind(book), "", "", name + " (setup)")
		var revision := book.get_revision()
		var before := book.to_dict()
		var act: Callable = case["act"]
		await _run(act.bind(book), case.get("kind", ""), case.get("message", ""), name)
		var quest: StringName = case["quest"]
		assert_str(String(book.status(quest))).override_failure_message("case '%s': status %s, expected %s"
				% [name, book.status(quest), case["status"]]).is_equal(String(case["status"]))
		var changes: bool = case["changes"]
		assert_bool(book.get_revision() != revision) \
				.override_failure_message("case '%s': the revision moved: expected %s" % [name, changes]) \
				.is_equal(changes)
		assert_bool(book.to_dict() != before) \
				.override_failure_message("case '%s': the state changed: expected %s" % [name, changes]) \
				.is_equal(changes)
		if case.has("objective"):
			assert_bool(book.is_objective_done(quest, case["objective"])) \
					.override_failure_message("case '%s': objective done, expected %s" % [name, case["done"]]) \
					.is_equal(case["done"] as bool)
		if case.has("approach"):
			assert_str(String(book.approach(quest))).override_failure_message("case '%s': approach" % name) \
					.is_equal(String(case["approach"]))
		if case.has("outcome"):
			assert_str(String(book.outcome(quest))).override_failure_message("case '%s': outcome" % name) \
					.is_equal(String(case["outcome"]))


func test_start() -> void:
	await _check([
		{"name": "no start conditions", "act": func(b: QuestBook) -> void: b.start(F.MAIN, F.view()),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true},
		{"name": "start conditions hold", "act": func(b: QuestBook) -> void: b.start(F.GATED, F.view([F.FLAG_GATE])),
				"quest": F.GATED, "status": QuestStatus.ACTIVE, "changes": true},
		{"name": "start conditions don't hold", "act": func(b: QuestBook) -> void: b.start(F.GATED, F.view()),
				"kind": "warning",
				"message": "QuestBook.start(quest_test_gated): its start conditions don't hold; nothing changed.",
				"quest": F.GATED, "status": QuestStatus.INACTIVE, "changes": false},
		# Already started: a silent no-op (lead decision, M7), so `_check` asserts no warning or error at all.
		{"name": "already active, silently", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.start(F.MAIN, F.view()),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false},
		{"name": "already active, start conditions no longer hold, silently",
				"setup": func(b: QuestBook) -> void: b.start(F.GATED, F.view([F.FLAG_GATE])),
				"act": func(b: QuestBook) -> void: b.start(F.GATED, F.view()),
				"quest": F.GATED, "status": QuestStatus.ACTIVE, "changes": false},
		{"name": "completed is final, silently", "setup": _complete_main,
				"act": func(b: QuestBook) -> void: b.start(F.MAIN, F.view()),
				"quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": false},
		{"name": "failed is final, silently", "setup": _fail_main,
				"act": func(b: QuestBook) -> void: b.start(F.MAIN, F.view()),
				"quest": F.MAIN, "status": QuestStatus.FAILED, "changes": false},
		{"name": "unknown quest", "act": func(b: QuestBook) -> void: b.start(NOPE, F.view()), "kind": "error",
				"message": "QuestBook.start(): unknown quest 'quest_test_nope'; nothing changed.",
				"quest": NOPE, "status": QuestStatus.INACTIVE, "changes": false},
		{"name": "no view", "act": func(b: QuestBook) -> void: b.start(F.MAIN, null), "kind": "error",
				"message": "QuestBook.start(quest_test_main): no world view; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.INACTIVE, "changes": false},
	])


func test_complete_objective() -> void:
	await _check([
		{"name": "objective of an active quest", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.complete_objective(F.MAIN, F.COMMON),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true, "objective": F.COMMON, "done": true},
		{"name": "again changes nothing",
				"setup": _main_then([["complete_objective", F.COMMON]]),
				"act": func(b: QuestBook) -> void: b.complete_objective(F.MAIN, F.COMMON),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false, "objective": F.COMMON, "done": true},
		{"name": "unknown objective", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.complete_objective(F.MAIN, &"obj_test_nope"), "kind": "error",
				"message": "QuestBook.complete_objective(quest_test_main): unknown objective 'obj_test_nope'; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false},
		{"name": "another quest's objective", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.complete_objective(F.MAIN, F.OBJ_GATED), "kind": "error",
				"message": "QuestBook.complete_objective(quest_test_main): unknown objective 'obj_test_gated'; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false},
		{"name": "inactive quest", "act": func(b: QuestBook) -> void: b.complete_objective(F.MAIN, F.COMMON),
				"kind": "error",
				"message": "QuestBook.complete_objective(quest_test_main): the quest is inactive, not active; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.INACTIVE, "changes": false, "objective": F.COMMON, "done": false},
		{"name": "failed quest", "setup": _fail_main,
				"act": func(b: QuestBook) -> void: b.complete_objective(F.MAIN, F.COMMON), "kind": "error",
				"message": "QuestBook.complete_objective(quest_test_main): the quest is failed, not active; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.FAILED, "changes": false, "objective": F.COMMON, "done": false},
		{"name": "completed quest", "setup": _complete_main,
				"act": func(b: QuestBook) -> void: b.complete_objective(F.MAIN, F.OBJ_SNEAK), "kind": "error",
				"message": "QuestBook.complete_objective(quest_test_main): the quest is completed, not active; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": false, "objective": F.OBJ_SNEAK, "done": false},
		{"name": "unknown quest", "act": func(b: QuestBook) -> void: b.complete_objective(NOPE, F.COMMON),
				"kind": "error", "message": "QuestBook.complete_objective(): unknown quest 'quest_test_nope'; nothing changed.",
				"quest": NOPE, "status": QuestStatus.INACTIVE, "changes": false},
	])


func test_completion() -> void:
	var convergence := func(b: QuestBook) -> void: b.complete_objective(F.MAIN, F.CONVERGE)
	await _check([
		{"name": "held without an approach: common objectives done",
				"setup": _main_then([["complete_objective", F.COMMON]]),
				"act": convergence, "quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true},
		{"name": "held without an approach: every objective done",
				"setup": _main_then([["complete_objective", F.OBJ_TALK], ["complete_objective", F.OBJ_SNEAK],
						["complete_objective", F.COMMON]]),
				"act": convergence, "quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true},
		{"name": "recording the approach last completes it", "setup": _main_done_but_no_approach,
				"act": func(b: QuestBook) -> void: b.record_approach(F.MAIN, F.TALK),
				"quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": true, "approach": F.TALK},
		{"name": "recording an approach whose objective isn't done doesn't complete it",
				"setup": _main_then([["complete_objective", F.COMMON], ["complete_objective", F.CONVERGE]]),
				"act": func(b: QuestBook) -> void: b.record_approach(F.MAIN, F.TALK),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true, "approach": F.TALK},
		{"name": "switching to an approach whose objective is done completes it",
				"setup": _main_then([["record_approach", F.TALK], ["complete_objective", F.COMMON],
						["complete_objective", F.OBJ_SNEAK], ["complete_objective", F.CONVERGE]]),
				"act": func(b: QuestBook) -> void: b.record_approach(F.MAIN, F.SNEAK),
				"quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": true, "approach": F.SNEAK},
		{"name": "the convergence objective alone isn't enough",
				"setup": _main_then([["record_approach", F.TALK]]), "act": convergence,
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true},
		{"name": "the recorded approach's objective is required",
				"setup": _main_then([["record_approach", F.TALK], ["complete_objective", F.COMMON]]),
				"act": convergence, "quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true},
		{"name": "the recorded approach's objective done",
				"setup": _main_then([["record_approach", F.TALK], ["complete_objective", F.COMMON],
						["complete_objective", F.OBJ_TALK]]),
				"act": convergence, "quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": true},
		{"name": "another approach's objective doesn't count",
				"setup": _main_then([["record_approach", F.TALK], ["complete_objective", F.COMMON],
						["complete_objective", F.OBJ_SNEAK]]),
				"act": convergence, "quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true},
		{"name": "the approach's objective may come last",
				"setup": _main_then([["record_approach", F.SNEAK], ["complete_objective", F.COMMON],
						["complete_objective", F.CONVERGE]]),
				"act": func(b: QuestBook) -> void: b.complete_objective(F.MAIN, F.OBJ_SNEAK),
				"quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": true},
		{"name": "an optional objective never blocks",
				"setup": _main_then([["record_approach", F.TALK], ["complete_objective", F.OBJ_TALK],
						["complete_objective", F.COMMON]]),
				"act": convergence, "quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": true,
				"objective": F.OPTIONAL, "done": false},
		{"name": "an optional objective completes nothing", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.complete_objective(F.MAIN, F.OPTIONAL),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true, "objective": F.OPTIONAL, "done": true},
		{"name": "no approaches: completes on its last objective",
				"setup": func(b: QuestBook) -> void: b.start(F.FOLLOWUP, F.view()),
				"act": func(b: QuestBook) -> void: b.complete_objective(F.FOLLOWUP, F.OBJ_FOLLOWUP),
				"quest": F.FOLLOWUP, "status": QuestStatus.COMPLETED, "changes": true, "approach": &""},
		{"name": "no approaches: a gated quest completes the same way",
				"setup": func(b: QuestBook) -> void: b.start(F.GATED, F.view([F.FLAG_GATE])),
				"act": func(b: QuestBook) -> void: b.complete_objective(F.GATED, F.OBJ_GATED),
				"quest": F.GATED, "status": QuestStatus.COMPLETED, "changes": true, "approach": &""},
	])


func test_record_approach() -> void:
	await _check([
		{"name": "declared approach while active", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.record_approach(F.MAIN, F.TALK),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true, "approach": F.TALK},
		{"name": "switching approach",
				"setup": _main_then([["record_approach", F.TALK]]),
				"act": func(b: QuestBook) -> void: b.record_approach(F.MAIN, F.SNEAK),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true, "approach": F.SNEAK},
		{"name": "the same approach again",
				"setup": _main_then([["record_approach", F.TALK]]),
				"act": func(b: QuestBook) -> void: b.record_approach(F.MAIN, F.TALK),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false, "approach": F.TALK},
		{"name": "undeclared approach", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.record_approach(F.MAIN, &"fight"), "kind": "error",
				"message": "QuestBook.record_approach(quest_test_main): unknown approach 'fight'; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false, "approach": &""},
		{"name": "inactive quest", "act": func(b: QuestBook) -> void: b.record_approach(F.MAIN, F.TALK),
				"kind": "error",
				"message": "QuestBook.record_approach(quest_test_main): the quest is inactive, not active; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.INACTIVE, "changes": false, "approach": &""},
		{"name": "completed quest", "setup": _complete_main,
				"act": func(b: QuestBook) -> void: b.record_approach(F.MAIN, F.SNEAK), "kind": "error",
				"message": "QuestBook.record_approach(quest_test_main): the quest is completed, not active; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": false, "approach": F.TALK},
		{"name": "unknown quest", "act": func(b: QuestBook) -> void: b.record_approach(NOPE, F.TALK),
				"kind": "error", "message": "QuestBook.record_approach(): unknown quest 'quest_test_nope'; nothing changed.",
				"quest": NOPE, "status": QuestStatus.INACTIVE, "changes": false},
	])


func test_record_outcome() -> void:
	await _check([
		{"name": "declared outcome while active", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.record_outcome(F.MAIN, F.SPARED),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true, "outcome": F.SPARED},
		{"name": "replacing the outcome",
				"setup": _main_then([["record_outcome", F.SPARED]]),
				"act": func(b: QuestBook) -> void: b.record_outcome(F.MAIN, F.EXPOSED),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": true, "outcome": F.EXPOSED},
		{"name": "the same outcome again",
				"setup": _main_then([["record_outcome", F.SPARED]]),
				"act": func(b: QuestBook) -> void: b.record_outcome(F.MAIN, F.SPARED),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false, "outcome": F.SPARED},
		{"name": "after completion", "setup": _complete_main,
				"act": func(b: QuestBook) -> void: b.record_outcome(F.MAIN, F.SPARED),
				"quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": true, "outcome": F.SPARED},
		{"name": "after failure", "setup": _fail_main,
				"act": func(b: QuestBook) -> void: b.record_outcome(F.MAIN, F.EXPOSED),
				"quest": F.MAIN, "status": QuestStatus.FAILED, "changes": true, "outcome": F.EXPOSED},
		{"name": "undeclared outcome", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.record_outcome(F.MAIN, &"forgiven"), "kind": "error",
				"message": "QuestBook.record_outcome(quest_test_main): unknown outcome 'forgiven'; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false, "outcome": &""},
		{"name": "empty outcome", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.record_outcome(F.MAIN, &""), "kind": "error",
				"message": "QuestBook.record_outcome(quest_test_main): unknown outcome ''; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false, "outcome": &""},
		{"name": "inactive quest", "act": func(b: QuestBook) -> void: b.record_outcome(F.MAIN, F.SPARED),
				"kind": "error", "message": "QuestBook.record_outcome(quest_test_main): the quest has not started; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.INACTIVE, "changes": false, "outcome": &""},
	])


func test_fail() -> void:
	var fail_main := func(b: QuestBook) -> void: b.fail(F.MAIN)
	await _check([
		{"name": "active quest", "setup": _start_main, "act": fail_main,
				"quest": F.MAIN, "status": QuestStatus.FAILED, "changes": true},
		{"name": "inactive quest", "act": fail_main, "kind": "error",
				"message": "QuestBook.fail(quest_test_main): the quest is inactive, not active; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.INACTIVE, "changes": false},
		{"name": "failed is final", "setup": _fail_main, "act": fail_main, "kind": "error",
				"message": "QuestBook.fail(quest_test_main): the quest is failed, not active; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.FAILED, "changes": false},
		{"name": "completed is final", "setup": _complete_main, "act": fail_main, "kind": "error",
				"message": "QuestBook.fail(quest_test_main): the quest is completed, not active; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": false},
		{"name": "unknown quest", "act": func(b: QuestBook) -> void: b.fail(NOPE), "kind": "error",
				"message": "QuestBook.fail(): unknown quest 'quest_test_nope'; nothing changed.",
				"quest": NOPE, "status": QuestStatus.INACTIVE, "changes": false},
	])


func test_check_fail_conditions() -> void:
	var doomed := func(b: QuestBook) -> void: b.check_fail_conditions(F.view([F.FLAG_DOOMED]))
	await _check([
		{"name": "a fail condition holds", "setup": _start_main, "act": doomed,
				"quest": F.MAIN, "status": QuestStatus.FAILED, "changes": true},
		{"name": "no fail condition holds", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.check_fail_conditions(F.view([F.FLAG_GATE])),
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false},
		{"name": "an inactive quest isn't failed", "act": doomed,
				"quest": F.MAIN, "status": QuestStatus.INACTIVE, "changes": false},
		{"name": "a completed quest isn't failed", "setup": _complete_main, "act": doomed,
				"quest": F.MAIN, "status": QuestStatus.COMPLETED, "changes": false},
		{"name": "a quest with no fail conditions isn't failed",
				"setup": func(b: QuestBook) -> void: b.start(F.FOLLOWUP, F.view()), "act": doomed,
				"quest": F.FOLLOWUP, "status": QuestStatus.ACTIVE, "changes": false},
		{"name": "no view", "setup": _start_main,
				"act": func(b: QuestBook) -> void: b.check_fail_conditions(null), "kind": "error",
				"message": "QuestBook.check_fail_conditions(): no world view; nothing changed.",
				"quest": F.MAIN, "status": QuestStatus.ACTIVE, "changes": false},
	])


## Each case: [name, setup Callable(QuestBook), the expected queue as [id, source] pairs].
func test_pending_consequences_order_and_sources() -> void:
	var cases: Array = [
		["completed with an approach", _main_then([["record_approach", F.TALK], ["complete_objective", F.OBJ_TALK],
				["complete_objective", F.COMMON], ["complete_objective", F.CONVERGE]]),
				[[F.CSQ_TALK, &"quest_test_main/approach"], [F.CSQ_DONE, &"quest_test_main/completed"]]],
		["only the final approach's consequence", _main_then([["record_approach", F.TALK],
				["complete_objective", F.OBJ_TALK], ["record_approach", F.SNEAK], ["complete_objective", F.OBJ_SNEAK],
				["complete_objective", F.COMMON], ["complete_objective", F.CONVERGE]]),
				[[F.CSQ_SNEAK, &"quest_test_main/approach"], [F.CSQ_DONE, &"quest_test_main/completed"]]],
		["held without an approach, nothing queued", _main_done_but_no_approach, []],
		["completed by recording the approach last", _complete_main_by_recording_sneak_last,
				[[F.CSQ_SNEAK, &"quest_test_main/approach"], [F.CSQ_DONE, &"quest_test_main/completed"]]],
		["a quest with no approaches", _complete_followup,
				[[F.CSQ_FOLLOWUP_DONE, &"quest_test_followup/completed"]]],
		["failed", _fail_main, [[F.CSQ_FAILED, &"quest_test_main/failed"]]],
		["failed by a condition", _doom_main, [[F.CSQ_FAILED, &"quest_test_main/failed"]]],
		["a quest with no consequences", _complete_gated, []],
		["oldest first across quests", _fail_main_then_complete_followup,
				[[F.CSQ_FAILED, &"quest_test_main/failed"], [F.CSQ_FOLLOWUP_DONE, &"quest_test_followup/completed"]]],
		["no completion, nothing queued", _main_then([["record_approach", F.TALK], ["complete_objective", F.OBJ_TALK],
				["complete_objective", F.COMMON]]), []],
	]
	for case: Array in cases:
		var book := F.book()
		(case[1] as Callable).call(book)
		var expected: Array[Dictionary] = []
		for pair: Array in case[2]:
			expected.append({"id": pair[0], "source": pair[1]})
		var revision := book.get_revision()
		var taken := book.take_pending_consequences()
		assert_array(taken).override_failure_message("case '%s': %s" % [case[0], taken]).is_equal(expected)
		for entry: Dictionary in taken:
			assert_bool(entry["id"] is StringName and entry["source"] is StringName) \
					.override_failure_message("case '%s': ids and sources are StringNames" % case[0]).is_true()
		assert_array(book.take_pending_consequences()).override_failure_message("case '%s': emptied" % case[0]) \
				.is_empty()
		assert_int(book.get_revision()).override_failure_message("case '%s': taking is no change" % case[0]) \
				.is_equal(revision)


func test_starting_a_started_quest_again_queues_and_signals_nothing() -> void:
	var book := F.book()
	_complete_main(book)
	book.take_pending_consequences()
	var seen: Array = []
	book.status_changed.connect(func(quest_id: StringName, new_status: StringName) -> void:
		seen.append([quest_id, new_status]))
	for i: int in 3:
		book.start(F.MAIN, F.view())
	assert_array(book.take_pending_consequences()).is_empty()
	assert_array(seen).is_empty()
	assert_str(String(book.status(F.MAIN))).is_equal("completed")


func test_quest_ids_are_in_registry_order() -> void:
	var book := F.book()
	assert_array(book.quest_ids()).is_empty()
	book.start(F.FOLLOWUP, F.view())
	book.start(F.MAIN, F.view())
	assert_array(book.quest_ids()).is_equal([F.MAIN, F.FOLLOWUP] as Array[StringName])
	book.fail(F.MAIN)
	book.complete_objective(F.FOLLOWUP, F.OBJ_FOLLOWUP)
	assert_array(book.quest_ids()).is_equal([F.MAIN, F.FOLLOWUP] as Array[StringName])


func test_revision_moves_only_on_real_changes() -> void:
	var book := F.book()
	book.clear()
	book.take_pending_consequences()
	book.status(F.MAIN)
	book.quest_ids()
	assert_int(book.get_revision()).is_equal(0)

	_fail_main(book)
	var revision := book.get_revision()
	assert_int(revision).is_greater(0)
	book.take_pending_consequences()
	assert_int(book.get_revision()).is_equal(revision)
	book.clear()
	assert_int(book.get_revision()).is_greater(revision)
	assert_str(String(book.status(F.MAIN))).is_equal("inactive")
	revision = book.get_revision()
	book.clear()
	assert_int(book.get_revision()).is_equal(revision)


func test_clear_empties_the_queue() -> void:
	var book := F.book()
	_complete_main(book)
	book.clear()
	assert_array(book.take_pending_consequences()).is_empty()
	assert_array(book.quest_ids()).is_empty()
	assert_dict(book.to_dict()).is_empty()


func test_status_changed_is_sent_for_each_rule_change() -> void:
	var book := F.book()
	var seen: Array = []
	book.status_changed.connect(func(quest_id: StringName, new_status: StringName) -> void:
		seen.append([quest_id, new_status]))
	_complete_main(book)
	book.start(F.FOLLOWUP, F.view())
	book.check_fail_conditions(F.view([F.FLAG_DOOMED]))
	book.fail(F.FOLLOWUP)
	book.clear()
	assert_array(seen).is_equal([[F.MAIN, QuestStatus.ACTIVE], [F.MAIN, QuestStatus.COMPLETED],
			[F.FOLLOWUP, QuestStatus.ACTIVE], [F.FOLLOWUP, QuestStatus.FAILED]])


func test_no_registry_is_reported_and_changes_nothing() -> void:
	var book := QuestBook.new()
	await assert_error(func() -> void: book.start(F.MAIN, F.view())) \
			.is_push_error("QuestBook.start(quest_test_main): no quest registry; nothing changed.")
	await assert_error(func() -> void: book.complete_objective(F.MAIN, F.COMMON)) \
			.is_push_error("QuestBook.complete_objective(quest_test_main): no quest registry; nothing changed.")
	await assert_error(func() -> void: book.check_fail_conditions(F.view([F.FLAG_DOOMED]))).is_success()
	assert_int(book.get_revision()).is_equal(0)
	assert_array(book.quest_ids()).is_empty()
	assert_str(String(book.status(F.MAIN))).is_equal("inactive")


func test_authored_resources_are_never_changed() -> void:
	var registry := F.registry()
	var main := registry.find(F.MAIN)
	var before := var_to_str(_describe(main))
	var book := QuestBook.new(registry)
	book.start(F.MAIN, F.view())
	book.record_approach(F.MAIN, F.TALK)
	book.complete_objective(F.MAIN, F.OBJ_TALK)
	book.record_outcome(F.MAIN, F.SPARED)
	book.complete_objective(F.MAIN, F.COMMON)
	book.complete_objective(F.MAIN, F.CONVERGE)
	book.load_dict(book.to_dict())
	assert_str(var_to_str(_describe(main))).is_equal(before)


## The quest's authored fields as plain values.
static func _describe(quest: QuestData) -> Array:
	var objectives: Array = []
	for objective: ObjectiveData in quest.objectives:
		objectives.append([objective.id, objective.optional])
	var approaches: Array = []
	for approach: ApproachData in quest.approaches:
		approaches.append([approach.id, approach.objectives.duplicate(), approach.consequence])
	return [quest.id, objectives, approaches, quest.outcomes.duplicate(),
			quest.on_complete, quest.on_fail, quest.convergence_objective]
