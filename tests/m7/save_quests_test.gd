extends GdUnitTestSuite
## The `quests` section of a version-2 save (M7 plan D5): quest state in every status survives a save, a
## reset and a load; a section that Quests.validate_save_data() refuses (an unknown quest, objective,
## approach or outcome, a bad status, a wrong type) refuses the whole load with nothing changed, and its
## slot's summary is never READY. SaveManager's own rule is also tested with a stand-in at /root/Quests:
## every manager's section is checked before any is applied (GameState comes first in MANAGERS, so a
## refusal by Quests must leave GameState alone too). Real autoloads; the M6 fixture locations; the fixture
## quest registry (fixtures/save_quest_fixture.gd).

const Harness := preload("res://tests/m6/fixtures/save_harness.gd")
const QuestFixture := preload("res://tests/m7/fixtures/save_quest_fixture.gd")
const FakeQuests := preload("res://tests/m7/fixtures/save_fake_quests.gd")
const ROOM_A := Harness.ROOM_A
const ROOM_B := Harness.ROOM_B
const Status := SaveSlotSummary.Status
const WATCH := QuestFixture.WATCH
const DONE := QuestFixture.DONE

var _h: Harness
## The real Quests while a test has put the stand-in in its place.
var _real_quests: Node = null
var _fake: FakeQuests = null


func before_test() -> void:
	_h = Harness.new("m7_quests")
	add_child(_h)
	Quests.registry = QuestFixture.registry()
	Quests.reset()


func after_test() -> void:
	_restore_quests()
	_h.close()
	_h.free()


## Puts the stand-in at /root/Quests (the real one is renamed; the `Quests` global still names it).
func _install_fake() -> void:
	_real_quests = get_tree().root.get_node(^"Quests")
	_real_quests.name = "QuestsMovedByTest"
	_fake = FakeQuests.new()
	_fake.name = "Quests"
	get_tree().root.add_child(_fake)
	assert_object(get_tree().root.get_node(^"Quests")).is_same(_fake)


func _restore_quests() -> void:
	if _fake != null:
		get_tree().root.remove_child(_fake)
		_fake.free()
		_fake = null
	if _real_quests != null:
		_real_quests.name = "Quests"
		_real_quests = null


## A current-version file (version 2 in M7, 3 since M8) at room A whose quests section is `quests`.
func _with_quests(quests: Variant) -> String:
	var data := _h.envelope(ROOM_A, &"start")
	data[SaveManager.SECTION_QUESTS] = quests
	return JSON.stringify(data, "\t")


## One valid entry of the watch quest, with `change` applied (a value of null removes the key).
func _entry(change: Dictionary = {}) -> Dictionary:
	var entry := {"status": "active", "objectives": ["obj_save_clue_a"], "approach": "investigate", "outcome": ""}
	for key: String in change:
		if typeof(change[key]) == TYPE_NIL:
			entry.erase(key)
		else:
			entry[key] = change[key]
	return entry


