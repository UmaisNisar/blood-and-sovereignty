extends Node
## Story state (TDD §7, §8.4.2): flags, counters, items, named NPCs' attitudes, the choice record and the
## night number. Rules live in pure classes (ConditionEvaluator, ConsequenceApplier); this autoload owns
## the one StoryState and is the only way to change it. M5 plan D4–D6. Since M7 it is also the single
## entry point for quest effects: apply_consequence() and apply_effects() pass them to the Quests
## autoload's book and run the follow-ups (ConsequenceRunner, M7 plan D1). Since M11 every change carries one
## StoryContext (the Roster and Factions, looked up once per change, plan F5), and every consequence bundle it
## applies, follow-ups included, is queued with Factions, which applies its political parts at dawn (TDD §8.4.3).
## No class_name: an autoload's script must not declare its autoload name.
##
## `changed` is sent once per call that really changed something: setting a flag that is already set
## sends nothing, and a consequence with several effects sends one signal after the last.

## Any story state changed. PresenceCondition and other readers re-check on it.
signal changed
## A choice tag was recorded (M10 plan E4): sent once per tag, by every path that records one
## (record_choice, a consequence and its follow-ups, apply_effects), after `changed`. The Roster's loyalty
## rules listen. Loading a save restores the record without sending it: that is history, not a new choice.
signal choice_recorded(tag: StringName, source: StringName)

## The `Quests` autoload's script, for a typed lookup that survives its absence (some unit tests run
## GameState outside the tree): quest effects are then reported and skipped.
const QuestsScript := preload("res://systems/quests/quest_manager.gd")
## The `Headquarters` autoload's script (M9), looked up the same way: reset() resets the HQ too.
const HeadquartersScript := preload("res://systems/headquarters/headquarters.gd")
## The `NightCycle` autoload (M9) is looked up by path and reset by name, not through its script: it reads
## and changes story state (consequences, the world view), so a preload here would make the two scripts
## load each other.
const NIGHT_CYCLE_PATH := ^"/root/NightCycle"
## The `Roster` autoload (M10), reset by name for the same reason: it reads story state.
const ROSTER_PATH := ^"/root/Roster"
## The `Factions` autoload (M11), likewise: it reads story state and applies consequences at dawn.
const FACTIONS_PATH := ^"/root/Factions"

## The save section's keys (TDD §6.2, §8.4.2).
const KEY_FLAGS := "flags"
const KEY_COUNTERS := "counters"
const KEY_ITEMS := "items"
const KEY_ATTITUDES := "attitudes"
const KEY_CHOICES := "choices"
const KEY_NIGHT := "night"

## The highest night GameState accepts, from set_night() or a save. Far beyond the game's length (nights
## run in the dozens), low enough that a corrupt or tampered night is refused instead of loaded.
const MAX_NIGHT := 99999
## A counter must fit a 64-bit int (written this way: the literal 2^63 does not parse as an int).
const COUNTER_MIN := -9223372036854775807 - 1
const COUNTER_MAX := 9223372036854775807
## 2^63 as a float, the first float that int() can't hold. Floats from -2^63 up to (not including) this
## convert exactly.
const _INT_LIMIT_FLOAT := 9223372036854775808.0

## Injected by tests; loaded from ConsequenceRegistry.PATH on first use otherwise. Content, not state:
## reset() keeps it.
var consequence_registry: ConsequenceRegistry = null

var _state := StoryState.new()


func has_flag(id: StringName) -> bool:
	return _state.has_flag(id)


func set_flag(id: StringName) -> void:
	if _is_id(id, "set_flag"):
		_mutate(_state.set_flag.bind(id))


func clear_flag(id: StringName) -> void:
	if _is_id(id, "clear_flag"):
		_mutate(_state.clear_flag.bind(id))


func get_counter(id: StringName) -> int:
	return _state.get_counter(id)


func add_to_counter(id: StringName, amount: int) -> void:
	if _is_id(id, "add_to_counter"):
		_mutate(_state.add_to_counter.bind(id, amount))


## Evidence and key items, held or not (Q-20, M7 plan §2). Content changes them only through GIVE_ITEM and
## TAKE_ITEM effects; these setters are for the save loader, the debug menu and tests.
func has_item(id: StringName) -> bool:
	return _state.has_item(id)


func add_item(id: StringName) -> void:
	if _is_id(id, "add_item"):
		_mutate(_state.add_item.bind(id))


func remove_item(id: StringName) -> void:
	if _is_id(id, "remove_item"):
		_mutate(_state.remove_item.bind(id))


