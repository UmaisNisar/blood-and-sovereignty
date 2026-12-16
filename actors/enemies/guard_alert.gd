class_name GuardAlert
extends RefCounted
## A guard's alert state (M8 plan D12; GDD §8.4 light stealth, Q-19 decided by the owner; M14 plan §4C G8): pure
## rules, fed once per physics frame with whether the guard sees Adrian (inside the cone **and** a clear ray) and how
## far away he is, and told by its guard what else it perceived. Table-tested in `tests/m8/guard_alert_test.gd` and
## `tests/m14/aware_rules_test.gd`.
##
## - UNAWARE: patrolling. Being seen makes it SUSPICIOUS. After a discovery or a fight it stays **cautious** for
##   `cautious_seconds` (its guard walks slower and looks wider; a glimpse fills suspicion faster).
## - SUSPICIOUS: two kinds, told apart by get_cause().
##   - SIGHTING (M8): suspicion fills over `suspicion_seconds` while he stays in sight; out of sight it drains at the
##     same rate, and after `calm_seconds` unseen the guard is UNAWARE again, or, if it was already on edge
##     (investigating or cautious), it goes to INVESTIGATING where it last saw him.
##   - A stimulus (M14 G8: a noise, a body, a missing partner, a comrade's call; §4G: violence it witnessed): it stops
##     and turns to the point for `react_seconds` (`violence_react_seconds` for violence: it doesn't stand and stare at
##     a fight), then INVESTIGATING.
## - INVESTIGATING (M14 G8): its guard walks to the point and searches (GuardSearch), then calls finish_search():
##   UNAWARE and cautious. Seeing Adrian on the way is a SIGHTING again.
## - ALARMED: suspicion full, a hit, a feeding it noticed, or Adrian seen within `close_range`. It stays until
##   calm_down() (the fight ended with the guard back home), which leaves it cautious.
##
## Never omniscient: a stimulus carries only a point the guard could perceive (its guard checks the cone, the ray and
## the earshot). A stronger cause replaces a weaker one; an equal one only moves the point (no second "?").

## INVESTIGATING is appended (M14), so the M8 values are unchanged; the order is not a severity.
enum Alert { UNAWARE, SUSPICIOUS, ALARMED, INVESTIGATING }
## Why it is suspicious or investigating, weakest first (the order is the priority). SIGHTING is Adrian himself.
## VIOLENCE (M14 §4G, F4): a comrade seen fighting or being fed on (not Adrian himself: he may be out of its cone);
## stronger than any news, weaker than seeing him. Never saved, so inserting it before SIGHTING renumbers nothing stored.
enum Cause { NONE, NOISE, PARTNER, CALL, BODY, VIOLENCE, SIGHTING }

var suspicion_seconds: float = 1.0
var calm_seconds: float = 3.0
## Seen this close: alarmed at once.
var close_range: float = 24.0
## M14: seconds it stands turned to a stimulus before it sets off to look.
var react_seconds: float = 0.8
## M14 §4G: the same for violence it witnessed (a comrade in a fight).
var violence_react_seconds: float = 0.25
## M14: seconds it stays cautious after a search or a fight.
var cautious_seconds: float = 20.0
## M14: suspicion fills in `suspicion_seconds * edge_suspicion_scale` while it is on edge (investigating or cautious).
var edge_suspicion_scale: float = 0.6

var _alert: Alert = Alert.UNAWARE
## 0 (none) to 1 (alarm).
var _suspicion: float = 0.0
var _unseen: float = 0.0
var _cause: Cause = Cause.NONE
var _interest: Vector2 = Vector2.ZERO
var _react: float = 0.0
var _cautious: float = 0.0
## The current sighting began while it was on edge: a lost sighting becomes a search, and suspicion fills faster.
var _on_edge: bool = false


func get_alert() -> Alert:
	return _alert


func get_suspicion() -> float:
	return _suspicion


## Seconds out of sight while suspicious.
func get_unseen_time() -> float:
	return _unseen


## Why it is suspicious or investigating (NONE when unaware, alarmed or calming after a fight).
func get_cause() -> Cause:
	return _cause


## The point it turns to or investigates (global); for a SIGHTING, where it last saw him.
func get_interest() -> Vector2:
	return _interest


