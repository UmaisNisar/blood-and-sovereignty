extends GdUnitTestSuite
## The `quests` save section (M7 plan D5; TDD §6.3): its exact shape, a JSON round trip that changes
## nothing, a table of bad sections that validate_dict() names and load_dict() refuses with nothing
## changed, and determinism (the same calls always write the same section).
##
## Books are built over the fixture quests; nothing here touches the autoloads or any file.

const F := preload("res://tests/m7/fixtures/quest_fixtures.gd")


static func _entry(status: String, objectives: Array = [], approach: String = "", outcome: String = "") \
		-> Dictionary:
	return {"status": status, "objectives": objectives, "approach": approach, "outcome": outcome}


## MAIN active with an approach, two objectives and an outcome; FOLLOWUP completed; GATED never started.
static func _filled_book() -> QuestBook:
	var book := F.book()
	book.start(F.FOLLOWUP, F.view())
	book.complete_objective(F.FOLLOWUP, F.OBJ_FOLLOWUP)
	book.start(F.MAIN, F.view())
	book.record_approach(F.MAIN, F.TALK)
	book.complete_objective(F.MAIN, F.OBJ_TALK)
	book.complete_objective(F.MAIN, F.COMMON)
	book.record_outcome(F.MAIN, F.SPARED)
	return book


func test_shape_holds_only_started_quests_in_registry_order() -> void:
	var data := _filled_book().to_dict()
	assert_dict(data).is_equal({
		"quest_test_main": _entry("active", ["obj_test_common", "obj_test_talk"], "talk", "spared"),
		"quest_test_followup": _entry("completed", ["obj_test_followup"]),
	})
	assert_array(data.keys()).is_equal(["quest_test_main", "quest_test_followup"])


func test_every_key_and_value_is_a_string_and_no_number_appears() -> void:
	var book := _filled_book()
	book.fail(F.MAIN)
	var data := book.to_dict()
	assert_int(data.size()).is_equal(2)
	for quest_id: Variant in data:
		assert_bool(quest_id is String).override_failure_message("quest id %s" % quest_id).is_true()
		var entry: Dictionary = data[quest_id]
		for key: Variant in entry:
			assert_bool(key is String).is_true()
		for key: String in ["status", "approach", "outcome"]:
			assert_bool(entry[key] is String).override_failure_message("%s.%s" % [quest_id, key]).is_true()
		assert_bool(entry["objectives"] is Array).is_true()
		for id: Variant in entry["objectives"]:
			assert_bool(id is String).override_failure_message("%s objective %s" % [quest_id, id]).is_true()


func test_json_round_trip_changes_nothing() -> void:
	var book := _filled_book()
	book.start(F.GATED, F.view([F.FLAG_GATE]))
	book.fail(F.GATED)
	var data := book.to_dict()
	var text := JSON.stringify(data)
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	assert_str(QuestBook.validate_dict(parsed, F.registry())).is_empty()

	var loaded := F.book()
	assert_bool(loaded.load_dict(parsed)).is_true()
	assert_dict(loaded.to_dict()).is_equal(data)
	assert_str(JSON.stringify(loaded.to_dict())).is_equal(text)
	for quest_id: StringName in [F.MAIN, F.GATED, F.FOLLOWUP]:
		assert_str(String(loaded.status(quest_id))).is_equal(String(book.status(quest_id)))
		assert_str(String(loaded.approach(quest_id))).is_equal(String(book.approach(quest_id)))
		assert_str(String(loaded.outcome(quest_id))).is_equal(String(book.outcome(quest_id)))
	for objective: StringName in [F.COMMON, F.OBJ_TALK, F.OBJ_SNEAK, F.CONVERGE, F.OPTIONAL]:
		assert_bool(loaded.is_objective_done(F.MAIN, objective)).is_equal(book.is_objective_done(F.MAIN, objective))
	assert_array(loaded.quest_ids()).is_equal(book.quest_ids())


func test_loaded_quests_keep_following_the_rules() -> void:
	var loaded := F.book()
	loaded.load_dict(JSON.parse_string(JSON.stringify(_filled_book().to_dict())))
	loaded.complete_objective(F.MAIN, F.CONVERGE)
	assert_str(String(loaded.status(F.MAIN))).is_equal("completed")
	assert_array(loaded.take_pending_consequences()).is_equal([
		{"id": F.CSQ_TALK, "source": &"quest_test_main/approach"},
		{"id": F.CSQ_DONE, "source": &"quest_test_main/completed"},
	] as Array[Dictionary])


