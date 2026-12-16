class_name NpcTalkMemory
extends RefCounted
## Conversation memory (M14 addendum 4, H3; plan §4D "Contracts"): how many conversations Adrian has finished with
## each character, and whether the last one ended moments ago. Read by dialogue through the StoryBridge
## (`story.talks_with`, `story.talked_recently`); written by an NpcHook when its conversation closes.
##
## - The count is the StoryState counter `talks_<character id>` (GameState), so it is saved with the story and needs
##   no save section of its own. It goes up when a conversation ends, so during a talk it counts the ones before it.
## - "Recently" is real time since that end, under RECENT_SECONDS, held here (static, never saved). It also requires
##   the count to be what it was then: after a load to an earlier story or a New Game it is false, not a stale memory.

const COUNTER_PREFIX := "talks_"
## Seconds after a talk ends during which it counts as recent.
const RECENT_SECONDS := 20.0

## character id -> [seconds at the end, the count after it].
static var _ended: Dictionary[StringName, Array] = {}
## `func() -> float`, seconds now; tests replace it. Unset: the engine's ticks.
static var clock: Callable = Callable()


## The counter that holds `character`'s talk count.
static func counter_id(character: StringName) -> StringName:
	return StringName(COUNTER_PREFIX + String(character))


## Conversations with `character` finished so far.
static func talks(character: StringName) -> int:
	if character.is_empty():
		return 0
	return GameState.get_counter(counter_id(character))


## Records the end of a conversation with `character`: one more talk, ended now.
static func record_end(character: StringName) -> void:
	if character.is_empty():
		return
	GameState.add_to_counter(counter_id(character), 1)
	_ended[character] = [_now(), talks(character)]


## True when the last conversation with `character` ended under RECENT_SECONDS ago (and the story still holds it).
static func talked_recently(character: StringName) -> bool:
	if not _ended.has(character):
		return false
	var entry: Array = _ended[character]
	return _now() - float(entry[0]) < RECENT_SECONDS and talks(character) == int(entry[1])


## Forgets every recent talk (tests).
static func forget_recent() -> void:
	_ended.clear()


static func _now() -> float:
	if clock.is_valid():
		return float(clock.call())
	return Time.get_ticks_msec() / 1000.0
