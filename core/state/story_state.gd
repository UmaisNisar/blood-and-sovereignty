class_name StoryState
extends RefCounted
## The plain story state GameState owns (TDD §7, §8.4.2): no nodes, no resources, so rules and tests can
## use it directly. GameState is its only long-lived owner.
##
## Plain data with no validation: GameState and ConsequenceApplier check ids and attitudes before they
## call in. Every mutator that really changes something bumps `get_revision()`, so the owner can tell
## whether to send its `changed` signal without comparing snapshots.

## Set flags and held items, as sets (id -> true).
var _flags: Dictionary[StringName, bool] = {}
var _items: Dictionary[StringName, bool] = {}
## Counter id -> value. A counter at 0 is erased, so "never touched" and "back to 0" read and save alike.
var _counters: Dictionary[StringName, int] = {}
## Character id -> attitude. Attitude.DEFAULT is erased for the same reason.
var _attitudes: Dictionary[StringName, StringName] = {}
## {"tag": StringName, "source": StringName, "night": int}, oldest first. A record, so a tag chosen twice
## appears twice.
var _choices: Array[Dictionary] = []
var _night: int = 0
var _revision: int = 0


## Bumped by every call that changed something. Only compared, never saved.
func get_revision() -> int:
	return _revision


func is_empty() -> bool:
	return _flags.is_empty() and _items.is_empty() and _counters.is_empty() and _attitudes.is_empty() \
			and _choices.is_empty() and _night == 0


## Back to a new game's state.
func clear() -> void:
	if is_empty():
		return
	_flags.clear()
	_items.clear()
	_counters.clear()
	_attitudes.clear()
	_choices.clear()
	_night = 0
	_revision += 1


func has_flag(id: StringName) -> bool:
	return _flags.has(id)


func set_flag(id: StringName) -> void:
	if not _flags.has(id):
		_flags[id] = true
		_revision += 1


func clear_flag(id: StringName) -> void:
	if _flags.erase(id):
		_revision += 1


## The set flags, in the order they were set. A copy.
func flag_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_flags.keys())
	return ids


func get_counter(id: StringName) -> int:
	return _counters.get(id, 0)


func add_to_counter(id: StringName, amount: int) -> void:
	if amount == 0:
		return
	var value: int = get_counter(id) + amount
	if value == 0:
		_counters.erase(id)
	else:
		_counters[id] = value
	_revision += 1


## Counter id -> value, without the counters at 0. A copy.
func counters() -> Dictionary[StringName, int]:
	return _counters.duplicate()


func has_item(id: StringName) -> bool:
	return _items.has(id)


func add_item(id: StringName) -> void:
	if not _items.has(id):
		_items[id] = true
		_revision += 1


func remove_item(id: StringName) -> void:
	if _items.erase(id):
		_revision += 1


## The held items, in the order they were added. A copy.
func item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(_items.keys())
	return ids


func get_attitude(character_id: StringName) -> StringName:
	return _attitudes.get(character_id, Attitude.DEFAULT)


## `attitude` must be in Attitude.ALL; the caller checks.
func set_attitude(character_id: StringName, attitude: StringName) -> void:
	if get_attitude(character_id) == attitude:
		return
	if attitude == Attitude.DEFAULT:
		_attitudes.erase(character_id)
	else:
		_attitudes[character_id] = attitude
	_revision += 1


## Character id -> attitude, for the characters not at Attitude.DEFAULT. A copy.
func attitudes() -> Dictionary[StringName, StringName]:
	return _attitudes.duplicate()


func has_choice(tag: StringName) -> bool:
	for entry: Dictionary in _choices:
		if entry["tag"] == tag:
			return true
	return false


## Adds `tag` to the record with its `source` and the current night.
func record_choice(tag: StringName, source: StringName) -> void:
	record_choice_at(tag, source, _night)


## Adds `tag` with the night it was made on, for restoring a saved record.
func record_choice_at(tag: StringName, source: StringName, night: int) -> void:
	_choices.append({"tag": tag, "source": source, "night": night})
	_revision += 1


## The choice record, oldest first. A deep copy.
func choices() -> Array[Dictionary]:
	return _choices.duplicate(true)


func get_night() -> int:
	return _night


func set_night(night: int) -> void:
	if night != _night:
		_night = night
		_revision += 1