## The character's attitude, or Attitude.DEFAULT when none is recorded.
func get_attitude(character_id: StringName) -> StringName:
	return _state.get_attitude(character_id)


## Fails loudly for an attitude outside Attitude.ALL.
func set_attitude(character_id: StringName, attitude: StringName) -> void:
	if not _is_id(character_id, "set_attitude"):
		return
	if not Attitude.is_valid(attitude):
		push_error("GameState.set_attitude(%s): '%s' is not an attitude; nothing changed."
				% [character_id, attitude])
		return
	_mutate(_state.set_attitude.bind(character_id, attitude))


func has_choice(tag: StringName) -> bool:
	return _state.has_choice(tag)


## Records `tag` with its `source` and the current night.
func record_choice(tag: StringName, source: StringName) -> void:
	if _is_id(tag, "record_choice"):
		_mutate(_state.record_choice.bind(tag, source))
		choice_recorded.emit(tag, source)


## Each entry: {"tag": StringName, "source": StringName, "night": int}, oldest first. A copy.
func get_choices() -> Array[Dictionary]:
	return _state.choices()


func get_night() -> int:
	return _state.get_night()


func set_night(night: int) -> void:
	if night < 0 or night > MAX_NIGHT:
		push_error("GameState.set_night(%d): the night must be 0 to %d; nothing changed." % [night, MAX_NIGHT])
		return
	_mutate(_state.set_night.bind(night))


## A read-only snapshot for ConditionEvaluator: story state and, when `Quests` exists, quest state; the
## recruits and the intelligence tiers from the StoryContext's Roster and Factions.
func world_view() -> WorldView:
	return WorldView.from_state(_state, _quest_book(), story_context())


## The managers a change reaches (M11 plan F5): the `Roster` and `Factions` autoloads, either null when it
## isn't in the tree. Built fresh for each change, so a test that swaps an autoload is seen at once.
func story_context() -> StoryContext:
	if not is_inside_tree():
		return StoryContext.new()
	return StoryContext.new(get_node_or_null(ROSTER_PATH), get_node_or_null(FACTIONS_PATH))


## The registered consequence `id`, or null (Factions resolves its queue with it, M11). Reports nothing.
func find_consequence(id: StringName) -> ConsequenceData:
	var registry := _get_consequence_registry()
	return registry.find(id) if registry != null else null


## The consequence registry (injected, or loaded on first use), or null without one (Factions checks queued
## ids in a save against it, M11).
func get_consequence_registry() -> ConsequenceRegistry:
	return _get_consequence_registry()


## Applies the consequence `id` from the registry, then everything it sets off (M5 plan D6, M7 plan D1;
## the order is ConsequenceRunner's). Returns false, with an error, when the id is unknown. Sends
## `changed` once if story state changed, and has `Quests` send its own once if quest state did. Debug
## builds log the id and `source`, and every follow-up with its own.
func apply_consequence(id: StringName, source: StringName) -> bool:
	var registry := _get_consequence_registry()
	if registry == null:
		return false
	var consequence := registry.find(id)
	if consequence == null:
		push_error("GameState.apply_consequence(): unknown consequence '%s' (from '%s'); nothing changed."
				% [id, source])
		return false
	if OS.is_debug_build():
		print("[consequence] %s from %s" % [id, source])
	_run(consequence.story_effects, id, source, registry, consequence)
	return true


## Applies `effects` as one change, exactly as a consequence's would be (M7 plan D1, D9): for the debug
## menu and tests. Debug builds log each effect with `source`.
func apply_effects(effects: Array[StoryEffectData], source: StringName) -> void:
	if OS.is_debug_build():
		print("[effects] %s from %s" % [ConsequenceRunner.describe_effects(effects), source])
	_run(effects, StringName("effects from %s" % source), source, _get_consequence_registry())


