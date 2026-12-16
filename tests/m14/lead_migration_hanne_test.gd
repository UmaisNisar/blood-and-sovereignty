extends GdUnitTestSuite
## M14 §4C G7 (lead): the 6 → 7 migration records the slice quest's new first step (hear Hanne out) as done in a
## version-6 save that already has the quest going, keeps the objective list sorted, and leaves other saves alone.

const Migrations := preload("res://core/save/save_migrations.gd")
const QUEST := "quest_slice_factors_books"
const STEP := "obj_slice_hear_hanne"


func _migrated(data: Dictionary) -> Dictionary:
	return Migrations.new(7, Migrations.game_chain()).migrate(data, 6)


func test_a_quest_already_going_gets_the_step_done_and_stays_sorted() -> void:
	var data := {"save_version": 6, "vitals": {"blood": 40}, "quests": {QUEST: {"status": "active",
			"objectives": ["obj_slice_free_captives"], "approach": "", "outcome": ""}}}
	var out := _migrated(data)
	var objectives: Array = out["quests"][QUEST]["objectives"]
	assert_array(objectives).contains([STEP])
	var sorted := objectives.duplicate()
	sorted.sort()
	assert_array(objectives).is_equal(sorted)
	assert_bool(out.has("vitals")).is_false()


func test_a_save_without_the_quest_or_with_the_step_is_unchanged_there() -> void:
	var none := _migrated({"save_version": 6, "quests": {}})
	assert_bool((none["quests"] as Dictionary).is_empty()).is_true()
	var done := _migrated({"save_version": 6, "quests": {QUEST: {"status": "active", "objectives": [STEP],
			"approach": "", "outcome": ""}}})
	assert_array(done["quests"][QUEST]["objectives"]).is_equal([STEP])