## Still cautious after a search or a fight (UNAWARE only; seconds are kept through a new stimulus).
func is_cautious() -> bool:
	return _alert == Alert.UNAWARE and _cautious > 0.0


## On edge: investigating, cautious, turned to a stimulus, or in a sighting that began so.
func is_on_edge() -> bool:
	if _alert == Alert.INVESTIGATING or _cautious > 0.0:
		return true
	return _alert == Alert.SUSPICIOUS and (_on_edge or (_cause != Cause.NONE and _cause != Cause.SIGHTING))


## One frame. `seen_at` is where he is seen (when `sees`). True when the alert state changed.
func tick(delta: float, sees: bool, distance: float, seen_at: Vector2 = Vector2.ZERO) -> bool:
	var before := _alert
	if _alert == Alert.ALARMED:
		return false
	if sees:
		if _cause != Cause.SIGHTING:
			_on_edge = is_on_edge()
			_cause = Cause.SIGHTING
		_interest = seen_at
		_unseen = 0.0
		var seconds: float = suspicion_seconds * (edge_suspicion_scale if _on_edge else 1.0)
		_suspicion = minf(1.0, _suspicion + delta / maxf(seconds, 0.001))
		_alert = Alert.SUSPICIOUS
		if distance <= close_range or _suspicion >= 1.0:
			alarm()
	elif _alert == Alert.SUSPICIOUS and _cause != Cause.SIGHTING and _cause != Cause.NONE:
		_react = maxf(0.0, _react - delta)
		if _react <= 0.0:
			_alert = Alert.INVESTIGATING
	elif _alert == Alert.SUSPICIOUS:
		_unseen += delta
		_suspicion = maxf(0.0, _suspicion - delta / maxf(suspicion_seconds, 0.001))
		if _unseen >= calm_seconds:
			_unseen = 0.0
			_suspicion = 0.0
			if _cause == Cause.SIGHTING and _on_edge:
				_alert = Alert.INVESTIGATING  # lost him while on edge: search where he was
			else:
				_alert = Alert.UNAWARE
				_cause = Cause.NONE
	elif _alert == Alert.UNAWARE:
		_cautious = maxf(0.0, _cautious - delta)
	return _alert != before


## M14: something it could perceive at `point` (global). A stronger cause than the current one (or any, when unaware
## or cautious) makes it SUSPICIOUS and turns it there; an equal one while suspicious or investigating only moves the
## point; a weaker one, a sighting in progress or an alarm is ignored. True when it was taken (a new "?" beat, even if
## it was already suspicious).
func notice(cause: Cause, point: Vector2) -> bool:
	if _alert == Alert.ALARMED or cause == Cause.NONE or cause == Cause.SIGHTING:
		return false
	if _alert == Alert.SUSPICIOUS and _cause == Cause.SIGHTING:
		return false
	if _alert != Alert.UNAWARE and cause == _cause:
		_interest = point
		return false
	if _alert != Alert.UNAWARE and cause < _cause:
		return false
	_alert = Alert.SUSPICIOUS
	_cause = cause
	_interest = point
	_react = violence_react_seconds if cause == Cause.VIOLENCE else react_seconds
	_suspicion = 0.0
	_unseen = 0.0
	_on_edge = false
	return true


## M14: its guard has searched the point and found nothing: UNAWARE and cautious. True when it changed.
func finish_search() -> bool:
	if _alert != Alert.INVESTIGATING:
		return false
	_alert = Alert.UNAWARE
	_cause = Cause.NONE
	_cautious = cautious_seconds
	_on_edge = false
	return true


## Straight to ALARMED (a hit, a noticed feeding, an engage). True when it changed.
func alarm() -> bool:
	var changed := _alert != Alert.ALARMED
	_alert = Alert.ALARMED
	_suspicion = 1.0
	_unseen = 0.0
	_cause = Cause.NONE
	return changed


## The fight is over and the guard is home: SUSPICIOUS with no suspicion, so it settles back to UNAWARE after
## `calm_seconds` unseen, and stays cautious for `cautious_seconds` (M14). True when it changed.
func calm_down() -> bool:
	if _alert != Alert.ALARMED:
		return false
	_alert = Alert.SUSPICIOUS
	_cause = Cause.NONE
	_suspicion = 0.0
	_unseen = 0.0
	_on_edge = false
	_cautious = cautious_seconds
	return true