## Back to a new game's story state: this state and, when the Quests autoload exists, quest state too
## (lead decision, M7 review), and, when the
## Headquarters and NightCycle autoloads exist, the HQ's resources and facilities and the opening night (M9
## plan D2, D9), and, when the Roster exists, every recruit (M10), and, when Factions exists, the political
## world and its queue (M11). Each manager sends its own signal once if it changed. Loading a save never
## calls this:
## load_save_data() clears only GameState's own state, so the quests, HQ and night SaveManager loads
## after it are kept.
func reset() -> void:
	_mutate(_state.clear)
	NpcTalkMemory.forget_recent()  # M14 review: "just talked" belongs to one stretch of play, never to a new game
	var quests := _quests()
	if quests != null:
		quests.reset()
	var headquarters: HeadquartersScript = get_node_or_null(^"/root/Headquarters") as HeadquartersScript \
			if is_inside_tree() else null
	if headquarters != null:
		headquarters.reset()
	var night_cycle: Node = get_node_or_null(NIGHT_CYCLE_PATH) if is_inside_tree() else null
	if night_cycle != null and night_cycle.has_method(&"reset"):
		night_cycle.call(&"reset")
	var roster: Node = get_node_or_null(ROSTER_PATH) if is_inside_tree() else null
	if roster != null and roster.has_method(&"reset"):
		roster.call(&"reset")
	var factions: Node = get_node_or_null(FACTIONS_PATH) if is_inside_tree() else null
	if factions != null and factions.has_method(&"reset"):
		factions.call(&"reset")


## TDD §6.3. The `game_state` save section (TDD §6.2, §8.4.2): ids as Strings, flags and items sorted so
## the same state always writes the same file.
func to_save_data() -> Dictionary:
	var counters: Dictionary = {}
	var stored_counters := _state.counters()
	for id: StringName in stored_counters:
		counters[String(id)] = stored_counters[id]
	var attitudes: Dictionary = {}
	var stored_attitudes := _state.attitudes()
	for id: StringName in stored_attitudes:
		attitudes[String(id)] = String(stored_attitudes[id])
	var choices: Array = []
	for entry: Dictionary in _state.choices():
		choices.append({"tag": String(entry["tag"]), "source": String(entry["source"]), "night": entry["night"]})
	return {
		KEY_FLAGS: _sorted_strings(_state.flag_ids()),
		KEY_COUNTERS: counters,
		KEY_ITEMS: _sorted_strings(_state.item_ids()),
		KEY_ATTITUDES: attitudes,
		KEY_CHOICES: choices,
		KEY_NIGHT: _state.get_night(),
	}


## Clears GameState's own state (never Quests', which SaveManager loads separately), then reads `data` as
## written by to_save_data(), after a JSON round trip (numbers come back as floats). A missing key reads
## as empty; an entry of the wrong shape is reported and skipped, so one bad entry doesn't lose the rest
## of the save. Sends `changed` once if the state differs afterwards.
func load_save_data(data: Dictionary) -> void:
	var before := to_save_data()
	_state.clear()
	NpcTalkMemory.forget_recent()  # M14 review: nor to a loaded one (talked_recently is never saved)
	for id: Variant in _array_at(data, KEY_FLAGS):
		if _is_text(id, "a flag"):
			_state.set_flag(StringName(id))
	for id: Variant in _array_at(data, KEY_ITEMS):
		if _is_text(id, "an item"):
			_state.add_item(StringName(id))
	var counters := _dictionary_at(data, KEY_COUNTERS)
	for id: Variant in counters:
		if _is_text(id, "a counter") \
				and _is_whole_number(counters[id], COUNTER_MIN, COUNTER_MAX, "counter '%s'" % id):
			_state.add_to_counter(StringName(id), int(counters[id]))
	var attitudes := _dictionary_at(data, KEY_ATTITUDES)
	for id: Variant in attitudes:
		var attitude: Variant = attitudes[id]
		if not _is_text(id, "an attitude's character") or not _is_text(attitude, "an attitude"):
			continue
		if not Attitude.is_valid(StringName(attitude)):
			push_error("GameState.load_save_data(): '%s' is not an attitude (for '%s'); skipped." % [attitude, id])
			continue
		_state.set_attitude(StringName(id), StringName(attitude))
	for entry: Variant in _array_at(data, KEY_CHOICES):
		_load_choice(entry)
	var night: Variant = data.get(KEY_NIGHT, 0)
	if _is_whole_number(night, 0, MAX_NIGHT, "the night"):
		_state.set_night(int(night))
	if to_save_data() != before:
		changed.emit()


## Runs the effects and their follow-ups, then sends each manager's signal once if its state changed, then
## choice_recorded for each tag recorded on the way (the record only grows during a run), oldest first.
## Given the `consequence` the effects come from, it runs as a bundle (queued with Factions, M11).
func _run(effects: Array[StoryEffectData], label: StringName, source: StringName,
		registry: ConsequenceRegistry, consequence: ConsequenceData = null) -> void:
	var quests := _quests()
	var book: QuestBook = quests.book() if quests != null else null
	var revision := _state.get_revision()
	var book_revision: int = book.get_revision() if book != null else 0
	var choices_before := _state.choices().size()
	var context := story_context()
	if consequence != null:
		ConsequenceRunner.run_consequence(consequence, source, _state, book, registry, context)
	else:
		ConsequenceRunner.run_effects(effects, label, source, _state, book, registry, context)
	if _state.get_revision() != revision:
		changed.emit()
	if book != null and book.get_revision() != book_revision:
		quests.notify_changed()
	var recorded := _state.choices()
	for index: int in range(choices_before, recorded.size()):
		choice_recorded.emit(recorded[index]["tag"], recorded[index]["source"])


