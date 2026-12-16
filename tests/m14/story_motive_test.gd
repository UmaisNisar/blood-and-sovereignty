extends GdUnitTestSuite
## M14 addendum 3, G7 (the warehouse motive; agent N): before the board offers the warehouse, the letter and Hanne's
## scene at the HQ say who brought the news, why the place matters, what is believed to happen there, why Adrian goes,
## what he hopes to gain and what is uncertain. The gate is `flag_slice_briefing_pending` (New Game sets it; Hanne's
## scene or freeing the captives clears it), so a save from before the change plans as before. The quest's first step,
## `obj_slice_hear_hanne`, points the objective notice and the journal at her from New Game.
## Real content through the M13 content driver (real autoloads, DialogueSession, NightCycle).

const Driver := preload("res://tests/m13/content_slice_driver.gd")
const WAREHOUSE_OP := &"op_slice_warehouse"
const PENDING := &"flag_slice_briefing_pending"
const HEARD := &"flag_slice_heard_hanne"
const HQ_SCENE := "res://world/locations/demo/hq.tscn"
const QUEST := &"quest_slice_factors_books"
const HEAR_HANNE := &"obj_slice_hear_hanne"

var _d: Driver = null


func before_test() -> void:
	_d = Driver.new()
	_d.install()


func after_test() -> void:
	_d.restore()


## New Game: nothing to plan until the letter and Hanne; the letter alone is not enough.
func test_the_board_offers_the_warehouse_only_after_hanne() -> void:
	assert_bool(GameState.has_flag(PENDING)).is_true()
	assert_array(_d.board()).not_contains([WAREHOUSE_OP])
	assert_int(NightCycle.plan(WAREHOUSE_OP)).is_equal(ERR_UNAVAILABLE)
	_ok(await _d.play(Driver.HQ, "contact_packet", &"char_slice_contact", ["A man with two sets of books"]))
	assert_str(_d.transcript[_d.transcript.size() - 1]).contains("Hanne")
	assert_array(_d.board()).not_contains([WAREHOUSE_OP])
	_ok(await _d.hear_hanne())
	assert_bool(GameState.has_flag(PENDING)).is_false()
	assert_bool(GameState.has_flag(HEARD)).is_true()
	assert_array(_d.board()).contains([WAREHOUSE_OP])
	assert_str(_d.transcript[_d.transcript.size() - 1]).contains("board")
	_ok(_d.plan_and_leave())


## Talking to Hanne before the letter only sends Adrian to it, and changes nothing.
func test_hanne_before_the_letter_points_to_it() -> void:
	_ok(await _d.play(Driver.HQ, "hanne_hq", &"char_slice_hanne"))
	assert_int(_d.transcript.size()).is_equal(3)  # addendum 4: she says first why she is in his rooms
	assert_str(_d.transcript[2]).contains("desk")
	assert_bool(GameState.has_flag(PENDING)).is_true()
	assert_array(_d.board()).not_contains([WAREHOUSE_OP])


## The six things the owner asked for, in the letter and the scene together (the words may change; the points stay).
func test_the_letter_and_the_scene_give_the_motive() -> void:
	_ok(await _d.play(Driver.HQ, "contact_packet", &"char_slice_contact", ["A man with two sets of books"]))
	var told := "\n".join(_d.transcript)
	_ok(await _d.hear_hanne())
	told += "\n" + "\n".join(_d.transcript)
	var points: Dictionary[String, String] = {
		"who brought it": "pays for news of the gone ones",
		"why the warehouse matters": "till a boat comes",
		"what happens there": "Your brother's one of them",
		"why Adrian": "My editor spiked it",
		"what he hopes to gain": "Every buyer's name",
		"what is uncertain": "I don't know how many",
	}
	for point: String in points:
		assert_str(told).override_failure_message("the motive never says " + point).contains(points[point])


## Every stance Hanne can be answered with ends the scene briefed (the choice has no state of its own).
func test_every_answer_to_hanne_briefs() -> void:
	for pick: String in ["I'm going tonight", "I'll get in and look", "Write it up?"]:
		_d.restore()
		_d = Driver.new()
		_d.install()
		_ok(await _d.play(Driver.HQ, "contact_packet", &"char_slice_contact", ["Signed with a little fish"]))
		_ok(await _d.hear_hanne(pick))
		assert_bool(GameState.has_flag(PENDING)).override_failure_message(pick).is_false()
		assert_array(_d.board()).contains([WAREHOUSE_OP])