func test_loading_replaces_everything_and_queues_nothing() -> void:
	var book := F.book()
	book.start(F.MAIN, F.view())
	book.fail(F.MAIN)
	var revision := book.get_revision()
	assert_bool(book.load_dict({"quest_test_followup": _entry("completed", ["obj_test_followup"])})).is_true()
	assert_int(book.get_revision()).is_greater(revision)
	assert_str(String(book.status(F.MAIN))).is_equal("inactive")
	assert_str(String(book.status(F.FOLLOWUP))).is_equal("completed")
	assert_array(book.take_pending_consequences()).is_empty()


func test_empty_section() -> void:
	assert_str(QuestBook.validate_dict({}, F.registry())).is_empty()
	assert_str(QuestBook.validate_dict({}, null)).is_empty()
	var book := F.book()
	assert_bool(book.load_dict({})).is_true()
	assert_int(book.get_revision()).is_equal(0)
	book.start(F.MAIN, F.view())
	var revision := book.get_revision()
	assert_bool(book.load_dict({})).is_true()
	assert_int(book.get_revision()).is_greater(revision)
	assert_dict(book.to_dict()).is_empty()


func test_loading_the_same_state_is_no_change() -> void:
	var book := _filled_book()
	var revision := book.get_revision()
	assert_bool(book.load_dict(JSON.parse_string(JSON.stringify(book.to_dict())))).is_true()
	assert_int(book.get_revision()).is_equal(revision)


func test_an_empty_inactive_entry_is_accepted_and_loads_as_nothing() -> void:
	var data := {"quest_test_main": _entry("inactive")}
	assert_str(QuestBook.validate_dict(data, F.registry())).is_empty()
	var book := F.book()
	assert_bool(book.load_dict(data)).is_true()
	assert_dict(book.to_dict()).is_empty()
	assert_int(book.get_revision()).is_equal(0)


