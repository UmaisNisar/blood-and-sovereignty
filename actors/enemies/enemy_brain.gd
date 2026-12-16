class_name EnemyBrain
extends RefCounted
## The decisions of the demo melee enemy (M8 plan D11, D13, D14): its state, its timers, aggro and leash, the
## stagger threshold and the hit reactions. Pure: the `Enemy` node tells it what it perceives each physics
## frame and what hit it, then applies the state it ends in (movement, the strike hitbox, the look). Nothing
## here touches a node, so every rule is table-tested headless (`tests/m8/enemy_brain_test.gd`).
##
## - **Aware and engaged.** It starts unaware. The first aggro, hit or engage() makes it aware for good and
##   engaged; it stays engaged until it is defeated or has walked back home (D13).
## - **Not targetable** (D14): it doesn't aggro or start a wind-up, abandons a running wind-up with no hit,
##   and cuts a strike short.
## - **Frozen** while it is being fed on: no timer runs and no rule fires until the feeding ends.

enum State { IDLE, CHASE, WIND_UP, ATTACK, RECOVER, HURT, STAGGERED, DEFEATED, RETURN }

## Allowed state changes. Every live state can fall to HURT (a heavy hit), STAGGERED (the threshold) and
## DEFEATED; a staggered enemy ignores both kinds of hit reaction. DEFEATED is final.
const TRANSITIONS: Dictionary[State, Array] = {
	State.IDLE: [State.CHASE, State.HURT, State.STAGGERED, State.DEFEATED],
	State.CHASE: [State.WIND_UP, State.RETURN, State.HURT, State.STAGGERED, State.DEFEATED],
	State.WIND_UP: [State.ATTACK, State.CHASE, State.HURT, State.STAGGERED, State.DEFEATED],
	State.ATTACK: [State.RECOVER, State.HURT, State.STAGGERED, State.DEFEATED],
	State.RECOVER: [State.CHASE, State.HURT, State.STAGGERED, State.DEFEATED],
	State.HURT: [State.HURT, State.CHASE, State.STAGGERED, State.DEFEATED],
	State.STAGGERED: [State.CHASE, State.DEFEATED],
	State.RETURN: [State.IDLE, State.CHASE, State.HURT, State.STAGGERED, State.DEFEATED],
	State.DEFEATED: [],
}

## What the enemy perceives this frame, filled by its node.
class Perception extends RefCounted:
	## The player can be aggroed on and attacked now (`Player.is_targetable()`, D14).
	var targetable: bool = false
	## The aggro trigger fired: for the brawler, the player within aggro range with line of sight. A guard
	## never sets it; its alert states engage it instead (D12).
	var noticed: bool = false
	## Feet to feet, px. INF without a player.
	var target_distance: float = INF
	## From home, px (the leash).
	var home_distance: float = 0.0

	static func make(is_targetable: bool, has_noticed: bool, distance: float, from_home: float) -> Perception:
		var made := Perception.new()
		made.targetable = is_targetable
		made.noticed = has_noticed
		made.target_distance = distance
		made.home_distance = from_home
		return made


# Tuning, copied from the Enemy's exports (D11).
var aggro_range: float = 96.0
var leash_range: float = 200.0
var attack_range: float = 18.0
var wind_up_seconds: float = 0.55
var strike_seconds: float = 0.1
var recover_seconds: float = 0.6
var hurt_seconds: float = 0.25
var stagger_seconds: float = 2.5
## The first hit that leaves this much Health or less staggers it (once).
var stagger_health: int = 15
## Closer than this to home counts as home.
var home_reached: float = 2.0

var _state: State = State.IDLE
var _timer: float = 0.0
var _aware: bool = false
var _engaged: bool = false
var _staggered_once: bool = false
var _frozen: bool = false


func get_state() -> State:
	return _state


## Seconds left in a timed state (WIND_UP, ATTACK, RECOVER, HURT, STAGGERED); 0 otherwise.
func time_left() -> float:
	return _timer


## True once it has ever aggroed, been hit or been engaged: it can no longer be fed on unseen.
func is_aware() -> bool:
	return _aware