## A save from before the change (the slice flag, no pending flag) plans as before.
func test_a_save_from_before_the_gate_plans_as_before() -> void:
	GameState.clear_flag(PENDING)
	assert_array(_d.board()).contains([WAREHOUSE_OP])


## Skipping her doesn't lose the operation: freeing the captives clears the gate (and her step). A dawn doesn't: she
## is still by the stove the next dusk, and the board waits for her.
func test_freeing_the_captives_clears_the_gate_and_a_dawn_does_not() -> void:
	NightCycle.begin_night()
	_ok(await _d.free_captives())
	assert_bool(GameState.has_flag(PENDING)).is_false()
	assert_bool(Quests.is_objective_done(QUEST, HEAR_HANNE)).is_true()
	_d.restore()
	_d = Driver.new()
	_d.install()
	_d.next_night()
	_d.dawn()
	assert_bool(GameState.has_flag(PENDING)).is_true()
	assert_array(_d.board()).not_contains([WAREHOUSE_OP])
	_ok(await _d.read_packet())
	assert_array(_d.board()).contains([WAREHOUSE_OP])


## The guidance: from New Game the quest's next step is Hanne; once she is heard, it is the warehouse.
func test_the_first_step_points_to_hanne_until_she_is_heard() -> void:
	assert_str(String(Quests.status(QUEST))).is_equal("active")
	var quest := load("res://content/quests/quest_slice_factors_books.tres") as QuestData
	assert_str(String(GuidanceSteps.next_objective(quest, Quests).id)).is_equal(String(HEAR_HANNE))
	assert_str(GuidanceSteps.first_sentence(quest.find_objective(HEAR_HANNE).description)).contains("Hanne")
	_ok(await _d.read_packet())
	assert_bool(Quests.is_objective_done(QUEST, HEAR_HANNE)).is_true()
	assert_str(String(GuidanceSteps.next_objective(quest, Quests).id)).is_equal("obj_slice_free_captives")


## A save from before the step existed (the quest active, the step never done, no gate) still completes: the ledger
## and every method bundle do the step too, before the convergence objective.
func test_a_save_from_before_the_step_still_completes() -> void:
	GameState.clear_flag(PENDING)
	_ok(_d.plan_and_leave())
	_d.cross_quay(false)
	_d.apply(&"csq_slice_keeper_west_down")
	_d.apply(&"csq_slice_keeper_east_down")
	_ok(await _d.play(Driver.WAREHOUSE, "hold", &"char_slice_bram", ["Go out by the canal hatch"]))
	# As an old save holds it: the captives free, the step (new since) not done. Saved, edited, loaded back.
	var data := Quests.to_save_data()
	_forget(data, String(HEAR_HANNE))
	Quests.load_save_data(data)
	assert_bool(Quests.is_objective_done(QUEST, HEAR_HANNE)).is_false()
	assert_str(String(Quests.status(QUEST))).is_equal("active")
	_ok(await _d.open_pay_desk() and await _d.meet_factor("eliminate"))
	assert_str(String(Quests.status(QUEST))).is_equal("completed")


## On the quay, Hanne greets Adrian once she has told him about Bram at the HQ, and tells it otherwise.
func test_the_quay_hanne_knows_whether_they_have_spoken() -> void:
	_ok(await _d.play(Driver.DOCKS, "hanne", &"char_slice_hanne", ["Keep your lamp lit tonight."]))
	assert_str(_d.transcript[0]).contains("Mind my nets. And mind that end")
	_ok(await _d.read_packet())
	_ok(await _d.play(Driver.DOCKS, "hanne", &"char_slice_hanne", ["Keep your lamp lit tonight."]))
	assert_str(_d.transcript[0]).contains("You came, then.")


## The HQ builder places Hanne on her scene, present only while the gate is pending (build_demo_hq.gd `_hanne`).
func test_hanne_waits_in_the_hq_scene() -> void:
	var text := FileAccess.get_file_as_string(HQ_SCENE)
	assert_str(text).contains("[node name=\"HanneHq\"")
	assert_str(text).contains("dialogue_start = \"hanne_hq\"")
	assert_str(text).contains("subject = &\"flag_slice_briefing_pending\"")


## Removes `id` from every array in `data` (the saved quest state's completed objectives).
func _forget(data: Variant, id: String) -> void:
	if data is Dictionary:
		for key: Variant in (data as Dictionary).keys():
			_forget(data[key], id)
	elif data is Array:
		var list := data as Array
		while list.has(id) or list.has(StringName(id)):
			list.erase(id)
			list.erase(StringName(id))


func _ok(done: bool) -> void:
	assert_bool(done).override_failure_message(_d.error).is_true()
