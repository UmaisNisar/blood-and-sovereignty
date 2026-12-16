extends GdUnitTestSuite
## GameState.apply_consequence and apply_effects as the single entry point (M7 plan D1), with the real
## GameState and Quests autoloads and the fixture registries: effects reach both managers, follow-ups run
## after the bundle in the book's order with the book's sources, fail conditions are checked after every
## change until nothing more fails, long chains run to the end under a limit derived from the content, each
## manager's `changed` is sent once, and without Quests quest effects are reported and skipped. GameState and Quests are reset around every test.

const Fixtures := preload("res://tests/m7/integration_fixtures.gd")
const GameStateScript := preload("res://core/autoload/game_state.gd")
const SOURCE := Fixtures.SOURCE
const CASE := Fixtures.CASE


## A book whose queue never empties: every take returns one more follow-up, as a cycle would.
class EndlessBook extends QuestBook:
	var taken: int = 0

	func take_pending_consequences() -> Array[Dictionary]:
		taken += 1
		return [{"id": &"csq_test_blow_cover", "source": StringName("loop/%d" % taken)}]


var _fixtures := Fixtures.new()
var _log: Fixtures.Log
var _story_changes: int = 0
var _quest_changes: int = 0


func before_test() -> void:
	_fixtures.install()
	_log = Fixtures.Log.new()
	GameState.changed.connect(_on_story_changed)
	Quests.changed.connect(_on_quests_changed)
	_story_changes = 0
	_quest_changes = 0


func after_test() -> void:
	OS.remove_logger(_log)
	GameState.changed.disconnect(_on_story_changed)
	Quests.changed.disconnect(_on_quests_changed)
	_fixtures.restore()


func _on_story_changed() -> void:
	_story_changes += 1


func _on_quests_changed() -> void:
	_quest_changes += 1


func _assert_signals(story: int, quests: int) -> void:
	assert_int(_story_changes).override_failure_message("GameState.changed sent %d times, expected %d"
			% [_story_changes, story]).is_equal(story)
	assert_int(_quest_changes).override_failure_message("Quests.changed sent %d times, expected %d"
			% [_quest_changes, quests]).is_equal(quests)


func _reset_counts() -> void:
	_story_changes = 0
	_quest_changes = 0


func test_a_mixed_bundle_changes_both_managers_and_sends_each_signal_once() -> void:
	assert_bool(GameState.apply_consequence(&"csq_test_bundle", SOURCE)).is_true()

	assert_bool(GameState.has_flag(Fixtures.FLAG)).is_true()
	assert_bool(GameState.has_item(Fixtures.ITEM)).is_true()
	assert_str(String(Quests.status(CASE))).is_equal("active")
	assert_str(String(Quests.approach(CASE))).is_equal("talk")
	_assert_signals(1, 1)


func test_quest_effects_alone_send_only_the_quest_signal() -> void:
	var effects: Array[StoryEffectData] = [Fixtures.effect(StoryEffectData.Type.START_QUEST, CASE)]
	GameState.apply_effects(effects, SOURCE)
	assert_str(String(Quests.status(CASE))).is_equal("active")
	_assert_signals(0, 1)


func test_a_consequence_that_changes_nothing_sends_nothing() -> void:
	GameState.apply_consequence(&"csq_test_bundle", SOURCE)
	_reset_counts()
	OS.add_logger(_log)
	# The quest is already active: starting it again is a silent no-op (M7 plan, lead decision after A5's
	# report: inspectables re-apply their consequence on every use).
	GameState.apply_consequence(&"csq_test_bundle", SOURCE)
	OS.remove_logger(_log)
	_assert_signals(0, 0)
	assert_int(_log.errors_containing("quest_test_case")).is_equal(0)


## The approach's consequence, then on_complete, each with the source the book gave it, after every effect
## of the bundle that completed the quest (TAG_FINISHED is the bundle's last effect).
func test_follow_ups_run_after_the_bundle_in_order_with_their_sources() -> void:
	GameState.apply_consequence(&"csq_test_bundle", SOURCE)
	_reset_counts()

	GameState.apply_consequence(&"csq_test_finish_talk", SOURCE)

	assert_array(Fixtures.choice_trail()).is_equal([
		[Fixtures.TAG_FINISHED, SOURCE],
		[Fixtures.TAG_TALK, Fixtures.FROM_APPROACH],
		[Fixtures.TAG_CLOSED, Fixtures.FROM_COMPLETED],
	])
	assert_str(String(Quests.status(CASE))).is_equal("completed")
	assert_str(String(Quests.outcome(CASE))).is_equal("spared")  # Recorded by the approach's consequence.
	assert_bool(GameState.has_item(Fixtures.ITEM)).is_false()  # Taken back by on_complete.
	_assert_signals(1, 1)