func test_a_round_trip_restores_quests_in_every_status() -> void:
	assert_bool(await _h.travel(ROOM_A, &"start")).is_true()
	GameState.set_flag(&"flag_test_quests")
	QuestFixture.fill(Quests.book(), GameState.world_view())
	assert_str(Quests.status(WATCH)).is_equal(QuestStatus.ACTIVE)
	assert_str(Quests.status(DONE)).is_equal(QuestStatus.COMPLETED)
	assert_str(Quests.status(QuestFixture.LOST)).is_equal(QuestStatus.FAILED)
	var expected := Quests.to_save_data()
	var game_state := GameState.to_save_data()

	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"by_fire")).is_equal(OK)
	var written := _h.read_json(_h.slot_path(1))
	GameState.reset()
	Quests.reset()
	assert_dict(Quests.to_save_data()).is_empty()
	assert_bool(await _h.travel(ROOM_B, &"start")).is_true()
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_dict(Quests.to_save_data()).is_equal(expected)
	assert_dict(GameState.to_save_data()).is_equal(game_state)
	assert_str(Quests.status(WATCH)).is_equal(QuestStatus.ACTIVE)
	assert_str(Quests.approach(WATCH)).is_equal(&"investigate")
	assert_bool(Quests.is_objective_done(WATCH, &"obj_save_clue_a")).is_true()
	assert_bool(Quests.is_objective_done(WATCH, &"obj_save_extra")).is_true()
	assert_bool(Quests.is_objective_done(WATCH, &"obj_save_meet")).is_false()
	assert_str(Quests.outcome(WATCH)).is_equal(&"")
	assert_str(Quests.status(DONE)).is_equal(QuestStatus.COMPLETED)
	assert_str(Quests.approach(DONE)).is_equal(&"sneak")
	assert_str(Quests.outcome(DONE)).is_equal(&"outcome_save_quiet")
	assert_bool(Quests.is_objective_done(DONE, &"obj_save_done_meet")).is_true()
	assert_str(Quests.status(QuestFixture.LOST)).is_equal(QuestStatus.FAILED)
	assert_str(Quests.status(QuestFixture.NEVER)).is_equal(QuestStatus.INACTIVE)
	assert_array(_h.loads).is_equal([[1, OK]])
	# The file: the current version (2 when M7 wrote this; 3 since M8 added vitals), and the section D5
	# describes, holding only the quests that aren't inactive.
	assert_float(float(written["save_version"])).is_equal(float(SaveManager.SAVE_VERSION))
	var section: Dictionary = written["quests"]
	assert_array(section.keys()).contains_exactly_in_any_order(
			[String(WATCH), String(DONE), String(QuestFixture.LOST)])
	assert_dict(section[String(WATCH)]).is_equal({"status": "active",
			"objectives": ["obj_save_clue_a", "obj_save_extra"], "approach": "investigate", "outcome": ""})
	assert_str(section[String(DONE)]["status"]).is_equal("completed")
	assert_str(section[String(DONE)]["outcome"]).is_equal("outcome_save_quiet")
	assert_str(section[String(QuestFixture.LOST)]["status"]).is_equal("failed")


## The quest rules still run on the loaded state: the active quest completes once its approach's objective
## and the convergence objective are done.
func test_a_loaded_active_quest_carries_on() -> void:
	QuestFixture.fill(Quests.book(), GameState.world_view())
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	Quests.reset()
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	Quests.book().complete_objective(WATCH, &"obj_save_clue_b")
	Quests.book().complete_objective(WATCH, &"obj_save_meet")

	assert_str(Quests.status(WATCH)).is_equal(QuestStatus.COMPLETED)


## [name, the quests section]: every way the section can be wrong for the registry.
func _invalid_sections() -> Array[Array]:
	return [
		["unknown quest", {"quest_save_nope": _entry()}],
		["bad status", {String(WATCH): _entry({"status": "paused"})}],
		["status a number", {String(WATCH): _entry({"status": 1})}],
		["status missing", {String(WATCH): _entry({"status": null})}],
		["entry a list", {String(WATCH): ["active"]}],
		["entry a string", {String(WATCH): "active"}],
		["objectives a string", {String(WATCH): _entry({"objectives": "obj_save_clue_a"})}],
		["objective a number", {String(WATCH): _entry({"objectives": [3]})}],
		["objective that doesn't exist", {String(WATCH): _entry({"objectives": ["obj_save_nope"]})}],
		["another quest's objective", {String(WATCH): _entry({"objectives": ["obj_save_done_a"]})}],
		["unknown approach", {String(WATCH): _entry({"approach": "bribe"})}],
		["approach a number", {String(WATCH): _entry({"approach": 2})}],
		["unknown outcome", {String(DONE): _entry({"status": "completed", "objectives": [], "approach": "sneak",
				"outcome": "outcome_save_nope"})}],
		["outcome a list", {String(WATCH): _entry({"outcome": []})}],
		["one good quest and one bad", {String(DONE): _entry({"status": "completed", "objectives": [],
				"approach": "sneak", "outcome": "outcome_save_quiet"}), "quest_save_nope": _entry()}],
	]


func test_an_invalid_quests_section_is_refused_and_changes_nothing() -> void:
	assert_bool(await _h.travel(ROOM_B, &"start")).is_true()
	GameState.set_flag(&"flag_test_current")
	GameState.set_night(6)
	Quests.book().start(WATCH, GameState.world_view())
	Quests.book().record_approach(WATCH, &"talk")
	var game_state := GameState.to_save_data()
	var quests := Quests.to_save_data()
	var room := SceneRouter.current_location()
	for case: Array in _invalid_sections():
		var label := "case '%s'" % case[0]
		var text := _with_quests(case[1])
		_h.write_text(_h.slot_path(1), text)
		_h.loads.clear()
		SaveManager._playtime = 42.0

		assert_int(SaveManager.get_summary(1).status).append_failure_message(label).is_equal(Status.DAMAGED)
		assert_int(SaveManager.load_slot(1)).append_failure_message(label).is_equal(ERR_INVALID_DATA)

		assert_array(_h.loads).append_failure_message(label).is_equal([[1, ERR_INVALID_DATA]])
		assert_bool(SceneRouter.is_transitioning()).append_failure_message(label).is_false()
		assert_bool(SaveManager.is_busy()).append_failure_message(label).is_false()
		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(game_state)
		assert_dict(Quests.to_save_data()).append_failure_message(label).is_equal(quests)
		assert_int(SaveManager.get_playtime_seconds()).append_failure_message(label).is_equal(42)
		assert_object(SceneRouter.current_location()).append_failure_message(label).is_same(room)
		assert_str(_h.read_text(_h.slot_path(1))).append_failure_message(label).is_equal(text)