## The `Quests` autoload, or null when it doesn't exist (GameState outside the tree, in some unit tests).
func _quests() -> QuestsScript:
	if not is_inside_tree():
		return null
	return get_node_or_null(^"/root/Quests") as QuestsScript


func _quest_book() -> QuestBook:
	var quests := _quests()
	return quests.book() if quests != null else null


## Runs `change` on the state and sends `changed` once if the state's revision moved.
func _mutate(change: Callable) -> void:
	var revision := _state.get_revision()
	change.call()
	if _state.get_revision() != revision:
		changed.emit()


func _is_id(id: StringName, method: String) -> bool:
	if id.is_empty():
		push_error("GameState.%s(): empty id; nothing changed." % method)
		return false
	return true


func _get_consequence_registry() -> ConsequenceRegistry:
	if consequence_registry == null:
		if not ResourceLoader.exists(ConsequenceRegistry.PATH):
			push_error("GameState: no consequence registry at '%s'." % ConsequenceRegistry.PATH)
			return null
		consequence_registry = load(ConsequenceRegistry.PATH) as ConsequenceRegistry
		if consequence_registry == null:
			push_error("GameState: '%s' is not a ConsequenceRegistry." % ConsequenceRegistry.PATH)
	return consequence_registry


## One choice entry, kept at its saved night: the record is history, restored as written.
func _load_choice(entry: Variant) -> void:
	if not entry is Dictionary:
		push_error("GameState.load_save_data(): a choice entry is not a dictionary; skipped.")
		return
	var choice: Dictionary = entry
	var tag: Variant = choice.get("tag")
	var source: Variant = choice.get("source", "")
	var night: Variant = choice.get("night", 0)
	if not _is_text(tag, "a choice tag") \
			or not _is_whole_number(night, 0, MAX_NIGHT, "the night of choice '%s'" % tag):
		return
	# The source may be empty (a choice recorded with no source), but it must be text.
	if not (source is String or source is StringName):
		push_error("GameState.load_save_data(): the source of choice '%s' is not a string; skipped." % tag)
		return
	_state.record_choice_at(StringName(tag), StringName(source), int(night))


static func _sorted_strings(ids: Array[StringName]) -> Array[String]:
	var strings: Array[String] = []
	for id: StringName in ids:
		strings.append(String(id))
	strings.sort()
	return strings


static func _array_at(data: Dictionary, key: String) -> Array:
	var value: Variant = data.get(key, [])
	if value is Array:
		return value
	push_error("GameState.load_save_data(): '%s' is not a list; skipped." % key)
	return []


static func _dictionary_at(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key, {})
	if value is Dictionary:
		return value
	push_error("GameState.load_save_data(): '%s' is not a dictionary; skipped." % key)
	return {}


## A non-empty String or StringName (JSON gives Strings; an unsaved dictionary may hold StringNames).
static func _is_text(value: Variant, what: String) -> bool:
	if (value is String or value is StringName) and not String(value).is_empty():
		return true
	push_error("GameState.load_save_data(): %s is not a non-empty string; skipped." % what)
	return false


## An int from `low` to `high`, or a float that is exactly such an int (JSON reads every number as a float,
## TDD §6.1). Infinity, NaN, fractions and anything int() can't hold are refused, so the caller's int()
## is always exact.
static func _is_whole_number(value: Variant, low: int, high: int, what: String) -> bool:
	if value is float:
		var number: float = value
		if not is_finite(number) or number != floorf(number):
			push_error("GameState.load_save_data(): %s is not a whole number; skipped." % what)
			return false
		if number < -_INT_LIMIT_FLOAT or number >= _INT_LIMIT_FLOAT:
			push_error("GameState.load_save_data(): %s (%s) is outside %d to %d; skipped." % [what, number, low, high])
			return false
	elif not value is int:
		push_error("GameState.load_save_data(): %s is not a whole number; skipped." % what)
		return false
	var whole := int(value)
	if whole < low or whole > high:
		push_error("GameState.load_save_data(): %s (%d) is outside %d to %d; skipped." % [what, whole, low, high])
		return false
	return true
