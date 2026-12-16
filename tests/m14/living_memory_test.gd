extends GdUnitTestSuite
## M14 addendum 4 (H3; agent L): conversation memory. A talk counts when its conversation ends, through the NpcHook
## that opened it (the real play path: the hook's request, the box's `dialogue_started` and `dialogue_ended`), into
## the saved StoryState counter `talks_<character id>`; `story.talks_with` reads it and `story.talked_recently` is true
## under 20 s after the end, unsaved (false after a reset or a load to an earlier count). Only a person's talk counts.
## The dialogue box is stood in for by answering `npc_talk_requested` with `dialogue_started`, as DialogueBox.open does.

const NPC_SCENE := "res://actors/npcs/npc.tscn"
const WHO := &"char_living_test"

var _now: float = 100.0
var _requests: Array[StringName] = []
## The character whose conversation the stand-in box has open.
var _open: StringName = &""


func before_test() -> void:
	GameState.reset()
	NpcTalkMemory.forget_recent()
	NpcTalkMemory.clock = func() -> float: return _now
	_requests.clear()
	_open = &""
	EventBus.npc_talk_requested.connect(_on_requested)


func after_test() -> void:
	EventBus.npc_talk_requested.disconnect(_on_requested)
	NpcTalkMemory.clock = Callable()
	NpcTalkMemory.forget_recent()
	GameState.reset()


func test_a_talk_counts_when_it_ends_through_the_npc_hook() -> void:
	var npc := _npc(WHO)
	var bridge := StoryBridge.new()
	assert_int(bridge.talks_with(String(WHO))).is_equal(0)
	npc.get_hook().interact(npc)
	assert_array(_requests).contains_exactly([WHO])
	assert_bool(npc.get_hook().is_talking()).is_true()
	# During the talk it counts the ones before it.
	assert_int(bridge.talks_with(String(WHO))).is_equal(0)
	assert_bool(bridge.talked_recently(String(WHO))).is_false()
	_close()
	assert_int(GameState.get_counter(&"talks_char_living_test")).is_equal(1)
	assert_int(bridge.talks_with(String(WHO))).is_equal(1)
	assert_bool(bridge.talked_recently(String(WHO))).is_true()
	npc.get_hook().interact(npc)
	_close()
	assert_int(bridge.talks_with(String(WHO))).is_equal(2)
	npc.free()


func test_recently_means_under_twenty_seconds_and_is_never_saved() -> void:
	var npc := _npc(WHO)
	npc.get_hook().interact(npc)
	_close()
	var bridge := StoryBridge.new()
	_now += NpcTalkMemory.RECENT_SECONDS - 0.5
	assert_bool(bridge.talked_recently(String(WHO))).is_true()
	_now += 1.0
	assert_bool(bridge.talked_recently(String(WHO))).is_false()
	# A new game (or a load to before that talk) holds no memory of it, even at once.
	npc.get_hook().interact(npc)
	_close()
	assert_bool(bridge.talked_recently(String(WHO))).is_true()
	GameState.reset()
	assert_bool(bridge.talked_recently(String(WHO))).is_false()
	assert_int(bridge.talks_with(String(WHO))).is_equal(0)
	# The count itself is story state: it goes into the save, and back.
	GameState.add_to_counter(NpcTalkMemory.counter_id(WHO), 3)
	var saved: Dictionary = GameState.to_save_data()
	GameState.reset()
	GameState.load_save_data(saved)
	assert_int(bridge.talks_with(String(WHO))).is_equal(3)
	assert_bool(bridge.talked_recently(String(WHO))).is_false()
	npc.free()


func test_only_its_own_conversation_and_only_a_person_count() -> void:
	var npc := _npc(WHO)
	# Another character's conversation ending is not this one's.
	EventBus.dialogue_started.emit(&"char_someone_else")
	EventBus.dialogue_ended.emit(&"char_someone_else")
	assert_int(NpcTalkMemory.talks(WHO)).is_equal(0)
	# An object's hook (a letter on a desk) opens a conversation but is no talk.
	var letter := NpcHook.new()
	letter.character_id = &"char_letter_writer"
	letter.dialogue = Resource.new()
	add_child(letter)
	letter.interact(letter)
	assert_bool(letter.is_talking()).is_true()
	_close()
	assert_bool(letter.is_talking()).is_false()
	assert_int(NpcTalkMemory.talks(&"char_letter_writer")).is_equal(0)
	# Unless the builder says it is one (the grate is a talk with Bram).
	letter.counts_as_talk = true
	letter.interact(letter)
	_close()
	assert_int(NpcTalkMemory.talks(&"char_letter_writer")).is_equal(1)
	letter.free()
	npc.free()


func test_the_bridge_lists_the_two_reads() -> void:
	assert_array(StoryBridge.METHODS).contains([&"talks_with", &"talked_recently"])


func _npc(id: StringName) -> Npc:
	var npc := (load(NPC_SCENE) as PackedScene).instantiate() as Npc
	var character := CharacterData.new()
	character.id = id
	npc.character = character
	npc.dialogue = Resource.new()
	add_child(npc)
	return npc


func _close() -> void:
	var id: StringName = _open
	_open = &""
	EventBus.dialogue_ended.emit(id)


func _on_requested(character_id: StringName, _dialogue: Resource, _start: String) -> void:
	if not _open.is_empty():
		return  # the box ignores a request while open
	_requests.append(character_id)
	_open = character_id
	EventBus.dialogue_started.emit(character_id)