## The cases above are refused for their quests section alone: the same file with a valid section loads.
func test_the_same_file_with_a_valid_quests_section_loads() -> void:
	_h.write_text(_h.slot_path(1), _with_quests({String(WATCH): _entry()}))

	assert_int(SaveManager.get_summary(1).status).is_equal(Status.READY)
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_str(Quests.status(WATCH)).is_equal(QuestStatus.ACTIVE)
	assert_str(Quests.approach(WATCH)).is_equal(&"investigate")


## A latest save with a bad quests section and a good backup: offered as BACKUP, and the backup loads.
func test_a_bad_quests_section_with_a_good_backup_loads_the_backup() -> void:
	QuestFixture.fill(Quests.book(), GameState.world_view())
	var expected := Quests.to_save_data()
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)
	_h.write_text(_h.slot_path(1), _with_quests({"quest_save_nope": _entry()}))
	Quests.reset()

	assert_int(SaveManager.get_summary(1).status).is_equal(Status.BACKUP)
	assert_int(await _h.load_and_wait(1)).is_equal(OK)

	assert_dict(Quests.to_save_data()).is_equal(expected)
	assert_array(_h.loads).is_equal([[1, OK]])


## SaveManager's rule, with the stand-in: a refusal (text, or anything that isn't a String) refuses the
## load before any manager is applied, GameState included; "" lets every section through, in order.
func test_every_section_is_checked_before_any_is_applied() -> void:
	GameState.set_flag(&"flag_test_saved")
	_h.write_text(_h.slot_path(1), _with_quests({"anything": {"the stand-in": "decides"}}))
	GameState.reset()
	GameState.set_flag(&"flag_test_current")
	var before := GameState.to_save_data()
	_install_fake()
	var refusals: Array = ["the stand-in refuses", 5, null, [""]]
	for answer: Variant in refusals:
		var label := "answer %s" % str(answer)
		_fake.answer = answer
		_fake.validated.clear()
		_h.loads.clear()

		assert_int(SaveManager.get_summary(1).status).append_failure_message(label).is_equal(Status.DAMAGED)
		assert_int(SaveManager.load_slot(1)).append_failure_message(label).is_equal(ERR_INVALID_DATA)

		assert_array(_h.loads).append_failure_message(label).is_equal([[1, ERR_INVALID_DATA]])
		assert_array(_fake.validated).append_failure_message(label) \
				.is_equal([{"anything": {"the stand-in": "decides"}}, {"anything": {"the stand-in": "decides"}}])
		assert_array(_fake.loaded).append_failure_message(label).is_empty()
		assert_dict(GameState.to_save_data()).append_failure_message(label).is_equal(before)
		assert_bool(SceneRouter.is_transitioning()).append_failure_message(label).is_false()

	_fake.answer = ""
	assert_int(SaveManager.get_summary(1).status).is_equal(Status.READY)
	assert_int(await _h.load_and_wait(1)).is_equal(OK)
	assert_array(_fake.loaded).is_equal([{"anything": {"the stand-in": "decides"}}])
	assert_bool(GameState.has_flag(&"flag_test_saved")).is_true()
	assert_bool(GameState.has_flag(&"flag_test_current")).is_false()


## Saving writes whatever /root/Quests gives as its section, under `quests`; validate_save_data() is only
## for reading.
func test_the_section_at_root_quests_is_saved_under_quests() -> void:
	_install_fake()
	_fake.answer = "refusing doesn't matter for a save"

	assert_int(SaveManager.save_checkpoint(1, ROOM_A, &"start")).is_equal(OK)

	assert_dict(_h.read_json(_h.slot_path(1))["quests"]).is_empty()
	assert_array(_fake.loaded).is_empty()
