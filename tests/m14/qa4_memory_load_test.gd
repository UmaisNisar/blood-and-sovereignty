extends GdUnitTestSuite
## QA M14 addendum 4 (H3; the review's `forget_recent` on a load): "just talked" belongs to one stretch of play. A save
## written right after a talk and loaded at once has the same talk count, so only the load's own forgetting keeps the
## loaded game from greeting Adrian as if he had just walked away (the QA mutant that drops the call in
## GameState.load_save_data survived every other suite).

const WHO := &"char_qa_memory_load"

var _now: float = 100.0


func before_test() -> void:
	GameState.reset()
	NpcTalkMemory.forget_recent()
	NpcTalkMemory.clock = func() -> float: return _now


func after_test() -> void:
	NpcTalkMemory.clock = Callable()
	NpcTalkMemory.forget_recent()
	GameState.reset()


func test_a_load_right_after_a_talk_does_not_remember_it_as_recent() -> void:
	NpcTalkMemory.record_end(WHO)  # a talk ends, as an NpcHook records it: one more talk, ended now
	assert_bool(NpcTalkMemory.talked_recently(WHO)).is_true()
	var saved: Dictionary = GameState.to_save_data()
	_now += 1.0
	GameState.load_save_data(saved)
	assert_int(NpcTalkMemory.talks(WHO)).is_equal(1)  # the count is story state and comes back
	assert_bool(NpcTalkMemory.talked_recently(WHO)).is_false()
