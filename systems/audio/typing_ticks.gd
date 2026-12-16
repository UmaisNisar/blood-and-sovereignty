class_name TypingTicks
extends RefCounted
## The soft tick while a dialogue line types (M14 E9; owner: "pleasant, not irritating", never loud or
## repetitive). The dialogue box tells it which characters each frame revealed; it decides when to tick:
## - only letters and digits count: spaces and punctuation never tick (a pause in speech stays quiet);
## - the first counted character of a line ticks, then one tick per CHARACTERS_PER_TICK counted characters, and
##   never sooner than MIN_GAP_MS after the last tick, so at most one tick a frame however many characters it
##   revealed;
## - nothing after `stop()` (the line completed or was skipped) until `start()` begins the next line.
## The variations take turns in the sound's content (round robin, no randomness); the "Text sounds" setting is the
## Audio autoload's (it skips AudioIds.TEXT_TICK while off). It plays through `play_sfx` like UiSounds, never
## positional.
##
## Testing seam: `audio` is the `Audio` autoload unless a test sets a Node with `play_sfx(id)`.

const CHARACTERS_PER_TICK := 3
const MIN_GAP_MS := 60.0

## Injected by tests. Unset: the `Audio` autoload.
var audio: Node = null

var _active: bool = false
## Counted characters since the last tick; starts full so a line's first letter ticks.
var _since_tick: int = CHARACTERS_PER_TICK
var _last_tick_ms: float = -INF
var _ticks: int = 0


## Whether `character` (one character) is spoken: a letter (any script with case) or a digit.
static func is_voiced(character: String) -> bool:
	if character.is_empty():
		return false
	return character.to_lower() != character.to_upper() or (character >= "0" and character <= "9")


## A new line begins typing.
func start() -> void:
	_active = true
	_since_tick = CHARACTERS_PER_TICK
	_last_tick_ms = -INF


## The line is complete or was skipped: no more ticks until `start()`.
func stop() -> void:
	_active = false


## `text`'s characters from index `shown_before` to `shown_now` (exclusive) became visible at `now_ms` (the
## line's own typing time). Returns whether it ticked.
func reveal(text: String, shown_before: int, shown_now: int, now_ms: float) -> bool:
	if not _active:
		return false
	var voiced: int = 0
	for index: int in range(maxi(shown_before, 0), mini(shown_now, text.length())):
		if is_voiced(text[index]):
			voiced += 1
	_since_tick += voiced
	if voiced == 0 or _since_tick < CHARACTERS_PER_TICK or now_ms - _last_tick_ms < MIN_GAP_MS:
		return false
	_since_tick = 0
	_last_tick_ms = now_ms
	_ticks += 1
	_play()
	return true


## Ticks requested since this helper was made (a test hook).
func tick_count() -> int:
	return _ticks


func _play() -> void:
	var target: Node = audio
	if target == null:
		var tree := Engine.get_main_loop() as SceneTree
		target = tree.root.get_node_or_null(^"Audio") if tree != null else null
	if target != null:
		target.call(&"play_sfx", AudioIds.TEXT_TICK)