## In the fight (D13): from aggro until defeated or back home.
func is_engaged() -> bool:
	return _engaged


func is_frozen() -> bool:
	return _frozen


## D7: it can be fed on while staggered or still unaware.
func is_feedable() -> bool:
	return _state != State.DEFEATED and (_state == State.STAGGERED or not _aware)


## The brawler's aggro rule: the player targetable, within aggro range and in line of sight.
func notices(targetable: bool, distance: float, line_of_sight: bool) -> bool:
	return targetable and line_of_sight and distance <= aggro_range


## The strike's direction: the one of the four ways nearest to `to_target` (ties go sideways).
static func strike_direction(to_target: Vector2) -> Vector2:
	if absf(to_target.x) >= absf(to_target.y):
		return Vector2.LEFT if to_target.x < 0.0 else Vector2.RIGHT
	return Vector2.UP if to_target.y < 0.0 else Vector2.DOWN


## One physics frame of `delta` seconds. Returns the state it ends in.
func tick(delta: float, seen: Perception) -> State:
	if _frozen or _state == State.DEFEATED:
		return _state
	_timer = maxf(0.0, _timer - delta)
	match _state:
		State.IDLE:
			if seen.noticed and seen.targetable:
				_engage()
				_go(State.CHASE)
		State.CHASE:
			if seen.home_distance > leash_range:
				_go(State.RETURN)
			elif seen.targetable and seen.target_distance <= attack_range:
				_go(State.WIND_UP, wind_up_seconds)
		State.WIND_UP:
			if not seen.targetable:
				_go(State.CHASE)  # abandoned: no strike (D14)
			elif _timer <= 0.0:
				_go(State.ATTACK, strike_seconds)
		State.ATTACK:
			if not seen.targetable or _timer <= 0.0:
				_go(State.RECOVER, recover_seconds)
		State.RECOVER, State.HURT, State.STAGGERED:
			if _timer <= 0.0:
				_go(State.CHASE)
		State.RETURN:
			if seen.home_distance <= home_reached:
				_engaged = false
				_go(State.IDLE)
	return _state


## A hit landed and left `health_left`. Death first, then the stagger threshold (once), then the reaction:
## a heavy hit interrupts anything but a stagger with hitstun; a light one only pushes (the node applies
## the knockback) and wakes an idle or returning enemy. Returns the state it ends in.
func on_hit(heavy: bool, health_left: int) -> State:
	if _state == State.DEFEATED:
		return _state
	if health_left <= 0:
		defeat()
		return _state
	_engage()
	if not _staggered_once and health_left <= stagger_health:
		_staggered_once = true
		_go(State.STAGGERED, stagger_seconds)
	elif _state == State.STAGGERED:
		pass
	elif heavy:
		_go(State.HURT, hurt_seconds)
	elif _state == State.IDLE or _state == State.RETURN:
		_go(State.CHASE)
	return _state


## Joins the fight from outside (a guard's alarm, D12): aware, engaged, and chasing if it was idle or going
## home. True when it changed anything.
func engage() -> bool:
	if _state == State.DEFEATED:
		return false
	var changed := not _engaged
	_engage()
	if _state == State.IDLE or _state == State.RETURN:
		_go(State.CHASE)
		changed = true
	return changed


## At 0 Health or fed on.
func defeat() -> void:
	_frozen = false
	_engaged = false
	_go(State.DEFEATED)


## Feeding began: nothing runs until it ends.
func on_feeding_started() -> void:
	if _state != State.DEFEATED:
		_frozen = true


## Feeding stopped early: an unaware enemy noticed (engaged) unless `noticed` is false (a menu, a conversation
## or a transition interrupted it); a staggered one stays staggered for the time it had left.
func on_feeding_cancelled(noticed: bool = true) -> void:
	_frozen = false
	if not _aware and noticed:
		engage()


func on_fed() -> void:
	defeat()


func _engage() -> void:
	_aware = true
	_engaged = true


func _go(next: State, seconds: float = 0.0) -> void:
	assert(next in TRANSITIONS[_state] or next == _state, "EnemyBrain: no transition %s -> %s" % [_state, next])
	_state = next
	_timer = seconds
