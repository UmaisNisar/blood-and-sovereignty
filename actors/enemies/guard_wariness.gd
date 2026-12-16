class_name GuardWariness
extends RefCounted
## A district's wariness across nights (M14 §4G, F4; owner brief OB-2026-11-11 gameplay fun §5 "Patrols react to
## disturbances"): repeated disturbances make the next nights' patrols more watchful, in words, never numbers (Q-51).
##
## - **A disturbance** is something a patrol perceived in its district: an alarm (it saw Adrian, was hit or noticed a
##   feed), a comrade's body it found, or violence it witnessed. Each kind counts once per night (two guards alarmed
##   by the same fight are one alarm), so a night holds at most three. Recorded by the Guard (`record`).
## - **The level for a night** comes only from the nights before it (a disturbance never changes tonight's patrols,
##   which were set when the place was entered), within MEMORY_NIGHTS: no disturbance, CALM; one, UNEASY; two or more,
##   WATCHFUL. Quiet nights let it die down by themselves. Deterministic; no dawn step needed.
## - **State** is three pairs of StoryState counters per district (the three most recent disturbed nights and the
##   kinds seen on each), saved with the story: additive, so a version-7 save without them loads CALM. Counters, not
##   flags, because only code reads them (the guards, the journal); content gates on its own flags.
##
## The tuning each level gives a guard is on the Guard (its "Wariness" exports); the words are here.

enum Level { CALM, UNEASY, WATCHFUL }
## What was perceived, as bits of the night's mask.
enum Kind { ALARM = 1, BODY = 2, VIOLENCE = 4 }

## The slice's one district (NB §1, the Lowtown Docks), by the map's and Factions' district id (review S4). A guard with
## an empty district records nothing (the demo). Its counters are `wary_dist_lowtown_*`.
const LOWTOWN := &"dist_lowtown"
## Nights after a disturbed night during which it still counts: a disturbance on night N counts on N+1 .. N+2.
const MEMORY_NIGHTS := 2
## Disturbed nights remembered (enough for MEMORY_NIGHTS and tonight).
const SLOTS := 3
const NIGHT_COUNTER := "wary_%s_night_%d"
const KINDS_COUNTER := "wary_%s_kinds_%d"
## What the journal says of a district at each level (none at CALM). Words only.
const WORDS: Dictionary[Level, String] = {
	Level.UNEASY: "Sable's men on the quay are uneasy since the last trouble. They look twice at a stranger.",
	Level.WATCHFUL: "The quay is on edge after more than one disturbance. Sable's men stop and glance behind them as they walk.",
}


## The level on `night` from `nights` (disturbed nights) and `kinds` (their masks, same order). Pure.
static func level_for(nights: Array[int], kinds: Array[int], night: int) -> Level:
	var count: int = 0
	for i: int in mini(nights.size(), kinds.size()):
		var when: int = nights[i]
		if when > 0 and when < night and night - when <= MEMORY_NIGHTS:
			count += _bits(kinds[i])
	if count >= 2:
		return Level.WATCHFUL
	return Level.UNEASY if count == 1 else Level.CALM


## `district`'s level tonight, from `store` (GameState, or a test double with get_counter, add_to_counter, get_night).
static func level(district: StringName, store: Object = null) -> Level:
	if district.is_empty():
		return Level.CALM
	var source: Object = store if store != null else _game_state()
	if source == null:
		return Level.CALM
	var nights: Array[int] = []
	var kinds: Array[int] = []
	for i: int in SLOTS:
		nights.append(int(source.call(&"get_counter", _night_id(district, i))))
		kinds.append(int(source.call(&"get_counter", _kinds_id(district, i))))
	return level_for(nights, kinds, int(source.call(&"get_night")))


## The journal's words for `district` now ("" when calm).
static func words(district: StringName, store: Object = null) -> String:
	return WORDS.get(level(district, store), "")


## Records a disturbance of `kind` in `district` tonight. True when it was new news for tonight (a kind already seen
## tonight changes nothing).
static func record(district: StringName, kind: Kind, store: Object = null) -> bool:
	if district.is_empty():
		return false
	var source: Object = store if store != null else _game_state()
	if source == null:
		return false
	var night: int = int(source.call(&"get_night"))
	if night <= 0:
		return false
	var slot: int = -1
	for i: int in SLOTS:
		if int(source.call(&"get_counter", _night_id(district, i))) == night:
			slot = i
	if slot < 0:
		# A new disturbed night: shift the older ones down (the oldest is forgotten) and use the first slot.
		for i: int in range(SLOTS - 1, 0, -1):
			_write(source, _night_id(district, i), int(source.call(&"get_counter", _night_id(district, i - 1))))
			_write(source, _kinds_id(district, i), int(source.call(&"get_counter", _kinds_id(district, i - 1))))
		_write(source, _night_id(district, 0), night)
		_write(source, _kinds_id(district, 0), 0)
		slot = 0
	var mask: int = int(source.call(&"get_counter", _kinds_id(district, slot)))
	if mask & kind:
		return false
	_write(source, _kinds_id(district, slot), mask | kind)
	return true


static func _night_id(district: StringName, slot: int) -> StringName:
	return StringName(NIGHT_COUNTER % [district, slot])


static func _kinds_id(district: StringName, slot: int) -> StringName:
	return StringName(KINDS_COUNTER % [district, slot])


## Counters only add: set one by adding the difference.
static func _write(source: Object, id: StringName, value: int) -> void:
	var now: int = int(source.call(&"get_counter", id))
	if now != value:
		source.call(&"add_to_counter", id, value - now)


static func _bits(mask: int) -> int:
	var count: int = 0
	for kind: int in [Kind.ALARM, Kind.BODY, Kind.VIOLENCE]:
		if mask & kind:
			count += 1
	return count


static func _game_state() -> Object:
	var loop := Engine.get_main_loop() as SceneTree
	return loop.root.get_node_or_null(^"GameState") if loop != null else null