## A switched approach: only the final one's consequence runs (M7 plan D2), through the same path.
func test_only_the_final_approach_s_consequence_runs() -> void:
	GameState.apply_consequence(&"csq_test_bundle", SOURCE)  # Records talk.
	GameState.apply_consequence(&"csq_test_show_letter", SOURCE)  # Switches to investigate, finds the clue.
	var confront: Array[StoryEffectData] = [
			Fixtures.effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, CASE, Fixtures.CONFRONT)]
	GameState.apply_effects(confront, SOURCE)
	assert_array(Fixtures.choice_trail()).is_equal([
		[Fixtures.TAG_INVESTIGATE, Fixtures.FROM_APPROACH],
		[Fixtures.TAG_CLOSED, Fixtures.FROM_COMPLETED],
	])
	assert_str(String(Quests.outcome(CASE))).is_equal("exposed")


## A consequence with no quest effect at all still sets off a quest's fail condition; on_fail then runs
## with its source and starts the recovery quest.
func test_fail_conditions_are_checked_after_a_consequence() -> void:
	GameState.apply_consequence(&"csq_test_bundle", SOURCE)
	_reset_counts()

	GameState.apply_consequence(&"csq_test_blow_cover", SOURCE)

	assert_str(String(Quests.status(CASE))).is_equal("failed")
	assert_array(Fixtures.choice_trail()).is_equal([[Fixtures.TAG_LOST, Fixtures.FROM_FAILED]])
	assert_str(String(Quests.status(Fixtures.RECOVERY))).is_equal("active")
	_assert_signals(1, 1)


## A fail condition met by a follow-up, not by the bundle itself, is caught too: here the recovery quest's
## on_complete sets the case's fail flag, and the case's on_fail runs after it.
func test_fail_conditions_are_checked_after_the_follow_ups() -> void:
	var quests := Fixtures.quests()
	quests.find(Fixtures.RECOVERY).on_complete = &"csq_test_blow_cover"
	Quests.registry = quests
	GameState.apply_consequence(&"csq_test_bundle", SOURCE)
	var effects: Array[StoryEffectData] = [Fixtures.effect(StoryEffectData.Type.START_QUEST, Fixtures.RECOVERY),
			Fixtures.effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, Fixtures.RECOVERY, Fixtures.RECOVERED)]
	_reset_counts()

	GameState.apply_effects(effects, SOURCE)

	assert_str(String(Quests.status(Fixtures.RECOVERY))).is_equal("completed")
	assert_bool(GameState.has_flag(Fixtures.FLAG_BLOWN)).is_true()
	assert_str(String(Quests.status(CASE))).is_equal("failed")
	assert_array(Fixtures.choice_trail()).is_equal([[Fixtures.TAG_LOST, Fixtures.FROM_FAILED]])
	_assert_signals(1, 1)


## Chain quest n's on_complete completes quest n+1, one round later. From link 1 that is 11 rounds, more
## than the old fixed cap of 8 allowed: every link completes and nothing is reported (M7 review).
func test_a_chain_longer_than_eight_rounds_runs_to_the_end() -> void:
	OS.add_logger(_log)
	GameState.apply_consequence(Fixtures.chain_consequence(1), SOURCE)
	OS.remove_logger(_log)
	for link: int in range(1, Fixtures.CHAIN_LENGTH + 1):
		assert_str(String(Quests.status(Fixtures.chain_quest(link)))) 				.override_failure_message("link %d" % link).is_equal("completed")
	assert_int(_log.errors_containing("ConsequenceRunner")).is_equal(0)
	_assert_signals(0, 1)


## The limit is derived from the content: 2 rounds per quest in the registry, plus 2.
func test_the_round_limit_comes_from_the_registry() -> void:
	var registry := Fixtures.quests()
	assert_int(ConsequenceRunner.round_limit(QuestBook.new(registry))).is_equal(2 * registry.quests.size() + 2)
	assert_int(ConsequenceRunner.round_limit(QuestBook.new())).is_equal(2)
	assert_int(ConsequenceRunner.round_limit(null)).is_equal(2)


## A queue that never empties can't happen with the real book (completed and failed are final); if it
## ever did, it stops at the limit, reported as a bug, instead of hanging.
func test_a_queue_that_never_empties_stops_at_the_limit() -> void:
	var state := StoryState.new()
	var book := EndlessBook.new(Fixtures.quests())
	var limit := ConsequenceRunner.round_limit(book)
	var effects: Array[StoryEffectData] = []
	OS.add_logger(_log)
	ConsequenceRunner.run_effects(effects, &"csq_test", SOURCE, state, book, Fixtures.consequences())
	OS.remove_logger(_log)
	assert_int(book.taken).is_equal(limit + 1)
	assert_int(_log.errors_containing("still settling after %d rounds" % limit)).is_equal(1)
	assert_int(_log.errors_containing("this is a bug in the quest rules")).is_equal(1)
	assert_int(_log.errors_containing("dropped: csq_test_blow_cover (from loop/%d)" % (limit + 1))).is_equal(1)
	assert_bool(state.has_flag(Fixtures.FLAG_BLOWN)).is_true()


