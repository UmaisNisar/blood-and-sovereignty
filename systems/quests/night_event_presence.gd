class_name NightEventPresence
extends PresenceCondition
## An authored night event's presence (M14 §4G, F4; owner brief OB-2026-11-11 gameplay fun §5 "Occasional authored
## night events"): a PresenceCondition that also needs the night. The event's nodes (its people, its object, its
## clue) show only on `night` and while `conditions` hold (its own "not resolved" flag among them), so each event
## belongs to one night, never repeats once resolved, and a missed one is simply gone (fail forward, Q-21). One event
## per night is authored, so two never meet. Deterministic: the night number and story flags, nothing random.
##
## **Never mid-talk (review S3; the same rule as PresenceCondition's on-foot leaving, M14 H1):** a choice made in the
## event's own conversation resolves it, but its people and things stay until that conversation closes, then go. It
## counts open conversations through EventBus (its parent's `_open_talks`), whatever the parent; the first check (a
## location entered, a load) stays instant. `night` 0 means any night: the boat lead's moored boat uses it only for
## this rule.
##
## The night only changes at dawn, at the HQ, and the slice's events are on the quay, which is reloaded on every visit;
## the check still runs on every GameState change, like its parent's. For parents that aren't walking Npcs: it shows
## or hides in place (no leave/arrive staging).

## The one night the event belongs to (GameState's night number). 0: any night.
@export var night: int = 0


## Whether the event's night is tonight (`tonight`, GameState's night). Pure.
static func is_tonight(event_night: int, tonight: int) -> bool:
	return event_night <= 0 or event_night == tonight


## True while it is holding its parent present until a conversation closes.
func is_waiting_for_talk() -> bool:
	return _present and _first_done and _open_talks > 0 and not _wanted()


func refresh() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var present: bool = _wanted()
	var live: bool = _first_done
	_first_done = true
	if present == _present:
		return
	if live and not present and _open_talks > 0:
		return  # resolved in its own conversation: it goes once the talk closes (_on_talk_closed)
	_present = present
	if present:
		_restore()
	else:
		_hide(parent)


func _wanted() -> bool:
	return is_tonight(night, GameState.get_night()) and ConditionEvaluator.all_met(conditions, GameState.world_view())


## Also counts conversations (its parent does so only for walking Npcs).
func _connect() -> void:
	super()
	if not EventBus.dialogue_started.is_connected(_on_talk_opened):
		_open_talks = 0
		EventBus.dialogue_started.connect(_on_talk_opened)
		EventBus.dialogue_ended.connect(_on_talk_closed)


func _on_talk_closed(character_id: StringName) -> void:
	super(character_id)
	if _open_talks == 0:
		refresh()