## Each case: [name, section, the problem validate_dict() names]. load_dict() must refuse each one with
## push_error and leave a filled book exactly as it was.
func test_bad_sections_are_named_and_refused_with_nothing_changed() -> void:
	var main := "quest_test_main"
	var missing_status := _entry("active")
	missing_status.erase("status")
	var extra_key := _entry("active")
	extra_key["night"] = 3.0
	var cases: Array = [
		["unknown quest", {"quest_test_nope": _entry("active")}, "unknown quest 'quest_test_nope'"],
		["empty quest id", {"": _entry("active")}, "a quest id is not a non-empty string"],
		["quest id not a string", {1: _entry("active")}, "a quest id is not a non-empty string"],
		["entry not a dictionary", {main: "active"}, "quest 'quest_test_main': the entry is not a dictionary"],
		["missing status", {main: missing_status}, "quest 'quest_test_main': no 'status'"],
		["unexpected key", {main: extra_key}, "quest 'quest_test_main': unexpected key 'night'"],
		["unknown status", {main: _entry("done")}, "quest 'quest_test_main': 'done' is not a quest status"],
		["status in the wrong case", {main: _entry("Active")}, "quest 'quest_test_main': 'Active' is not a quest status"],
		["status a number", {main: {"status": 1.0, "objectives": [], "approach": "", "outcome": ""}},
				"quest 'quest_test_main': '1.0' is not a quest status"],
		["objectives not a list", {main: {"status": "active", "objectives": {"obj_test_common": true},
				"approach": "", "outcome": ""}}, "quest 'quest_test_main': the objectives are not a list"],
		["unknown objective", {main: _entry("active", ["obj_test_nope"])},
				"quest 'quest_test_main': unknown objective 'obj_test_nope'"],
		["another quest's objective", {main: _entry("active", ["obj_test_gated"])},
				"quest 'quest_test_main': unknown objective 'obj_test_gated'"],
		["objective not a string", {main: _entry("active", [1.0])},
				"quest 'quest_test_main': an objective id is not a non-empty string"],
		["empty objective id", {main: _entry("active", [""])},
				"quest 'quest_test_main': an objective id is not a non-empty string"],
		["objective listed twice", {main: _entry("active", ["obj_test_common", "obj_test_common"])},
				"quest 'quest_test_main': objective 'obj_test_common' is listed twice"],
		["undeclared approach", {main: _entry("active", [], "fight")},
				"quest 'quest_test_main': unknown approach 'fight'"],
		["approach not a string", {main: {"status": "active", "objectives": [], "approach": null, "outcome": ""}},
				"quest 'quest_test_main': the approach is not a string"],
		["undeclared outcome", {main: _entry("completed", [], "", "forgiven")},
				"quest 'quest_test_main': unknown outcome 'forgiven'"],
		["outcome not a string", {main: {"status": "active", "objectives": [], "approach": "", "outcome": 0.0}},
				"quest 'quest_test_main': the outcome is not a string"],
		["objectives on an inactive quest", {main: _entry("inactive", ["obj_test_common"])},
				"quest 'quest_test_main': an inactive quest holds objectives, an approach or an outcome"],
		["an approach on an inactive quest", {main: _entry("inactive", [], "talk")},
				"quest 'quest_test_main': an inactive quest holds objectives, an approach or an outcome"],
		["a bad entry after a good one", {main: _entry("active"), "quest_test_gated": _entry("active", [], "talk")},
				"quest 'quest_test_gated': unknown approach 'talk'"],
	]
	for case: Array in cases:
		var name: String = case[0]
		var data: Dictionary = case[1]
		var expected: String = case[2]
		var problem := QuestBook.validate_dict(data, F.registry())
		assert_str(problem).override_failure_message("case '%s': got '%s'" % [name, problem]).is_equal(expected)
		var book := _filled_book()
		var before := book.to_dict()
		var revision := book.get_revision()
		var result: Array[bool] = []
		await assert_error(func() -> void: result.append(book.load_dict(data))) \
				.append_failure_message("case '%s'" % name) \
				.is_push_error("QuestBook.load_dict(): %s; nothing changed." % expected)
		assert_bool(result[0]).override_failure_message("case '%s': load_dict() accepted it" % name).is_false()
		assert_dict(book.to_dict()).override_failure_message("case '%s': the state changed" % name) \
				.is_equal(before)
		assert_int(book.get_revision()).override_failure_message("case '%s': the revision moved" % name) \
				.is_equal(revision)


func test_with_no_registry_every_quest_is_unknown() -> void:
	assert_str(QuestBook.validate_dict({"quest_test_main": _entry("active")}, null)) \
			.is_equal("unknown quest 'quest_test_main'")


func test_the_same_calls_give_the_same_section() -> void:
	var first := _filled_book().to_dict()
	var second := _filled_book().to_dict()
	assert_dict(second).is_equal(first)
	assert_str(JSON.stringify(second, "", false)).is_equal(JSON.stringify(first, "", false))


func test_objective_order_doesnt_change_the_section() -> void:
	var one := F.book()
	one.start(F.MAIN, F.view())
	one.complete_objective(F.MAIN, F.OPTIONAL)
	one.complete_objective(F.MAIN, F.COMMON)
	one.complete_objective(F.MAIN, F.OBJ_SNEAK)
	var other := F.book()
	other.start(F.MAIN, F.view())
	other.complete_objective(F.MAIN, F.OBJ_SNEAK)
	other.complete_objective(F.MAIN, F.COMMON)
	other.complete_objective(F.MAIN, F.OPTIONAL)
	assert_str(JSON.stringify(other.to_dict(), "", false)).is_equal(JSON.stringify(one.to_dict(), "", false))
	assert_array(one.to_dict()["quest_test_main"]["objectives"]) \
			.is_equal(["obj_test_common", "obj_test_optional", "obj_test_sneak"])


func test_start_order_doesnt_change_the_section() -> void:
	var one := F.book()
	one.start(F.MAIN, F.view())
	one.start(F.FOLLOWUP, F.view())
	var other := F.book()
	other.start(F.FOLLOWUP, F.view())
	other.start(F.MAIN, F.view())
	assert_str(JSON.stringify(other.to_dict(), "", false)).is_equal(JSON.stringify(one.to_dict(), "", false))