## A fails on the alarm flag, B when A has failed, C when B has failed; A and B have no on_fail. Each
## fail pass uses a fresh view, and another pass follows any pass that failed something, so all three
## fail from one consequence even though the registry lists them C, B, A (M7 review).
func test_quests_failing_in_a_cascade_all_fail() -> void:
	var effects: Array[StoryEffectData] = [Fixtures.effect(StoryEffectData.Type.START_QUEST, Fixtures.CASCADE_A),
			Fixtures.effect(StoryEffectData.Type.START_QUEST, Fixtures.CASCADE_B),
			Fixtures.effect(StoryEffectData.Type.START_QUEST, Fixtures.CASCADE_C)]
	GameState.apply_effects(effects, SOURCE)
	_reset_counts()

	GameState.apply_consequence(&"csq_test_sound_alarm", SOURCE)

	for quest_id: StringName in [Fixtures.CASCADE_A, Fixtures.CASCADE_B, Fixtures.CASCADE_C]:
		assert_str(String(Quests.status(quest_id))).override_failure_message("%s did not fail" % quest_id) 				.is_equal("failed")
	assert_array(Fixtures.choice_trail()).is_equal([[Fixtures.TAG_CASCADE, &"quest_test_cascade_c/failed"]])
	_assert_signals(1, 1)


func test_an_unknown_follow_up_is_reported_and_skipped() -> void:
	var quests := Fixtures.quests()
	quests.find(Fixtures.RECOVERY).on_complete = &"csq_test_missing"
	Quests.registry = quests
	var effects: Array[StoryEffectData] = [Fixtures.effect(StoryEffectData.Type.START_QUEST, Fixtures.RECOVERY),
			Fixtures.effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, Fixtures.RECOVERY, Fixtures.RECOVERED)]
	await assert_error(func() -> void: GameState.apply_effects(effects, SOURCE)).is_push_error(
			"ConsequenceRunner: unknown follow-up consequence 'csq_test_missing' (from "
			+ "'quest_test_recovery/completed'); skipped.")
	assert_str(String(Quests.status(Fixtures.RECOVERY))).is_equal("completed")


func test_apply_effects_takes_the_same_path() -> void:
	var effects: Array[StoryEffectData] = [
		Fixtures.effect(StoryEffectData.Type.GIVE_ITEM, Fixtures.ITEM),
		Fixtures.effect(StoryEffectData.Type.START_QUEST, CASE),
		Fixtures.effect(StoryEffectData.Type.RECORD_APPROACH, CASE, Fixtures.TALK),
		Fixtures.effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, CASE, Fixtures.WITNESS),
		Fixtures.effect(StoryEffectData.Type.COMPLETE_OBJECTIVE, CASE, Fixtures.CONFRONT),
	]
	GameState.apply_effects(effects, &"debug_menu")
	assert_str(String(Quests.status(CASE))).is_equal("completed")
	assert_array(Fixtures.choice_trail()).is_equal([
		[Fixtures.TAG_TALK, Fixtures.FROM_APPROACH],
		[Fixtures.TAG_CLOSED, Fixtures.FROM_COMPLETED],
	])
	assert_bool(GameState.has_item(Fixtures.ITEM)).is_false()
	_assert_signals(1, 1)


func test_world_view_includes_items_and_quests() -> void:
	GameState.apply_consequence(&"csq_test_bundle", SOURCE)
	var view := GameState.world_view()
	assert_bool(view.has_item(Fixtures.ITEM)).is_true()
	assert_str(String(view.quest_status(CASE))).is_equal("active")
	assert_str(String(view.quest_approach(CASE))).is_equal("talk")


## Debug builds print every consequence with its source, the follow-ups included (TDD §8.4.3).
func test_debug_builds_log_every_consequence_and_follow_up() -> void:
	GameState.apply_consequence(&"csq_test_bundle", SOURCE)
	OS.add_logger(_log)
	GameState.apply_consequence(&"csq_test_finish_talk", SOURCE)
	OS.remove_logger(_log)
	if not OS.is_debug_build():
		return
	for line: String in ["[consequence] csq_test_finish_talk from dlg_test_source",
			"[consequence] csq_test_talk_done from quest_test_case/approach",
			"[consequence] csq_test_case_closed from quest_test_case/completed"]:
		assert_int(_log.messages_containing(line)).override_failure_message("not logged: " + line).is_equal(1)


## GameState outside the tree has no Quests (some unit tests): quest effects are reported and skipped,
## the story effects still apply, and nothing crashes.
func test_without_quests_quest_effects_are_reported_and_skipped() -> void:
	var detached := GameStateScript.new()
	detached.consequence_registry = Fixtures.consequences()
	OS.add_logger(_log)
	var applied := detached.apply_consequence(&"csq_test_bundle", SOURCE)
	OS.remove_logger(_log)

	assert_bool(applied).is_true()
	assert_bool(detached.has_flag(Fixtures.FLAG)).is_true()
	assert_bool(detached.has_item(Fixtures.ITEM)).is_true()
	assert_int(_log.errors_containing("but there is no quest book; skipped")).is_equal(2)
	assert_str(String(detached.world_view().quest_status(CASE))).is_equal("inactive")
	assert_str(String(Quests.status(CASE))).override_failure_message("the autoload's book was changed") \
			.is_equal("inactive")
	detached.free()
